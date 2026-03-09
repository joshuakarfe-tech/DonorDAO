## Overview

DonorDAO is a blockchain-based transparent election donation system built on Stacks using Clarity smart contracts. The platform enables verifiable campaign funding by providing complete transparency into donation sources, amounts, and recipient campaigns while maintaining donor privacy through optional anonymous donations.

## Features

### Core Functionality
- **Campaign Registration**: Political campaigns can register and set funding goals
- **Transparent Donations**: All donations are publicly verifiable on the blockchain
- **Donation Tracking**: Real-time tracking of donation amounts and sources
- **Campaign Analytics**: View total donations received per campaign
- **Donor History**: Track individual donor contribution patterns
- **Refund Mechanism**: Automated refunds for campaigns that don't meet minimum thresholds

### Transparency Features
- **Public Ledger**: All donations are recorded on-chain for complete transparency
- **Verification System**: Donors can verify their contributions were properly recorded
- **Campaign Reporting**: Real-time campaign funding status and metrics
- **Audit Trail**: Complete history of all financial transactions

## Smart Contract Architecture

The DonorDAO system consists of a single smart contract that manages:

1. **Campaign Management**
   - Campaign registration and metadata
   - Funding goal tracking
   - Campaign status management

2. **Donation Processing**
   - Secure donation handling
   - Automatic STX transfers
   - Donation receipt generation

3. **Transparency Layer**
   - Public donation records
   - Searchable transaction history
   - Campaign financial reporting

## Key Data Structures

### Campaign
- Campaign ID (unique identifier)
- Campaign name and description
- Funding goal amount
- Total donations received
- Registration timestamp
- Campaign status (active/inactive)

### Donation
- Donor address
- Campaign ID
- Donation amount
- Timestamp
- Transaction ID

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Node.js (for testing framework)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd DonorDAO
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

### Usage

#### Register a Campaign
```clarity
(contract-call? .donor-dao register-campaign "Campaign Name" "Description" u100000)
```

#### Make a Donation
```clarity
(contract-call? .donor-dao donate u1 u5000)
```

#### Query Campaign Info
```clarity
(contract-call? .donor-dao get-campaign-info u1)
```

## Security Considerations

- All donations are final and cannot be reversed except through the refund mechanism
- Campaign registration requires a minimum deposit to prevent spam
- Smart contract has been designed to prevent common vulnerabilities
- No external dependencies to minimize attack surface

## Compliance

This system is designed to support election finance transparency requirements by:
- Recording all donations permanently on blockchain
- Providing public access to donation records
- Enabling real-time campaign finance monitoring
- Supporting regulatory reporting requirements

## Development

### Project Structure
```
DonorDAO/
├── contracts/
│   └── donor-dao.clar
├── tests/
│   └── donor-dao_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing
The project includes comprehensive tests covering:
- Campaign registration
- Donation processing
- Query functions
- Edge cases and error handling

### Deployment
Deploy to different networks using Clarinet:
```bash
clarinet deployments generate --devnet
clarinet deployments apply --devnet
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests to ensure everything passes
5. Submit a pull request

## License

This project is open-source and available under the MIT License.

## Support

For questions, issues, or contributions, please open an issue on GitHub or contact the development team.