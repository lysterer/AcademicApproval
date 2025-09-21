# AcademicApproval Smart Contract

**Version:** 1.0.0  
**Language:** Clarity (Stacks Blockchain)

## Overview

AcademicApproval is a decentralized governance smart contract designed for institutional stakeholders to propose and vote on new academic programs. The contract enables transparent, blockchain-based decision-making for degree program approvals and course certifications within educational institutions.

## Features

- **Stakeholder Management**: Controlled access system where only authorized institutional stakeholders can participate
- **Proposal Creation**: Create proposals for new degree programs or course certifications
- **Democratic Voting**: Stakeholders can vote for or against proposals during a defined voting period
- **Automatic Finalization**: Proposals are automatically finalized based on vote counts and minimum participation requirements
- **Transparent Tracking**: All votes and proposals are permanently recorded on the blockchain

## Contract Constants

| Constant | Value | Description |
|----------|--------|-------------|
| `VOTING_PERIOD` | 144 blocks | Approximately 24 hours (assuming 10-minute blocks) |
| `MIN_VOTES_REQUIRED` | 3 | Minimum number of votes needed for a proposal to be considered valid |

## Data Structures

### Proposals
Each proposal contains:
- **Proposer**: Principal address of the proposal creator
- **Title**: Brief title of the proposal (max 256 UTF-8 characters)
- **Description**: Detailed description (max 1024 UTF-8 characters)
- **Proposal Type**: Either "degree-program" or "course-certification"
- **Vote Counts**: Separate tracking of votes for and against
- **End Block**: Block height when voting period expires
- **Status**: Current state ("active", "passed", or "rejected")

## Public Functions

### Administrative Functions

#### `initialize()`
Initializes the contract and sets the deployer as the first stakeholder.

**Returns:** `(ok true)`

#### `add-stakeholder(stakeholder: principal)`
Adds a new authorized stakeholder to the system.

**Access:** Contract owner only  
**Parameters:**
- `stakeholder`: Principal address to be granted stakeholder status

**Returns:** `(ok true)` or error

#### `remove-stakeholder(stakeholder: principal)`
Removes stakeholder authorization from a principal.

**Access:** Contract owner only  
**Parameters:**
- `stakeholder`: Principal address to revoke stakeholder status

**Returns:** `(ok true)` or error

### Proposal Management

#### `create-proposal(title, description, proposal-type)`
Creates a new proposal for voting.

**Access:** Authorized stakeholders only  
**Parameters:**
- `title`: Proposal title (string-utf8 256)
- `description`: Detailed description (string-utf8 1024)
- `proposal-type`: Either "degree-program" or "course-certification"

**Returns:** `(ok proposal-id)` or error

#### `vote(proposal-id, vote-for)`
Cast a vote on an active proposal.

**Access:** Authorized stakeholders only  
**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `vote-for`: Boolean (true = vote for, false = vote against)

**Restrictions:**
- Each stakeholder can only vote once per proposal
- Voting must occur before the proposal's end block
- Proposal must be in "active" status

**Returns:** `(ok true)` or error

#### `finalize-proposal(proposal-id)`
Finalizes a proposal after the voting period ends.

**Access:** Public (can be called by anyone)  
**Parameters:**
- `proposal-id`: ID of the proposal to finalize

**Logic:**
- Proposal passes if: total votes ≥ MIN_VOTES_REQUIRED AND votes_for > votes_against
- Otherwise, proposal is rejected

**Returns:** `(ok "passed")` or `(ok "rejected")` or error

## Read-Only Functions

#### `is-stakeholder(stakeholder: principal)`
Checks if a principal is an authorized stakeholder.

#### `get-proposal(proposal-id: uint)`
Returns complete proposal details for a given ID.

#### `get-proposal-count()`
Returns the total number of proposals created.

#### `has-voted(proposal-id: uint, voter: principal)`
Checks if a specific voter has already voted on a proposal.

#### `get-voting-status(proposal-id: uint)`
Returns comprehensive voting statistics for a proposal, including:
- Vote counts (for/against/total)
- Current status
- Remaining blocks until voting ends

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `ERR-NOT-AUTHORIZED` | Caller is not an authorized stakeholder |
| 101 | `ERR-PROPOSAL-NOT-FOUND` | Specified proposal ID doesn't exist |
| 102 | `ERR-ALREADY-VOTED` | Stakeholder has already voted on this proposal |
| 103 | `ERR-VOTING-ENDED` | Voting period has expired or proposal is not active |
| 104 | `ERR-INVALID-PROPOSAL-TYPE` | Proposal type must be "degree-program" or "course-certification" |
| 105 | `ERR-INSUFFICIENT-VOTES` | Proposal doesn't meet minimum vote threshold |

## Usage Example

```clarity
;; 1. Deploy contract and initialize
(contract-call? .academic-approval initialize)

;; 2. Add stakeholders (contract owner only)
(contract-call? .academic-approval add-stakeholder 'SP1ABC...)
(contract-call? .academic-approval add-stakeholder 'SP2DEF...)

;; 3. Create a proposal (stakeholder only)
(contract-call? .academic-approval create-proposal
  u"Bachelor of Data Science"
  u"A comprehensive 4-year undergraduate program focusing on statistics, machine learning, and data analytics"
  "degree-program")

;; 4. Vote on the proposal (stakeholders only)
(contract-call? .academic-approval vote u1 true)  ;; Vote FOR
(contract-call? .academic-approval vote u1 false) ;; Vote AGAINST

;; 5. Check voting status
(contract-call? .academic-approval get-voting-status u1)

;; 6. Finalize after voting period (anyone can call)
(contract-call? .academic-approval finalize-proposal u1)
```

## Security Considerations

1. **Access Control**: Only authorized stakeholders can create proposals and vote
2. **Single Vote**: Each stakeholder can only vote once per proposal
3. **Time Bounds**: Proposals have a fixed voting period to ensure timely decisions
4. **Minimum Participation**: Proposals require minimum votes to be considered valid
5. **Immutable Records**: All votes and proposals are permanently stored on-chain

## Deployment

This contract is designed for deployment on the Stacks blockchain. The deploying principal becomes the contract owner with exclusive rights to manage stakeholders.

## License

This smart contract is provided as-is for educational and institutional use. Please ensure compliance with your institution's governance policies before deployment.