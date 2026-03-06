## Overview

The Village Savings Pool smart contract allows groups of people to pool their money together in a transparent, automated manner. Members contribute a fixed amount at regular intervals, and each cycle, one member receives the entire pool. This continues until all members have received their payout.

## Key Features

### Core Functionality
- **Group Creation**: Anyone can initialize a savings pool with customizable parameters
- **Member Management**: Pool creators can add trusted members to their circle
- **Scheduled Contributions**: Members contribute fixed amounts at defined intervals
- **Automated Payouts**: The pool amount is distributed to the designated recipient each cycle
- **Transparent Tracking**: All contributions and payouts are recorded on-chain
- **Cycle Management**: Automatic progression through member rotation

### Security Features
- Only pool creators can add members
- Members can only contribute during active cycles
- Payouts are only possible when the full pool amount is collected
- Each member receives exactly one payout per complete rotation
- Pool state prevents double-spending and unauthorized withdrawals

## How It Works

1. **Pool Initialization**: A pool owner creates a new savings pool, defining:
   - Contribution amount per member
   - Number of cycles (typically equals number of members)
   - Pool parameters

2. **Member Enrollment**: The pool owner adds trusted members to the circle

3. **Contribution Phase**: Each cycle, all members contribute their share to the pool

4. **Payout Phase**: Once all contributions are collected, the designated member for that cycle receives the full pool amount

5. **Cycle Rotation**: The process repeats until all members have received their payout

## Smart Contract Architecture

### Data Structures

- **Pool Configuration**: Stores pool settings and current state
- **Member Registry**: Tracks member participation and payout status
- **Contribution Records**: Maintains history of all contributions
- **Cycle Management**: Controls rotation and payout scheduling

### Public Functions

- `create-pool`: Initialize a new savings pool
- `add-member`: Add a participant to the pool
- `contribute`: Submit a contribution for the current cycle
- `process-payout`: Distribute pool funds to the cycle recipient
- `get-pool-info`: Query pool details and status
- `get-member-info`: Check member contribution and payout status

## Use Cases

- **Community Savings Groups**: Traditional village savings associations
- **Workplace Savings Circles**: Colleague-based savings pools
- **Family Funds**: Extended family financial cooperation
- **Small Business Networks**: Merchant and trader savings groups

## Technical Details

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token**: STX (Stacks tokens)
- **Testing**: Clarinet framework

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Project Structure

```
village-savings-pool/
├── contracts/
│   └── village-savings-pool.clar
├── tests/
│   └── village-savings-pool.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── commit-message.txt
│   ├── pr-title.txt
│   └── pr-description.md
├── Clarinet.toml
├── package.json
└── README.md
```

## Safety Considerations

- Always verify member trustworthiness before adding them to a pool
- Ensure all members understand the commitment required
- Pool funds are locked until proper payout conditions are met
- Smart contract code is immutable once deployed

## License

MIT License
