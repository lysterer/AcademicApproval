
;; title: AcademicApproval
;; version: 1.0.0
;; summary: Institutional voting platform for new degree programs and course certification
;; description: A smart contract that enables institutional stakeholders to propose and vote on new academic programs

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-VOTING-ENDED (err u103))
(define-constant ERR-INVALID-PROPOSAL-TYPE (err u104))
(define-constant ERR-INSUFFICIENT-VOTES (err u105))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant VOTING-PERIOD u144) ;; Approximately 1 day in blocks (assuming 10 min blocks)
(define-constant MIN-VOTES-REQUIRED u3) ;; Minimum votes needed for a proposal to pass

;; Data variables
(define-data-var proposal-counter uint u0)

;; Data maps
;; Store institutional stakeholders (authorized voters)
(define-map stakeholders principal bool)

;; Store proposals
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-utf8 256),
    description: (string-utf8 1024),
    proposal-type: (string-ascii 32), ;; "degree-program" or "course-certification"
    votes-for: uint,
    votes-against: uint,
    end-block: uint,
    status: (string-ascii 16) ;; "active", "passed", "rejected"
  }
)

;; Track who has voted on which proposal
(define-map votes {proposal-id: uint, voter: principal} bool)

;; Public functions

;; Initialize contract with the deployer as the first stakeholder
(define-public (initialize)
  (begin
    (map-set stakeholders CONTRACT-OWNER true)
    (ok true)
  )
)

;; Add a new stakeholder (only contract owner can do this)
(define-public (add-stakeholder (stakeholder principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set stakeholders stakeholder true)
    (ok true)
  )
)

;; Remove a stakeholder (only contract owner can do this)
(define-public (remove-stakeholder (stakeholder principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-delete stakeholders stakeholder)
    (ok true)
  )
)

;; Create a new proposal
(define-public (create-proposal
  (title (string-utf8 256))
  (description (string-utf8 1024))
  (proposal-type (string-ascii 32))
)
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
    )
    (begin
      ;; Check if sender is authorized stakeholder
      (asserts! (default-to false (map-get? stakeholders tx-sender)) ERR-NOT-AUTHORIZED)

      ;; Validate proposal type
      (asserts! (or (is-eq proposal-type "degree-program") (is-eq proposal-type "course-certification")) ERR-INVALID-PROPOSAL-TYPE)

      ;; Create the proposal
      (map-set proposals proposal-id {
        proposer: tx-sender,
        title: title,
        description: description,
        proposal-type: proposal-type,
        votes-for: u0,
        votes-against: u0,
        end-block: (+ block-height VOTING-PERIOD),
        status: "active"
      })

      ;; Update proposal counter
      (var-set proposal-counter proposal-id)

      (ok proposal-id)
    )
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (vote-key {proposal-id: proposal-id, voter: tx-sender})
    )
    (begin
      ;; Check if sender is authorized stakeholder
      (asserts! (default-to false (map-get? stakeholders tx-sender)) ERR-NOT-AUTHORIZED)

      ;; Check if proposal is still active
      (asserts! (is-eq (get status proposal) "active") ERR-VOTING-ENDED)

      ;; Check if voting period hasn't ended
      (asserts! (< block-height (get end-block proposal)) ERR-VOTING-ENDED)

      ;; Check if user hasn't already voted
      (asserts! (is-none (map-get? votes vote-key)) ERR-ALREADY-VOTED)

      ;; Record the vote
      (map-set votes vote-key true)

      ;; Update vote counts
      (if vote-for
        (map-set proposals proposal-id (merge proposal {votes-for: (+ (get votes-for proposal) u1)}))
        (map-set proposals proposal-id (merge proposal {votes-against: (+ (get votes-against proposal) u1)}))
      )

      (ok true)
    )
  )
)

;; Finalize a proposal (can be called by anyone once voting period ends)
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
    )
    (begin
      ;; Check if proposal exists and is active
      (asserts! (is-eq (get status proposal) "active") ERR-VOTING-ENDED)

      ;; Check if voting period has ended
      (asserts! (>= block-height (get end-block proposal)) ERR-VOTING-ENDED)

      ;; Determine if proposal passes
      (if (and
            (>= total-votes MIN-VOTES-REQUIRED)
            (> (get votes-for proposal) (get votes-against proposal))
          )
        ;; Proposal passes
        (begin
          (map-set proposals proposal-id (merge proposal {status: "passed"}))
          (ok "passed")
        )
        ;; Proposal fails
        (begin
          (map-set proposals proposal-id (merge proposal {status: "rejected"}))
          (ok "rejected")
        )
      )
    )
  )
)

;; Read-only functions

;; Check if a principal is a stakeholder
(define-read-only (is-stakeholder (stakeholder principal))
  (default-to false (map-get? stakeholders stakeholder))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
  (var-get proposal-counter)
)

;; Check if a user has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get voting status for a proposal
(define-read-only (get-voting-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok {
      proposal-id: proposal-id,
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
      status: (get status proposal),
      blocks-remaining: (if (> (get end-block proposal) block-height)
                          (- (get end-block proposal) block-height)
                          u0)
    })
    ERR-PROPOSAL-NOT-FOUND
  )
)
