# NodeGov

Consensus layer governance for node operator accountability on the Stacks blockchain. NodeGov provides a comprehensive framework for tracking node operator performance, enabling community oversight, and enforcing accountability through reputation scoring, slashing mechanisms, and decentralized voting.

## Overview

NodeGov is a Clarity smart contract that implements a decentralized governance system for node operators. It combines stake-based registration, performance tracking, reputation management, and community-driven governance to ensure network integrity and operator accountability.

## Features

### Node Operator Management
- **Stake-Based Registration**: Node operators must stake a minimum amount to participate in the network
- **Flexible Staking**: Operators can increase their stake to enhance their voting power
- **Activity Tracking**: Continuous monitoring of node activity and last interaction timestamps
- **Status Management**: Active/inactive and suspended states for operator lifecycle management

### Performance Monitoring
- **Block Validation Tracking**: Records validated and missed blocks for each operator
- **Uptime Scoring**: Calculates and maintains uptime percentages based on validation history
- **Consensus Participation**: Tracks voting participation in governance decisions
- **Rewards Tracking**: Maintains records of rewards earned by operators

### Reputation System
- **Dynamic Reputation Scoring**: Operators start with a base reputation that adjusts based on performance
- **Reputation Bounds**: Scores range from 0 to 200, with a minimum threshold of 50 for good standing
- **Event Logging**: All reputation changes are recorded with reasons and timestamps
- **Automatic Adjustments**: Reputation decreases for missed blocks and violations

### Governance & Voting
- **Proposal System**: Any node operator with sufficient reputation can submit proposals
- **Stake-Weighted Voting**: Voting power is proportional to staked amount
- **Quorum Requirements**: Proposals require 30% of total stake to participate for validity
- **Time-Bound Voting**: Voting periods last approximately 10 days (1440 blocks)
- **Automated Execution**: Passed proposals are executed automatically after voting closes

### Accountability Mechanisms
- **Slashing**: Penalize misbehaving operators by reducing their stake
- **Suspension**: Temporarily disable operators from network participation
- **Reinstatement**: Restore suspended operators to good standing
- **Violation Tracking**: Cumulative record of all violations per operator

## Technical Specifications

### Contract Details
- **Language**: Clarity (version 3)
- **Blockchain**: Stacks
- **Version**: 1.0.0
- **Epoch**: Latest

### Constants

| Constant | Value | Description |
|----------|-------|-------------|
| MIN-STAKE | 1,000,000 | Minimum stake in microstacks (1 STX) |
| MIN-REPUTATION | 50 | Minimum reputation for good standing |
| STARTING-REPUTATION | 100 | Initial reputation for new operators |
| MAX-REPUTATION | 200 | Maximum achievable reputation |
| VOTING-PERIOD | 1,440 blocks | Approximately 10 days |
| QUORUM-PERCENTAGE | 30% | Minimum participation for valid proposals |

### Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks permission |
| u101 | ERR-NODE-NOT-FOUND | Node operator not registered |
| u102 | ERR-NODE-ALREADY-REGISTERED | Node already exists |
| u103 | ERR-INSUFFICIENT-STAKE | Stake below minimum requirement |
| u104 | ERR-PROPOSAL-NOT-FOUND | Proposal ID invalid |
| u105 | ERR-VOTING-CLOSED | Voting period ended or not started |
| u106 | ERR-ALREADY-VOTED | Voter already participated |
| u107 | ERR-INVALID-PARAMETERS | Invalid input parameters |
| u108 | ERR-NODE-SUSPENDED | Node is currently suspended |
| u109 | ERR-INSUFFICIENT-REPUTATION | Reputation below required threshold |

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks blockchain node or testnet access
- Stacks wallet for contract deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd NodeGov
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Other platforms
# See https://github.com/hirosystems/clarinet#installation
```

3. Verify the installation:
```bash
cd NodeGov_contract
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Registering as a Node Operator

```clarity
;; Register with minimum stake (1 STX = 1,000,000 microstacks)
(contract-call? .NodeGov register-node u1000000)

;; Register with higher stake (10 STX)
(contract-call? .NodeGov register-node u10000000)
```

### Increasing Stake

```clarity
;; Add 5 STX to existing stake
(contract-call? .NodeGov increase-stake u5000000)
```

### Submitting a Governance Proposal

```clarity
;; Propose to suspend a misbehaving node
(contract-call? .NodeGov submit-proposal
    "suspend"
    (some 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
    u"Repeated block validation failures and poor uptime")

;; Propose to slash a node's stake
(contract-call? .NodeGov submit-proposal
    "slash"
    (some 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
    u"Consensus rule violations detected")
```

### Voting on Proposals

```clarity
;; Vote in favor of proposal #1
(contract-call? .NodeGov vote-on-proposal u1 true)

;; Vote against proposal #1
(contract-call? .NodeGov vote-on-proposal u1 false)
```

### Executing Passed Proposals

```clarity
;; Execute proposal #1 after voting period ends
(contract-call? .NodeGov execute-proposal u1)
```

### Querying Node Information

```clarity
;; Get node operator details
(contract-call? .NodeGov get-node-info 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get node performance metrics
(contract-call? .NodeGov get-node-metrics 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if node is in good standing
(contract-call? .NodeGov is-node-in-good-standing 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get node uptime percentage
(contract-call? .NodeGov get-uptime-percentage 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get node voting power
(contract-call? .NodeGov get-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Querying Network Statistics

```clarity
;; Get total registered nodes
(contract-call? .NodeGov get-total-nodes)

;; Get total stake across all nodes
(contract-call? .NodeGov get-total-stake)
```

### Querying Proposal Information

```clarity
;; Get proposal details
(contract-call? .NodeGov get-proposal u1)

;; Check if address has voted
(contract-call? .NodeGov has-voted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### Node Management

**`register-node`**
```clarity
(define-public (register-node (stake-amount uint)) (response bool uint))
```
Registers a new node operator with the specified stake amount. Requires minimum stake of 1,000,000 microstacks. Initializes reputation at 100 and sets up performance tracking.

**`increase-stake`**
```clarity
(define-public (increase-stake (additional-stake uint)) (response bool uint))
```
Increases the stake for an existing node operator. Must be positive amount.

**`report-block-validation`**
```clarity
(define-public (report-block-validation (node principal) (validated bool)) (response bool uint))
```
Records block validation activity for a node. Updates metrics and adjusts reputation if block was missed. Typically called by consensus mechanisms.

#### Governance

**`submit-proposal`**
```clarity
(define-public (submit-proposal
    (proposal-type (string-ascii 20))
    (target-node (optional principal))
    (description (string-utf8 256)))
    (response uint uint))
```
Creates a new governance proposal. Requires minimum reputation of 50. Returns proposal ID. Proposal types include "suspend", "slash", or custom types.

**`vote-on-proposal`**
```clarity
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool)) (response bool uint))
```
Casts a stake-weighted vote on an active proposal. Requires active, non-suspended status. Each address can vote once per proposal.

**`execute-proposal`**
```clarity
(define-public (execute-proposal (proposal-id uint)) (response bool uint))
```
Executes a proposal after the voting period ends. Checks quorum (30% participation) and majority approval. Automatically applies the proposed action if passed.

#### Accountability

**`slash-node`**
```clarity
(define-public (slash-node (node principal) (slash-percentage uint)) (response bool uint))
```
Reduces a node's stake by the specified percentage (0-100). Only callable by contract owner. Decreases reputation by 20 points and records violation.

**`suspend-node`**
```clarity
(define-public (suspend-node (node principal)) (response bool uint))
```
Suspends a node operator, preventing participation in validation and governance. Only callable by contract owner or through governance.

**`reinstate-node`**
```clarity
(define-public (reinstate-node (node principal)) (response bool uint))
```
Restores a suspended node to active status. Only callable by contract owner or through governance.

### Read-Only Functions

**`get-node-info`**
```clarity
(define-read-only (get-node-info (node principal)) (optional {...}))
```
Returns complete node operator information including stake, reputation, uptime score, registration height, activity status, suspension status, and violation count.

**`get-node-metrics`**
```clarity
(define-read-only (get-node-metrics (node principal)) (optional {...}))
```
Returns performance metrics including validated blocks, missed blocks, consensus votes, slashing events, and rewards earned.

**`get-proposal`**
```clarity
(define-read-only (get-proposal (proposal-id uint)) (optional {...}))
```
Returns full proposal details including proposer, type, target, description, vote counts, timing, and execution status.

**`has-voted`**
```clarity
(define-read-only (has-voted (proposal-id uint) (voter principal)) bool)
```
Checks if an address has voted on a specific proposal.

**`get-total-nodes`**
```clarity
(define-read-only (get-total-nodes) (response uint uint))
```
Returns the total number of registered node operators.

**`get-total-stake`**
```clarity
(define-read-only (get-total-stake) (response uint uint))
```
Returns the sum of all staked amounts across all nodes.

**`get-voting-power`**
```clarity
(define-read-only (get-voting-power (node principal)) (response uint uint))
```
Calculates effective voting power as stake weighted by reputation score (stake * reputation / 100).

**`get-uptime-percentage`**
```clarity
(define-read-only (get-uptime-percentage (node principal)) (response uint uint))
```
Calculates uptime as percentage of successfully validated blocks versus total validation attempts.

**`is-node-in-good-standing`**
```clarity
(define-read-only (is-node-in-good-standing (node principal)) (response bool uint))
```
Determines if a node meets all requirements: active status, not suspended, reputation >= 50, and stake >= minimum.

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `NodeGov_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
cd NodeGov_contract
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `NodeGov_contract/settings/Mainnet.toml`

2. Review and audit the contract thoroughly

3. Deploy to mainnet:
```bash
cd NodeGov_contract
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Important: Store the contract deployment transaction ID and address

### Post-Deployment Steps

1. Verify contract owner is set correctly
2. Test basic functions on testnet before mainnet deployment
3. Document the contract address for user reference
4. Monitor initial registrations and proposals
5. Set up off-chain monitoring for node performance tracking

## Security Considerations

### Access Control
- **Contract Owner Privileges**: The deployer has exclusive rights to slash and suspend nodes. Consider implementing a time-lock or multi-sig mechanism for production deployments.
- **Governance Bypass**: Current implementation allows owner to bypass governance for critical actions. Evaluate if this is acceptable for your use case.

### Economic Security
- **Minimum Stake**: Set at 1 STX, which may be too low for mainnet. Consider increasing based on network economics.
- **Slashing Amounts**: Fixed at 10% for governance-approved slashing. Adjust based on severity of violations.
- **Griefing Protection**: Reputation requirements prevent low-quality proposals, but consider additional spam prevention.

### Operational Security
- **Performance Reporting**: The `report-block-validation` function is public. In production, restrict this to authorized consensus mechanism contracts.
- **Reputation Manipulation**: Monitor for coordinated attacks attempting to unfairly lower operator reputations.
- **Proposal Spam**: Minimum reputation requirement (50) provides some protection, but monitor proposal creation rates.

### Known Limitations
- **No Stake Withdrawal**: Current implementation does not include a mechanism for operators to withdraw stake. Add this functionality with appropriate time-locks.
- **Fixed Voting Period**: 1,440 blocks (~10 days) is hardcoded. Consider making this configurable per proposal type.
- **Reputation Recovery**: No explicit mechanism for operators to recover reputation other than consistent good performance.
- **Single Proposal Execution**: Each proposal can only be executed once, but failed executions cannot be retried.

### Recommendations
1. Implement comprehensive integration tests covering all scenarios
2. Conduct a professional security audit before mainnet deployment
3. Add events/logging for better off-chain monitoring
4. Consider implementing a stake withdrawal mechanism with unbonding periods
5. Add circuit breakers for emergency situations
6. Implement rate limiting for proposal submissions
7. Consider gradual reputation recovery mechanisms for rehabilitating operators
8. Add support for different slash percentages based on violation severity

## Data Structures

### Node Operator Record
```clarity
{
    stake: uint,                    ;; Amount staked in microstacks
    reputation: uint,               ;; Current reputation score (0-200)
    uptime-score: uint,            ;; Uptime percentage
    registration-height: uint,      ;; Block height of registration
    last-activity: uint,           ;; Last recorded activity block
    is-active: bool,               ;; Currently active status
    is-suspended: bool,            ;; Suspension status
    total-violations: uint         ;; Cumulative violation count
}
```

### Performance Metrics
```clarity
{
    blocks-validated: uint,        ;; Successfully validated blocks
    blocks-missed: uint,           ;; Missed validation opportunities
    consensus-votes: uint,         ;; Governance participation count
    slashing-events: uint,         ;; Number of times slashed
    rewards-earned: uint           ;; Total rewards accumulated
}
```

### Proposal Structure
```clarity
{
    proposer: principal,               ;; Address that created proposal
    proposal-type: (string-ascii 20),  ;; Action type (suspend, slash, etc)
    target-node: (optional principal), ;; Target of action if applicable
    description: (string-utf8 256),    ;; Human-readable description
    votes-for: uint,                   ;; Total stake voting in favor
    votes-against: uint,               ;; Total stake voting against
    start-height: uint,                ;; Voting start block
    end-height: uint,                  ;; Voting end block
    executed: bool,                    ;; Whether action was executed
    passed: bool                       ;; Whether proposal passed
}
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is licensed under the terms specified in the LICENSE file.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Review existing documentation
- Check the Clarity language documentation at https://docs.stacks.co/clarity

## Acknowledgments

Built using Clarity for the Stacks blockchain, leveraging proof-of-transfer consensus for Bitcoin-secured smart contracts.
