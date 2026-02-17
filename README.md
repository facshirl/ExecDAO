# ExecDAO

Executive appointment protocol with time-locked execution and stakeholder delegation for C-suite decisions.

## Overview

ExecDAO is a decentralized autonomous organization (DAO) smart contract built on the Stacks blockchain using Clarity. It provides a secure, transparent, and democratic framework for managing executive appointments in organizations. The contract implements a sophisticated voting mechanism with time-locked execution, stakeholder delegation, and quorum requirements to ensure that critical C-suite decisions are made collectively and responsibly.

## Features

### Core Functionality

- **Executive Appointment Management**: Propose and vote on appointments for five C-suite positions (CEO, CFO, CTO, COO, CMO)
- **Time-Locked Execution**: Enforces a mandatory waiting period between vote passage and execution to allow for review and prevent hasty decisions
- **Stakeholder Voting**: Weighted voting system based on stakeholder power allocation
- **Vote Delegation**: Stakeholders can delegate their voting power to trusted representatives
- **Quorum Requirements**: Ensures sufficient participation before proposals can be executed
- **Proposal Lifecycle Management**: Complete workflow from proposal creation through voting to execution
- **Access Control**: Owner-only administrative functions for system parameter updates

### Governance Parameters

- **Voting Period**: Approximately 10 days (1,440 blocks at 10-minute block times)
- **Timelock Period**: Approximately 1 day (144 blocks) after voting ends
- **Quorum Threshold**: 30% participation required for valid proposals
- **Minimum Voting Power**: 100 units required to create proposals

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0

### Executive Positions

| Position Code | Title |
|--------------|-------|
| u1 | CEO (Chief Executive Officer) |
| u2 | CFO (Chief Financial Officer) |
| u3 | CTO (Chief Technology Officer) |
| u4 | COO (Chief Operating Officer) |
| u5 | CMO (Chief Marketing Officer) |

### Data Structures

#### Proposals
```clarity
{
    proposer: principal,
    nominee: principal,
    position: uint,
    created-at: uint,
    voting-ends-at: uint,
    execution-available-at: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    title: (string-ascii 100),
    description: (string-ascii 500)
}
```

#### Stakeholders
- Maps principal addresses to voting power (uint)
- Determines weight of each vote cast

#### Delegations
- Maps delegator principal to delegate principal
- Enables vote delegation functionality

#### Executives
- Maps position codes to appointed principal addresses
- Tracks current executive appointments

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Proposal not found |
| u102 | err-unauthorized | Caller lacks required permissions |
| u103 | err-already-voted | Voter has already cast vote on proposal |
| u104 | err-timelock-active | Timelock period has not elapsed |
| u105 | err-proposal-expired | Voting period has ended |
| u106 | err-proposal-not-passed | Proposal did not receive majority support |
| u107 | err-already-executed | Proposal has already been executed |
| u108 | err-insufficient-votes | Quorum not met |
| u109 | err-invalid-position | Invalid executive position code |
| u110 | err-already-delegated | Delegation already exists |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ExecDAO
```

2. Navigate to the contract directory:
```bash
cd ExecDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Setting Up Stakeholders

The contract owner must first initialize stakeholder voting power:

```clarity
;; Grant voting power to stakeholders
(contract-call? .ExecDAO set-stakeholder-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u200)
(contract-call? .ExecDAO set-stakeholder-power 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u150)
```

### Creating a Proposal

Stakeholders with sufficient voting power can propose executive appointments:

```clarity
(contract-call? .ExecDAO propose-appointment
    'ST3NBRSFKX28FQ2ZJ1MAKX58HKHSDGNV5N7R21XCP  ;; nominee
    u1                                            ;; position (CEO)
    "Appoint New CEO"                             ;; title
    "Proposing Jane Doe as new CEO based on 15 years of industry experience and proven leadership record."
)
```

### Delegating Voting Power

Stakeholders can delegate their voting power to another address:

```clarity
;; Delegate voting power
(contract-call? .ExecDAO delegate-voting-power 'ST2DELEGATE-ADDRESS)

;; Revoke delegation later
(contract-call? .ExecDAO revoke-delegation)
```

### Voting on Proposals

Cast votes during the voting period:

```clarity
;; Vote in favor of proposal #0
(contract-call? .ExecDAO vote u0 true)

;; Vote against proposal #1
(contract-call? .ExecDAO vote u1 false)
```

### Executing Proposals

After the timelock period expires, anyone can execute a passed proposal:

```clarity
(contract-call? .ExecDAO execute-proposal u0)
```

### Querying Contract State

Read-only functions for checking contract state:

```clarity
;; Get proposal details
(contract-call? .ExecDAO get-proposal u0)

;; Check proposal status
(contract-call? .ExecDAO get-proposal-status u0)

;; Get current executive
(contract-call? .ExecDAO get-executive u1)

;; Check stakeholder voting power
(contract-call? .ExecDAO get-stakeholder-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if address has voted
(contract-call? .ExecDAO has-voted u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get delegation status
(contract-call? .ExecDAO get-delegation 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions (Owner Only)

**set-stakeholder-power**
```clarity
(define-public (set-stakeholder-power (stakeholder principal) (power uint)))
```
Assigns or updates voting power for a stakeholder. Only callable by contract owner.

**set-voting-period**
```clarity
(define-public (set-voting-period (new-period uint)))
```
Updates the voting period duration in blocks. Only callable by contract owner.

**set-timelock-period**
```clarity
(define-public (set-timelock-period (new-period uint)))
```
Updates the timelock period duration in blocks. Only callable by contract owner.

**set-quorum-threshold**
```clarity
(define-public (set-quorum-threshold (new-threshold uint)))
```
Updates the quorum threshold percentage (0-100). Only callable by contract owner.

#### Stakeholder Functions

**propose-appointment**
```clarity
(define-public (propose-appointment (nominee principal) (position uint) (title (string-ascii 100)) (description (string-ascii 500))))
```
Creates a new executive appointment proposal. Requires minimum voting power threshold.

**vote**
```clarity
(define-public (vote (proposal-id uint) (support bool)))
```
Casts a vote on an active proposal. Vote weight is determined by stakeholder's voting power or their delegate's power.

**delegate-voting-power**
```clarity
(define-public (delegate-voting-power (delegate principal)))
```
Delegates caller's voting power to another principal.

**revoke-delegation**
```clarity
(define-public (revoke-delegation))
```
Removes the caller's current delegation.

**execute-proposal**
```clarity
(define-public (execute-proposal (proposal-id uint)))
```
Executes a passed proposal after the timelock period. Verifies quorum and majority support.

### Read-Only Functions

**get-proposal**
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Returns complete proposal data for the specified proposal ID.

**get-stakeholder-power**
```clarity
(define-read-only (get-stakeholder-power (stakeholder principal)))
```
Returns the voting power of a stakeholder.

**get-executive**
```clarity
(define-read-only (get-executive (position uint)))
```
Returns the principal currently appointed to the specified executive position.

**get-delegation**
```clarity
(define-read-only (get-delegation (delegator principal)))
```
Returns the delegate for a given delegator, if any.

**has-voted**
```clarity
(define-read-only (has-voted (proposal-id uint) (voter principal)))
```
Checks if a principal has voted on a specific proposal.

**get-voting-period**
```clarity
(define-read-only (get-voting-period))
```
Returns the current voting period duration in blocks.

**get-timelock-period**
```clarity
(define-read-only (get-timelock-period))
```
Returns the current timelock period duration in blocks.

**get-proposal-status**
```clarity
(define-read-only (get-proposal-status (proposal-id uint)))
```
Returns comprehensive status information including vote counts, deadlines, and whether the proposal passed and met quorum.

## Deployment Guide

### Local Development Deployment

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .ExecDAO ...)
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet contracts check
```

### Mainnet Deployment

1. Update deployment configuration for mainnet in `Clarinet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize stakeholders immediately after deployment:
```clarity
;; Set initial stakeholder voting power
(contract-call? .ExecDAO set-stakeholder-power <principal> <power>)
```

### Post-Deployment Checklist

- [ ] Verify contract deployment address
- [ ] Initialize all stakeholder voting power
- [ ] Configure governance parameters if defaults need adjustment
- [ ] Test proposal creation with a non-critical position
- [ ] Verify voting mechanism works correctly
- [ ] Test delegation functionality
- [ ] Confirm timelock and execution flow
- [ ] Document contract address and initial configuration
- [ ] Set up monitoring for proposal events

## Security Notes

### Access Control

- **Owner Privileges**: The contract owner (deployer) has exclusive rights to:
  - Set and modify stakeholder voting power
  - Adjust voting period, timelock period, and quorum threshold
  - These powers should be carefully managed or transferred to a multi-sig or DAO governance contract

### Time-Based Security

- **Timelock Protection**: The mandatory timelock period between vote passage and execution provides a critical security window for:
  - Reviewing passed proposals before they take effect
  - Detecting malicious or erroneous proposals
  - Organizing stakeholder response if needed

### Voting Integrity

- **Double Voting Prevention**: The contract prevents the same address from voting multiple times on a proposal
- **Delegation Tracking**: Votes are cast using the effective voter (delegate if delegated, original stakeholder otherwise)
- **Immutable Votes**: Once cast, votes cannot be changed or withdrawn

### Best Practices

1. **Initial Setup**: Carefully configure initial stakeholder voting power to reflect accurate organizational structure
2. **Proposal Review**: All stakeholders should review proposals before the voting period ends
3. **Timelock Monitoring**: Monitor passed proposals during timelock period before execution
4. **Delegation Security**: Only delegate voting power to trusted addresses
5. **Parameter Changes**: Governance parameter updates should be carefully considered and communicated to all stakeholders
6. **Quorum Requirements**: The 30% quorum ensures decisions have adequate participation
7. **Position Validation**: The contract validates executive position codes to prevent invalid appointments

### Known Limitations

- **Fixed Total Voting Power**: The `calculate-total-voting-power` function returns a fixed value (u1000) rather than dynamically calculating from all stakeholders. In production, this should sum actual stakeholder power
- **No Proposal Cancellation**: Once created, proposals cannot be cancelled by the proposer
- **No Vote Amendment**: Votes cannot be changed once cast
- **Owner Centralization**: The contract owner has significant privileges that could be decentralized further

### Audit Recommendations

Before mainnet deployment, consider:
- Professional smart contract audit
- Extensive testnet testing with realistic scenarios
- Penetration testing for edge cases
- Review of delegation mechanism security
- Stress testing with high numbers of stakeholders and proposals
- Verification of arithmetic operations for potential overflow/underflow

## License

This project's license should be specified by the project maintainers.

## Contributing

Contributions should follow the project's contribution guidelines. Please ensure:
- All code follows Clarity best practices
- Functions are thoroughly tested
- Documentation is updated for any changes
- Security implications are considered and documented

## Support

For questions, issues, or contributions, please refer to the project's issue tracker or contact the maintainers.
