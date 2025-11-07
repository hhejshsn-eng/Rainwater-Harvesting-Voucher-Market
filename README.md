# Rainwater Harvesting Voucher Market

## Overview

The Rainwater Harvesting Voucher Market is a blockchain-based system that tokenizes subsidies for rainwater harvesting infrastructure. By issuing digital vouchers on the Stacks blockchain, this platform enables transparent, verifiable, and efficient distribution of financial support for rooftop and farm pond rainwater collection systems.

## Problem Statement

Traditional subsidy distribution for water conservation infrastructure faces several challenges:

- **Lack of transparency** in subsidy allocation and usage
- **Inefficient verification** of installation completion
- **Regional constraints** not properly enforced
- **Payment delays** between installation and subsidy release
- **Limited tracking** of installer performance and compliance

## Solution

This system leverages smart contracts on the Stacks blockchain to create a tokenized voucher marketplace that addresses these challenges through:

1. **Digital Vouchers**: ERC-1155-style tokens representing subsidy allocations
2. **Geographic Constraints**: Region-specific voucher distribution
3. **Installer Verification**: Authorized installer network with escrow-based payments
4. **Proof of Installation**: On-chain verification of completed installations
5. **Automated Escrow**: Smart contract-managed fund release upon verification

## System Architecture

### Smart Contracts

#### 1. Harvest Voucher Contract (`harvest-voucher.clar`)

The harvest voucher contract implements a multi-token system for managing subsidy vouchers.

**Key Features:**
- Multi-token voucher system (inspired by ERC-1155)
- Region-based voucher constraints
- Installer authorization management
- Voucher minting, transfer, and redemption
- Balance tracking and supply management

**Core Functions:**
- `mint-vouchers`: Issue new vouchers to eligible recipients
- `transfer-voucher`: Transfer vouchers between addresses
- `redeem-voucher`: Redeem vouchers for installation services
- `authorize-installer`: Add installers to authorized network
- `check-eligibility`: Verify regional and installer constraints

#### 2. Installer Escrow Contract (`installer-escrow.clar`)

The installer escrow contract manages secure payment flows between voucher holders and installers.

**Key Features:**
- Escrow creation and management
- Installation verification workflow
- First-fill proof submission and validation
- Automated fund release upon completion
- Dispute resolution mechanisms

**Core Functions:**
- `create-escrow`: Lock funds for installation project
- `submit-installation-proof`: Installer submits completion evidence
- `submit-first-fill-proof`: Provide proof of water collection
- `release-funds`: Release payment upon successful verification
- `cancel-escrow`: Handle cancellations and refunds

## Use Cases

### 1. Homeowner Subsidy
A homeowner receives vouchers for installing a rooftop rainwater harvesting system. They select an authorized installer, create an escrow, and receive their subsidy upon verified installation and first water collection.

### 2. Agricultural Support
Farmers receive vouchers for farm pond construction. The vouchers are region-specific, ensuring subsidies target areas with water scarcity. Payments release automatically after installation and filling verification.

### 3. Installer Network Management
Government agencies or NGOs can manage authorized installer networks, ensuring quality standards and regional coverage for rainwater harvesting installations.

## Technical Stack

- **Blockchain**: Stacks (Bitcoin-secured smart contracts)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Token Standard**: Multi-token (ERC-1155 inspired)

## Benefits

### For Recipients
- Transparent subsidy allocation
- Faster payment processing
- Choice of authorized installers
- Permanent installation records

### For Installers
- Guaranteed payment through escrow
- Streamlined verification process
- Access to subsidy-backed projects
- On-chain reputation building

### For Administrators
- Automated compliance checking
- Real-time tracking of subsidy usage
- Reduced administrative overhead
- Verifiable impact metrics

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
git clone https://github.com/hhejshsn-eng/Rainwater-Harvesting-Voucher-Market.git
cd Rainwater-Harvesting-Voucher-Market
npm install
```

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet integrate
```

## Project Structure

```
Rainwater-Harvesting-Voucher-Market/
├── contracts/
│   ├── harvest-voucher.clar        # Voucher token contract
│   └── installer-escrow.clar       # Escrow management contract
├── tests/
│   ├── harvest-voucher.test.ts     # Voucher contract tests
│   └── installer-escrow.test.ts    # Escrow contract tests
├── settings/
│   ├── Devnet.toml                 # Development network config
│   ├── Testnet.toml                # Testnet configuration
│   └── Mainnet.toml                # Mainnet configuration
├── Clarinet.toml                   # Project configuration
├── package.json                    # Node dependencies
└── README.md                       # This file
```

## Workflow Example

1. **Voucher Issuance**: Administrator mints vouchers for eligible recipients in specific regions
2. **Installer Selection**: Recipient selects an authorized installer for their region
3. **Escrow Creation**: Recipient creates escrow with vouchers as payment
4. **Installation**: Installer completes rainwater harvesting system installation
5. **Proof Submission**: Installer submits installation completion proof
6. **First Fill**: Recipient submits proof of first water collection
7. **Fund Release**: Smart contract automatically releases funds to installer
8. **Completion**: System records successful installation on-chain

## Governance & Administration

The system supports multiple administrative roles:

- **Voucher Administrators**: Issue and manage vouchers
- **Installer Authorizers**: Approve and manage installer network
- **Verifiers**: Validate installation and first-fill proofs
- **Dispute Resolvers**: Handle escrow disputes if needed

## Security Considerations

- All state changes are validated against authorization checks
- Escrow funds are locked and can only be released through verified workflows
- Regional constraints prevent voucher misuse
- Installer authorization prevents fraud
- Immutable audit trail of all transactions

## Roadmap

### Phase 1 (Current)
- ✅ Core voucher and escrow contracts
- ✅ Basic authorization and verification

### Phase 2 (Planned)
- Multi-signature verification for large installations
- Reputation scoring for installers
- Integration with IoT sensors for automated first-fill verification

### Phase 3 (Future)
- Cross-chain voucher compatibility
- Carbon credit integration for water conservation
- Mobile application for recipient and installer management

## Contributing

Contributions are welcome! Please read our contributing guidelines before submitting pull requests.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contact & Support

For questions, issues, or collaboration opportunities:

- **GitHub**: [hhejshsn-eng](https://github.com/hhejshsn-eng)
- **Issues**: [GitHub Issues](https://github.com/hhejshsn-eng/Rainwater-Harvesting-Voucher-Market/issues)

## Acknowledgments

This project aims to support sustainable water management and conservation efforts through blockchain technology. Special thanks to the Stacks community and Clarity developers for their excellent tools and documentation.

---

**Built with 💧 for a sustainable future**
