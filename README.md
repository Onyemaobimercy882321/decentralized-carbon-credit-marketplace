# Decentralized Carbon Credit Marketplace

A blockchain-based platform for transparent and verifiable carbon credit trading. This project enables environmental projects to mint and sell carbon offset tokens while ensuring authenticity through IoT sensors and satellite data verification.

## Core Features

- Mint verified carbon credits as tradable tokens
- Track and verify carbon sequestration using IoT sensors and satellite data
- Transparent retirement of carbon credits
- Immutable record keeping of environmental impact
- Real-time monitoring and fraud prevention

## Smart Contracts

### Carbon Credit Token (carbon-credit-token.clar)
- Handles minting and management of carbon credit tokens
- Implements transfer and retirement functionality
- Maintains records of environmental impact
- Links tokens to verified sequestration projects

### Environmental Data Oracle (environmental-data-oracle.clar)
- Integrates IoT sensor data and satellite imagery
- Validates project claims before credit issuance
- Provides ongoing project monitoring
- Implements fraud detection mechanisms

## Getting Started

1. Install dependencies:
```bash
npm install
```

2. Run tests:
```bash
npm test
```

3. Check contracts:
```bash
clarinet check
```

## Development

The project uses Clarinet for smart contract development and testing. Each contract is thoroughly tested and verified before deployment.

## License

MIT License