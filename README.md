
A decentralized marketplace for trading used industrial components, promoting circular economy principles through blockchain technology.

## Overview

ReUse is a smart contract-based marketplace that enables businesses and individuals to buy, sell, and trade used industrial components. By facilitating the reuse of industrial parts, the platform reduces waste, lowers costs, and promotes sustainable manufacturing practices.

## Features

### Core Functionality
- **Component Listing**: List used industrial components with detailed specifications
- **Marketplace Trading**: Buy and sell components with automated escrow
- **Quality Ratings**: Rate and review component quality and seller reliability  
- **Search & Discovery**: Find components by category, condition, and specifications
- **Price Management**: Dynamic pricing with market-driven valuations

### Component Management
- **Detailed Specifications**: Store technical details, dimensions, and compatibility
- **Condition Tracking**: Track component wear, maintenance history, and remaining lifespan
- **Certification**: Verify component authenticity and compliance standards
- **Image Storage**: Store component photos and documentation hashes

### Transaction System
- **Secure Escrow**: Automated escrow system for safe transactions
- **Payment Processing**: Handle payments in STX tokens
- **Dispute Resolution**: Basic dispute handling mechanisms
- **Transaction History**: Complete audit trail of all marketplace activities

## Smart Contract Architecture

### Data Structures
- **Components**: Store component details, specifications, and pricing
- **Users**: Manage user profiles, ratings, and transaction history
- **Transactions**: Track all buy/sell operations and escrow states
- **Reviews**: Store quality ratings and feedback

### Key Functions
- `list-component`: Add new components to the marketplace
- `buy-component`: Purchase components with escrow protection
- `update-component`: Modify component details and availability
- `rate-component`: Submit quality ratings and reviews
- `resolve-dispute`: Handle transaction disputes
- `withdraw-funds`: Release escrowed payments

## Installation & Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli)
- Node.js 16+ (for testing)

### Setup
1. Clone this repository
2. Install dependencies: `npm install`
3. Run tests: `clarinet test`
4. Check contracts: `clarinet check`

### Deployment
1. Configure network settings in `settings/`
2. Deploy contracts: `clarinet deploy`
3. Initialize marketplace parameters

## Usage Examples

### Listing a Component
```clarity
(contract-call? .reuse-marketplace list-component 
  "Industrial Motor" 
  "High-efficiency 10HP motor, 1800 RPM"
  u5000000  ;; 5 STX price
  u85       ;; 85% condition
  "motor")  ;; category
```

### Purchasing a Component
```clarity
(contract-call? .reuse-marketplace buy-component u1)
```

### Rating a Transaction
```clarity
(contract-call? .reuse-marketplace rate-component u1 u4 "Great condition, fast shipping")
```

## Testing

Run the test suite:
```bash
clarinet test
```

Run contract checks:
```bash
clarinet check
```

## Business Model

### Revenue Streams
- Transaction fees (2.5% per successful trade)
- Premium listing features
- Certification services
- Data analytics for supply chain optimization

### Target Market
- Manufacturing companies seeking cost-effective components
- Industrial equipment refurbishers
- Maintenance and repair operations (MRO)
- Sustainability-focused organizations

## Environmental Impact

- **Waste Reduction**: Extends component lifecycle by facilitating reuse
- **Carbon Footprint**: Reduces manufacturing emissions through component reuse
- **Resource Conservation**: Minimizes raw material consumption
- **Circular Economy**: Promotes sustainable manufacturing practices

## Roadmap

### Phase 1 (Current)
- Basic marketplace functionality
- Component listing and trading
- User rating system

### Phase 2
- Advanced search and filtering
- Integration with IoT sensors for condition monitoring
- Mobile application

### Phase 3
- AI-powered component matching
- Supply chain analytics
- Cross-border trading support

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Contact

For questions or support, please open an issue on GitHub.

## Disclaimer

This smart contract is provided as-is. Users should conduct their own security audits before using in production environments.