# CommunityChain

Residential collective coordination system for community bylaws and association decisions featuring weighted resident voting and escrow-secured execution of ratified modifications.

## Overview

CommunityChain is a decentralized smart contract built on the Stacks blockchain using Clarity that enables residential communities and homeowners associations to manage collective decision-making through transparent, weighted voting mechanisms with built-in escrow functionality for financial proposals.

## Features

- **Weighted Voting System**: Each resident is assigned a voting weight reflecting their stake or representation in the community
- **Proposal Management**: Create and track community proposals with customizable voting durations
- **Escrow-Secured Execution**: Financial proposals are backed by STX escrow, released only upon successful ratification
- **Configurable Governance**: Adjustable quorum requirements and approval thresholds
- **Transparent Vote Tracking**: All votes are recorded on-chain with full auditability
- **Resident Registry**: Managed registry of active community members with individual voting weights
- **Time-Bound Voting**: Proposals have defined voting periods measured in block height
- **Anti-Double Voting**: Built-in protection prevents residents from voting multiple times on the same proposal

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Default Quorum**: 50% of total voting weight
- **Default Approval Threshold**: 66% of votes cast
- **Epoch**: Latest

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks Wallet](https://www.hiro.so/wallet) - For mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CommunityChain
```

2. Navigate to the contract directory:
```bash
cd CommunityChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Test the contract in the Clarinet console:
```bash
clarinet console
```

5. Run checks:
```bash
clarinet check
```

## Usage Examples

### Register a Resident

Only the contract owner can register new residents with their voting weight:

```clarity
(contract-call? .CommunityChain register-resident 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100)
```

### Create a Proposal

Any active registered resident can create a proposal:

```clarity
(contract-call? .CommunityChain create-proposal
    "Install Solar Panels"
    u"Proposal to install solar panels on community center roof. Estimated cost: 50000 STX"
    u144  ;; voting duration in blocks (approximately 1 day)
    u50000  ;; execution amount in micro-STX
)
```

### Cast a Vote

Registered residents vote on active proposals:

```clarity
;; Vote in support (true) or against (false)
(contract-call? .CommunityChain cast-vote u0 true)
```

### Fund Proposal Escrow

Community members can contribute STX to a proposal's escrow:

```clarity
(contract-call? .CommunityChain fund-proposal-escrow u0 u50000)
```

### Execute Approved Proposal

After voting ends, if quorum and approval thresholds are met:

```clarity
(contract-call? .CommunityChain execute-proposal u0)
```

### Query Functions

Check resident information:
```clarity
(contract-call? .CommunityChain get-resident 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Check proposal details:
```clarity
(contract-call? .CommunityChain get-proposal u0)
```

Check if a resident has voted:
```clarity
(contract-call? .CommunityChain has-voted u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Administrative Functions

#### `register-resident`
Registers a new resident with voting weight.
- **Parameters**:
  - `resident` (principal): Address of the resident
  - `weight` (uint): Voting weight (must be > 0)
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`

#### `update-resident-weight`
Updates an existing resident's voting weight.
- **Parameters**:
  - `resident` (principal): Address of the resident
  - `new-weight` (uint): New voting weight
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`

#### `deactivate-resident`
Deactivates a resident, preventing them from voting.
- **Parameters**:
  - `resident` (principal): Address of the resident
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`

#### `set-quorum-percentage`
Updates the quorum requirement (0-100).
- **Parameters**:
  - `new-percentage` (uint): New quorum percentage
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`

#### `set-approval-threshold`
Updates the approval threshold (0-100).
- **Parameters**:
  - `new-threshold` (uint): New approval threshold percentage
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`

### Resident Functions

#### `create-proposal`
Creates a new community proposal.
- **Parameters**:
  - `title` (string-ascii 100): Proposal title
  - `description` (string-utf8 500): Detailed description
  - `voting-duration` (uint): Duration in blocks
  - `execution-amount` (uint): STX amount for escrow (in micro-STX)
- **Access**: Active registered residents
- **Returns**: `(response uint uint)` - Returns proposal ID on success

#### `cast-vote`
Casts a weighted vote on an active proposal.
- **Parameters**:
  - `proposal-id` (uint): ID of the proposal
  - `support` (bool): true for yes, false for no
- **Access**: Active registered residents (one vote per proposal)
- **Returns**: `(response bool uint)`

#### `fund-proposal-escrow`
Contributes STX to a proposal's escrow.
- **Parameters**:
  - `proposal-id` (uint): ID of the proposal
  - `amount` (uint): Amount in micro-STX
- **Access**: Any principal
- **Returns**: `(response bool uint)`

#### `execute-proposal`
Executes an approved proposal after voting ends.
- **Parameters**:
  - `proposal-id` (uint): ID of the proposal
- **Access**: Any principal (if conditions are met)
- **Returns**: `(response bool uint)`
- **Requirements**:
  - Voting period must have ended
  - Quorum must be met
  - Approval threshold must be met
  - Proposal must not already be executed

### Read-Only Functions

#### `get-resident`
Returns resident information.
- **Parameters**: `resident` (principal)
- **Returns**: `(optional {weight: uint, registered-at: uint, active: bool})`

#### `is-registered`
Checks if a resident is active.
- **Parameters**: `resident` (principal)
- **Returns**: `bool`

#### `get-proposal`
Returns proposal details.
- **Parameters**: `proposal-id` (uint)
- **Returns**: `(optional {proposer: principal, title: string-ascii, ...})`

#### `get-vote`
Returns vote details for a specific resident on a proposal.
- **Parameters**:
  - `proposal-id` (uint)
  - `voter` (principal)
- **Returns**: `(optional {weight: uint, support: bool, voted-at: uint})`

#### `get-proposal-escrow`
Returns the current escrow amount for a proposal.
- **Parameters**: `proposal-id` (uint)
- **Returns**: `uint`

#### `get-quorum-percentage`
Returns current quorum requirement.
- **Returns**: `uint`

#### `get-approval-threshold`
Returns current approval threshold.
- **Returns**: `uint`

#### `get-current-proposal-nonce`
Returns the next proposal ID.
- **Returns**: `uint`

#### `has-voted`
Checks if a resident has voted on a proposal.
- **Parameters**:
  - `proposal-id` (uint)
  - `voter` (principal)
- **Returns**: `bool`

## Deployment Guide

### Devnet Deployment

1. Start Clarinet in integrated mode:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deployments apply --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment on [Stacks Explorer Testnet](https://explorer.hiro.so/?chain=testnet)

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify deployment on [Stacks Explorer](https://explorer.hiro.so/)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-registered | Resident not registered or inactive |
| u102 | err-already-registered | Resident already registered |
| u103 | err-proposal-not-found | Proposal does not exist |
| u104 | err-voting-ended | Voting period has ended |
| u105 | err-voting-active | Voting is still active |
| u106 | err-already-voted | Resident has already voted on this proposal |
| u107 | err-insufficient-quorum | Quorum not met |
| u108 | err-proposal-not-approved | Approval threshold not met |
| u109 | err-already-executed | Proposal already executed |
| u110 | err-insufficient-funds | Insufficient funds provided |
| u111 | err-invalid-weight | Invalid weight value |

## Security Notes

### Access Control
- The contract owner has elevated privileges for administrative functions
- Only the contract owner can register, update, or deactivate residents
- Only the contract owner can modify quorum and approval thresholds
- Residents can only vote on proposals once per proposal

### Financial Security
- Escrow funds are held by the contract until proposal execution
- Escrow is only released when proposals are approved and executed
- STX transfers use the built-in `stx-transfer?` function with proper error handling
- All financial operations include validation checks

### Voting Integrity
- Votes are timestamped and immutable once cast
- Double voting is prevented through map-based tracking
- Voting weight is locked at registration and can only be changed by contract owner
- Voting periods are enforced through block height validation

### Known Limitations
- The `calculate-total-weight` function returns a placeholder value (u1000) and should be implemented properly in production to iterate through all active residents
- Residents cannot self-register; registration is controlled by the contract owner
- There is no built-in mechanism to handle tied votes
- Once deactivated, residents cannot be reactivated (would require a new registration)

### Best Practices
1. **Initial Setup**: Carefully configure quorum and approval thresholds based on community size and governance requirements
2. **Weight Assignment**: Establish clear criteria for assigning voting weights (e.g., property size, unit count)
3. **Proposal Duration**: Set appropriate voting durations considering community notification times
4. **Escrow Amounts**: Ensure escrow amounts accurately reflect proposal execution costs
5. **Testing**: Thoroughly test all functions on devnet/testnet before mainnet deployment
6. **Access Management**: Secure the contract owner private key with hardware wallet or multi-sig solution

## License

This project is provided as-is for residential community governance purposes.

## Contributing

Contributions are welcome. Please ensure all changes include appropriate tests and documentation updates.

## Support

For issues or questions regarding CommunityChain implementation, please open an issue in the repository.
