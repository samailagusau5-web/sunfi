
SunFi is a blockchain-based platform for tokenizing renewable solar energy production. The system allows solar panel owners to register their installations, track energy production, tokenize energy units, and enable trading of solar energy tokens among participants.

## Core Features

### 1. Solar Installation Registration
- Register solar panel installations with capacity and location
- Track installation owners and metadata
- Monitor installation status and lifetime production

### 2. Energy Production Tracking
- Record daily energy production in kilowatt-hours (kWh)
- Validate production against installation capacity
- Maintain cumulative production statistics

### 3. Energy Tokenization
- Convert verified energy production into tradeable tokens
- 1 token = 1 kWh of solar energy produced
- Track token balances for all participants

### 4. Energy Trading Marketplace
- Create buy and sell orders for energy tokens
- Match orders and execute trades
- Maintain order book and trade history

### 5. Verification System
- Energy production verification by authorized verifiers
- Quality assurance for tokenized energy
- Track verification history

## Smart Contract Architecture

The SunFi platform consists of a single comprehensive smart contract that manages:

- Solar installation registry
- Energy production records
- Token minting and balance management
- Trading marketplace and order matching
- Verification system

## Key Data Structures

- **Solar Installations**: Capacity, owner, location, total production
- **Energy Records**: Daily production entries with verification status
- **Token Balances**: Energy token holdings per user
- **Trade Orders**: Buy/sell orders with price and quantity
- **Verifiers**: Authorized accounts for production verification

## Technology Stack

- **Language**: Clarity (Smart Contract)
- **Blockchain**: Stacks
- **Development Tool**: Clarinet CLI
- **Testing**: Clarinet test framework

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
cd sunfi
clarinet check
```

### Running Tests

```bash
clarinet test
```

## Usage Examples

### Register Solar Installation
Register a new solar panel installation with capacity and location details.

### Record Energy Production
Log daily energy production for a registered installation.

### Verify Production
Authorized verifiers can verify recorded energy production.

### Mint Energy Tokens
Convert verified production into tradeable energy tokens.

### Create Trade Order
List energy tokens for sale or create buy orders.

### Execute Trade
Match and execute trades between buyers and sellers.

## Security Features

- Owner-only access controls for installations
- Authorized verifier system
- Production capacity validation
- Double-minting prevention
- Safe arithmetic operations

## Business Model

SunFi enables:
- Solar producers to monetize excess energy
- Consumers to purchase verified renewable energy credits
- Transparent tracking of renewable energy production
- Decentralized energy trading marketplace

## Future Enhancements

- Multi-installation portfolios
- Time-based pricing mechanisms
- Carbon credit integration
- Geographic energy tracking
- Automated settlement systems

## License

MIT License

## Contributing

Contributions welcome! Please follow Clarity best practices and include tests for new features.

## Support

For questions and support, please open an issue in the project repository.
