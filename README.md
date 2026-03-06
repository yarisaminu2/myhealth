MyHealth is a decentralized smart contract system that enables users to tokenize and monetize their medical data while maintaining full ownership and control. The platform allows healthcare data owners to grant access to their data in exchange for compensation, creating a transparent marketplace for health information.

## Key Features

- **Data Ownership**: Users register and maintain complete control over their health data
- **Access Marketplace**: Data consumers (researchers, institutions) can request access to anonymized health data
- **Tokenized Transactions**: All data access is paid for using STX tokens
- **Privacy Controls**: Users set their own pricing and approve/deny access requests
- **Revenue Tracking**: Transparent recording of all data transactions and earnings
- **Data Categories**: Support for multiple health data types (medical records, genomics, wearables, etc.)
- **Access Duration**: Time-limited access grants with automatic expiration
- **Reputation System**: Track data quality and consumer behavior

## How It Works

1. **Data Owner Registration**: Users register their health data profiles with categories and pricing
2. **Access Requests**: Data consumers request access to specific data categories
3. **Owner Approval**: Data owners review and approve/deny requests
4. **Payment & Access**: Upon approval, payment is processed and access is granted
5. **Access Management**: Time-based access control with revocation capabilities
6. **Revenue Distribution**: Earnings are tracked and withdrawable by data owners

## Contract Functions

### Data Owner Functions
- Register health data profile
- Update data availability and pricing
- Approve/deny access requests
- Revoke active access grants
- Withdraw earned revenue

### Data Consumer Functions
- Request data access
- Make payments for approved access
- View access status and history

### Administrative Functions
- Platform fee management
- Emergency pause functionality
- Statistics and reporting

## Data Categories

- Medical Records
- Genomic Data
- Wearable Device Data
- Lab Results
- Imaging Data
- Prescription History
- Mental Health Records
- Other Health Data

## Use Cases

- **Medical Research**: Researchers access diverse patient data for studies
- **Drug Development**: Pharmaceutical companies analyze real-world health outcomes
- **AI Training**: Machine learning companies train healthcare AI models
- **Public Health**: Health organizations track population health trends
- **Insurance**: Actuarial analysis using anonymized health data

## Security & Privacy

- On-chain ownership verification
- Access control through smart contract logic
- No personal identifying information stored on-chain
- Time-limited access grants
- Revocation capabilities for data owners

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
```bash
clarinet integrate
```

## Project Structure

```
myhealth/
├── contracts/
│   └── health-data-marketplace.clar
├── tests/
├── settings/
├── docs/
└── README.md
```

## License

MIT License

## Contributing

Contributions are welcome! Please open an issue or submit a pull request.

## Support

For questions or issues, please open a GitHub issue.
