# CarbonStacks

A carbon credit trading contract that tokenizes verified carbon offsets and enables users to retire, trade, or donate them transparently on-chain.

## Overview

CarbonStacks is a Clarity smart contract built on the Stacks blockchain that provides a comprehensive solution for managing carbon credits. The contract implements a fungible token system representing verified carbon offsets, allowing organizations and individuals to participate in transparent carbon credit trading, retirement, and donation activities.

## Features

- **Carbon Credit Tokenization**: Fungible tokens representing verified carbon offsets (1 token = 1 tonne CO2 equivalent)
- **Authorized Verifier System**: Only authorized verifiers can mint new carbon credits, ensuring authenticity
- **Batch Tracking**: Each credit batch includes metadata (project ID, vintage year, verifier details)
- **Credit Retirement**: Permanently remove credits from circulation to claim environmental impact
- **Credit Trading**: Transfer credits between users with optional memo support
- **Credit Donation**: Donate credits to other users with optional messages
- **On-Behalf Retirement**: Retire credits on behalf of others (useful for offsetting services)
- **Comprehensive Statistics**: Track total credits issued, retired, and current supply
- **Transparent Audit Trail**: All transactions emit events for complete traceability

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Token Standard**: SIP-010 compliant fungible token
- **Token Symbol**: CC
- **Token Name**: Carbon Credit
- **Decimals**: 6
- **Epoch**: Latest

## Contract Architecture

### Data Structures

**Fungible Token**
- `carbon-credit`: Main token representing carbon credits

**Data Variables**
- `total-credits-issued`: Cumulative total of all credits minted
- `total-credits-retired`: Cumulative total of all credits retired
- `batch-counter`: Incremental counter for credit batches
- `donation-counter`: Incremental counter for donations

**Maps**
- `authorized-verifiers`: Tracks principals authorized to mint credits
- `credit-batches`: Stores metadata for each credit batch
- `user-retired-credits`: Tracks total retired credits per user
- `donation-records`: Records all donation transactions

### Error Codes

- `u100`: Owner-only operation
- `u101`: Not authorized
- `u102`: Insufficient balance
- `u103`: Invalid amount
- `u104`: Credit not found
- `u105`: Already retired
- `u106`: Transfer failed
- `u107`: Verifier not found
- `u108`: Not verified

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0.0 or later
- [Stacks CLI](https://docs.stacks.co/docs/stacks-101/stacks-cli) (for deployment)
- Node.js v16+ (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/CarbonStacks.git
cd CarbonStacks
```

2. Navigate to the contract directory:
```bash
cd CarbonStacks_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Initialize the Contract

```clarity
;; Initialize contract and add owner as first verifier
(contract-call? .CarbonStacks initialize)
```

### Add Authorized Verifier

```clarity
;; Only contract owner can add verifiers
(contract-call? .CarbonStacks add-verifier 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Mint Carbon Credits

```clarity
;; Verifier mints 1000 credits for a reforestation project
(contract-call? .CarbonStacks mint-credits
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
  u1000000000                                    ;; amount (1000 credits with 6 decimals)
  "REFOREST-PROJECT-2024-001"                    ;; project-id
  u2024                                           ;; vintage-year
)
```

### Transfer Credits

```clarity
;; Transfer 50 credits to another user
(contract-call? .CarbonStacks transfer
  u50000000                                      ;; amount (50 credits)
  tx-sender                                      ;; sender
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
  (some 0x48656c6c6f)                           ;; optional memo
)
```

### Retire Credits

```clarity
;; Retire 25 credits to offset carbon footprint
(contract-call? .CarbonStacks retire-credits
  u25000000                                      ;; amount (25 credits)
  (some u"Annual company carbon offset 2024")   ;; optional reason
)
```

### Donate Credits

```clarity
;; Donate 100 credits to an environmental organization
(contract-call? .CarbonStacks donate-credits
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
  u100000000                                     ;; amount (100 credits)
  (some u"Supporting rainforest conservation")   ;; optional message
)
```

### Query Balance

```clarity
;; Check user's carbon credit balance
(contract-call? .CarbonStacks get-balance tx-sender)
```

### Get Contract Statistics

```clarity
;; Retrieve comprehensive contract statistics
(contract-call? .CarbonStacks get-contract-stats)
;; Returns: {total-issued, total-retired, current-supply, total-batches}
```

## Contract Functions Documentation

### Administrative Functions

#### `initialize`
Initializes the contract and adds the contract owner as the first authorized verifier.
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`

#### `add-verifier (verifier principal)`
Adds a new authorized verifier who can mint carbon credits.
- **Parameters**:
  - `verifier`: Principal address to authorize
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`

#### `remove-verifier (verifier principal)`
Removes an authorized verifier.
- **Parameters**:
  - `verifier`: Principal address to deauthorize
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`

### Credit Management Functions

#### `mint-credits (recipient principal) (amount uint) (project-id string-ascii) (vintage-year uint)`
Mints new carbon credits and creates a batch record.
- **Parameters**:
  - `recipient`: Address to receive the credits
  - `amount`: Number of credits to mint (with 6 decimals)
  - `project-id`: Unique identifier for the carbon offset project (max 64 chars)
  - `vintage-year`: Year the carbon offset was generated
- **Access**: Authorized verifiers only
- **Returns**: `(response uint uint)` - batch ID on success
- **Events**: Emits mint transaction

#### `transfer (amount uint) (sender principal) (recipient principal) (memo optional buff)`
Transfers carbon credits between users.
- **Parameters**:
  - `amount`: Number of credits to transfer
  - `sender`: Address sending the credits
  - `recipient`: Address receiving the credits
  - `memo`: Optional transaction memo (max 34 bytes)
- **Access**: Sender must be tx-sender
- **Returns**: `(response bool uint)`
- **Events**: Emits transfer event

#### `retire-credits (amount uint) (reason optional string-utf8)`
Permanently burns carbon credits to claim environmental impact.
- **Parameters**:
  - `amount`: Number of credits to retire
  - `reason`: Optional reason for retirement (max 256 chars)
- **Access**: Any user with sufficient balance
- **Returns**: `(response bool uint)`
- **Events**: Emits retirement event with user, amount, reason, and timestamp

#### `donate-credits (recipient principal) (amount uint) (message optional string-utf8)`
Donates carbon credits to another user and records the donation.
- **Parameters**:
  - `recipient`: Address to receive the donation
  - `amount`: Number of credits to donate
  - `message`: Optional donation message (max 256 chars)
- **Access**: Any user with sufficient balance
- **Returns**: `(response uint uint)` - donation ID on success
- **Events**: Emits donation event

#### `retire-donated-credits (amount uint) (on-behalf-of principal) (reason optional string-utf8)`
Retires credits on behalf of another principal (useful for carbon offset services).
- **Parameters**:
  - `amount`: Number of credits to retire
  - `on-behalf-of`: Principal who will be credited with the retirement
  - `reason`: Optional reason for retirement (max 256 chars)
- **Access**: Any user with sufficient balance
- **Returns**: `(response bool uint)`
- **Events**: Emits retirement-on-behalf event

### Read-Only Functions

#### `get-balance (account principal)`
Returns the carbon credit balance for an account.
- **Returns**: `(response uint uint)`

#### `get-total-supply`
Returns the current total supply of carbon credits in circulation.
- **Returns**: `(response uint uint)`

#### `get-total-issued`
Returns the cumulative total of all credits ever issued.
- **Returns**: `(response uint uint)`

#### `get-total-retired`
Returns the cumulative total of all credits ever retired.
- **Returns**: `(response uint uint)`

#### `get-user-retired (user principal)`
Returns the total credits retired by a specific user.
- **Returns**: `(response uint uint)`

#### `is-verifier (account principal)`
Checks if an account is an authorized verifier.
- **Returns**: `(response bool uint)`

#### `get-batch-info (batch-id uint)`
Retrieves metadata for a specific credit batch.
- **Returns**: `(response (optional {...}) uint)`
- **Batch fields**: issuer, verifier, amount, project-id, vintage-year, retired, retired-by, retirement-timestamp

#### `get-donation-record (donor principal) (recipient principal) (donation-id uint)`
Retrieves a specific donation record.
- **Returns**: `(response (optional {...}) uint)`
- **Record fields**: amount, timestamp, message

#### `get-contract-stats`
Returns comprehensive contract statistics.
- **Returns**: `(response {...} uint)`
- **Stats**: total-issued, total-retired, current-supply, total-batches

#### `get-name`
Returns the token name ("Carbon Credit").
- **Returns**: `(response string uint)`

#### `get-symbol`
Returns the token symbol ("CC").
- **Returns**: `(response string uint)`

#### `get-decimals`
Returns the token decimals (6).
- **Returns**: `(response uint uint)`

#### `get-token-uri`
Returns the token metadata URI.
- **Returns**: `(response (optional string) uint)`

## Deployment Guide

### Deploy to Testnet

1. Configure your testnet settings in `settings/Testnet.toml`:
```toml
[network]
name = "testnet"
deployment_fee_rate = 10
```

2. Deploy the contract:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Initialize the contract:
```bash
stacks-cli contract-call \
  --testnet \
  <deployer-address> \
  CarbonStacks \
  initialize \
  --fee 1000
```

### Deploy to Mainnet

1. Review and update `settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

5. Initialize the contract and add verifiers

### Post-Deployment Steps

1. **Initialize Contract**: Call `initialize` to set up the owner as the first verifier
2. **Add Verifiers**: Add trusted organizations as authorized verifiers
3. **Set Up Monitoring**: Monitor contract events for minting, transfers, and retirements
4. **Update Token URI**: If needed, update to point to actual metadata location

## Security Notes

### Access Control

- **Owner Privileges**: The contract owner can add/remove verifiers but cannot mint credits
- **Verifier Privileges**: Only authorized verifiers can mint new credits
- **User Actions**: Any user can transfer, retire, or donate their own credits

### Best Practices

1. **Verifier Selection**: Only authorize trusted, verified carbon offset organizations
2. **Batch Metadata**: Always include accurate project-id and vintage-year information
3. **Amount Validation**: The contract validates amounts are greater than zero
4. **Balance Checks**: The contract ensures sufficient balance before transfers/retirements
5. **Permanent Retirement**: Retired credits are permanently burned and cannot be recovered

### Audit Considerations

- All state-changing functions include appropriate access control checks
- Token operations use Clarity's built-in `ft-*` functions for safety
- No recursive calls or potential reentrancy vulnerabilities
- Events are emitted for all significant state changes
- Input validation on all public functions

### Known Limitations

1. **No Batch Retirement**: Currently, retired credits are tracked per-user, not per-batch
2. **Verifier Trust**: The system relies on verifiers to mint legitimate credits
3. **Metadata Immutability**: Batch metadata cannot be updated after creation
4. **No Fractional Retirement**: Credits use 6 decimals but retirement tracking is aggregate

## License

This project is released under the MIT License. See LICENSE file for details.

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact the development team
- Review the Clarity documentation: https://docs.stacks.co/clarity

## Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [SIP-010 Fungible Token Standard](https://github.com/stacksgov/sips/blob/main/sips/sip-010/sip-010-fungible-token-standard.md)

## Version History

- **v1.0.0**: Initial release with core functionality
  - Carbon credit tokenization
  - Verifier system
  - Credit retirement and donation
  - Comprehensive tracking and statistics
