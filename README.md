# OffsetReward

A Clarity smart contract for the Stacks blockchain that distributes token rewards to users based on their verifiable carbon offset contributions.

## Overview

OffsetReward is a decentralized system that incentivizes carbon offset activities by providing cryptocurrency rewards. Users register their carbon offset contributions, which are then verified by authorized validators before rewards can be claimed. This creates a transparent and auditable system for tracking and rewarding environmental impact.

## Features

- **Carbon Offset Registration**: Users can register carbon offset contributions measured in kilograms of CO2
- **Validator Network**: Authorized validators verify offset contributions before rewards can be claimed
- **Fungible Token Rewards**: Custom fungible token (offset-reward-token) distributed as rewards
- **Proportional Rewards**: Rewards calculated based on the amount of CO2 offset (10 tokens per kg by default)
- **Batch Claiming**: Users can claim rewards for multiple verified offsets in a single transaction
- **Comprehensive Tracking**: Tracks individual and aggregate statistics for offsets and rewards
- **Read-Only Queries**: Public functions to query user statistics, offset details, and contract state

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (version 3)
- **Token Type**: Fungible Token (SIP-010 compatible)
- **Reward Rate**: 10 tokens per kg of CO2 offset (configurable via reward-rate constant)
- **Scale Factor**: 1000 (used for precision in reward calculations)
- **Maximum Offsets per User**: 100 records

### Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `reward-rate` | 10000 | Tokens per kg (scaled by 1000) |
| `scale-factor` | 1000 | Precision multiplier for calculations |
| `err-owner-only` | u100 | Error: Action requires contract owner |
| `err-not-validator` | u101 | Error: Action requires validator role |
| `err-already-verified` | u102 | Error: Offset already verified |
| `err-not-verified` | u103 | Error: Offset not yet verified |
| `err-already-claimed` | u104 | Error: Reward already claimed |
| `err-invalid-amount` | u105 | Error: Invalid offset amount |
| `err-insufficient-balance` | u106 | Error: Insufficient token balance |
| `err-not-found` | u107 | Error: Offset record not found |
| `err-validator-exists` | u108 | Error: Validator already exists |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd OffsetReward
```

2. Navigate to the contract directory:
```bash
cd OffsetReward_contract
```

3. Install dependencies (if any):
```bash
npm install
```

4. Run Clarinet console to interact with the contract:
```bash
clarinet console
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize the Contract

The contract owner must initialize the contract with an initial token supply:

```clarity
(contract-call? .OffsetReward initialize u1000000000)
```

### Add a Validator

Only the contract owner can add validators:

```clarity
(contract-call? .OffsetReward add-validator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Register a Carbon Offset

Any user can register an offset contribution:

```clarity
;; Register 100 kg of CO2 offset
(contract-call? .OffsetReward register-offset u100)
;; Returns: (ok u1) - the offset ID
```

### Verify an Offset

Authorized validators verify registered offsets:

```clarity
(contract-call? .OffsetReward verify-offset u1)
;; Returns: (ok true)
```

### Claim Rewards

Users claim rewards for their verified offsets:

```clarity
(contract-call? .OffsetReward claim-reward u1)
;; Returns: (ok u1000) - the reward amount claimed
```

### Claim Multiple Rewards

Claim rewards for multiple offsets at once:

```clarity
(contract-call? .OffsetReward claim-multiple-rewards (list u1 u2 u3))
```

### Query User Statistics

Check a user's total offsets and rewards:

```clarity
;; Get total verified offsets for a user
(contract-call? .OffsetReward get-user-total-offsets 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total rewards claimed by a user
(contract-call? .OffsetReward get-user-total-rewards 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get user's offset IDs
(contract-call? .OffsetReward get-user-offsets 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Query Contract Statistics

View global statistics:

```clarity
(contract-call? .OffsetReward get-contract-stats)
;; Returns: { total-offsets-verified, total-rewards-distributed, total-offset-records, contract-token-balance }
```

## Contract Functions Documentation

### Public Functions

#### `initialize`
```clarity
(define-public (initialize (initial-supply uint)) (response bool uint))
```
Initializes the contract and mints the initial token supply to the contract address.
- **Access**: Contract owner only
- **Parameters**:
  - `initial-supply`: Amount of tokens to mint
- **Returns**: `(ok true)` on success

#### `add-validator`
```clarity
(define-public (add-validator (validator principal)) (response bool uint))
```
Adds a new authorized validator.
- **Access**: Contract owner only
- **Parameters**:
  - `validator`: Principal address to authorize
- **Returns**: `(ok true)` on success
- **Errors**: `err-validator-exists` if validator already exists

#### `remove-validator`
```clarity
(define-public (remove-validator (validator principal)) (response bool uint))
```
Removes an authorized validator.
- **Access**: Contract owner only
- **Parameters**:
  - `validator`: Principal address to remove
- **Returns**: `(ok true)` on success

#### `register-offset`
```clarity
(define-public (register-offset (amount-kg uint)) (response uint uint))
```
Registers a carbon offset contribution.
- **Access**: Public
- **Parameters**:
  - `amount-kg`: Amount of CO2 offset in kilograms
- **Returns**: `(ok offset-id)` - the unique offset identifier
- **Errors**: `err-invalid-amount` if amount is zero

#### `verify-offset`
```clarity
(define-public (verify-offset (offset-id uint)) (response bool uint))
```
Verifies a registered offset contribution.
- **Access**: Validators only
- **Parameters**:
  - `offset-id`: ID of the offset to verify
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-not-validator` if caller is not a validator
  - `err-already-verified` if offset is already verified
  - `err-not-found` if offset ID doesn't exist

#### `claim-reward`
```clarity
(define-public (claim-reward (offset-id uint)) (response uint uint))
```
Claims rewards for a verified offset.
- **Access**: Offset contributor only
- **Parameters**:
  - `offset-id`: ID of the offset to claim rewards for
- **Returns**: `(ok reward-amount)` - the amount of tokens claimed
- **Errors**:
  - `err-not-verified` if offset hasn't been verified
  - `err-already-claimed` if rewards already claimed
  - `err-not-found` if offset ID doesn't exist

#### `claim-multiple-rewards`
```clarity
(define-public (claim-multiple-rewards (offset-ids (list 50 uint))) (response (list 50 uint) uint))
```
Claims rewards for multiple verified offsets at once.
- **Access**: Offset contributor only
- **Parameters**:
  - `offset-ids`: List of offset IDs (max 50)
- **Returns**: `(ok (list reward-amounts))` - list of claimed amounts

### Read-Only Functions

#### `is-validator`
```clarity
(define-read-only (is-validator (address principal)) bool)
```
Checks if an address is an authorized validator.

#### `get-offset`
```clarity
(define-read-only (get-offset (offset-id uint)) (optional {...}))
```
Returns details of a specific offset contribution.

#### `get-user-offsets`
```clarity
(define-read-only (get-user-offsets (user principal)) (list 100 uint))
```
Returns list of offset IDs for a user.

#### `get-user-total-offsets`
```clarity
(define-read-only (get-user-total-offsets (user principal)) uint)
```
Returns total verified offsets (in kg) for a user.

#### `get-user-total-rewards`
```clarity
(define-read-only (get-user-total-rewards (user principal)) uint)
```
Returns total rewards claimed by a user.

#### `get-contract-stats`
```clarity
(define-read-only (get-contract-stats) {...})
```
Returns global contract statistics.

#### `calculate-reward`
```clarity
(define-read-only (calculate-reward (amount-kg uint)) uint)
```
Calculates the reward amount for a given offset quantity.

#### `get-balance`
```clarity
(define-read-only (get-balance (account principal)) (response uint uint))
```
Returns the token balance for an account.

## Deployment Guide

### Testnet Deployment

1. Configure testnet settings in `OffsetReward_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure mainnet settings in `OffsetReward_contract/settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Steps

1. Initialize the contract with token supply:
```clarity
(contract-call? .OffsetReward initialize u1000000000000)
```

2. Add initial validators:
```clarity
(contract-call? .OffsetReward add-validator '<validator-address>)
```

3. Verify contract state:
```clarity
(contract-call? .OffsetReward get-contract-stats)
```

## Security Notes

### Access Control

- **Contract Owner**: Only the contract owner (deployer) can initialize the contract and manage validators
- **Validators**: Only authorized validators can verify offset contributions
- **Users**: Can only claim rewards for their own verified offsets

### Important Considerations

1. **Validator Trust**: The system relies on validators to accurately verify carbon offset claims. Ensure validators are trustworthy and follow proper verification procedures.

2. **Token Supply**: The initial token supply should be sufficient to cover expected reward claims. Monitor the contract token balance regularly.

3. **Immutable Reward Rate**: The reward rate (10 tokens per kg) is defined as a constant and cannot be changed after deployment. Consider this carefully before deployment.

4. **Offset Limit**: Each user can register a maximum of 100 offset records. This limit is enforced to prevent unbounded list growth.

5. **No Refunds**: Once rewards are claimed, the transaction cannot be reversed. Ensure proper verification before approving claims.

6. **Validator Management**: Regularly review the validator list. Remove compromised or inactive validators promptly.

7. **Front-Running**: Be aware that transaction ordering can be manipulated on public blockchains. Consider implementing time-locks or other mechanisms if this is a concern.

### Recommended Practices

- Implement off-chain verification processes before on-chain validation
- Maintain detailed logs of all carbon offset claims and verifications
- Regularly audit validator activity
- Monitor contract token balance and replenish as needed
- Consider implementing a governance mechanism for reward rate updates
- Use multi-signature wallets for contract owner operations
- Test thoroughly on testnet before mainnet deployment

## License

This project is provided as-is for educational and development purposes.

## Support

For issues, questions, or contributions, please refer to the project repository.
