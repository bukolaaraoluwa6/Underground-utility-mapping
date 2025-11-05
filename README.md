# Underground Utility Mapping

## Overview

The Underground Utility Mapping system is a blockchain-based infrastructure management platform designed to map underground utilities, prevent dig-ins, coordinate excavation permits, and maintain comprehensive infrastructure records. This smart contract solution provides a transparent, immutable record of utility locations and excavation activities.

## Purpose

This platform addresses critical infrastructure safety challenges by:
- Creating permanent records of underground utility locations
- Managing dig permit requests and approvals
- Coordinating locate requests with utility operators
- Preventing excavation conflicts through automated conflict detection
- Maintaining historical records of infrastructure changes

## Features

### Utility Mapping
- Register underground utilities with precise location data
- Track utility type (water, gas, electric, telecommunications, sewer)
- Record installation dates and specifications
- Associate utilities with responsible operators

### Dig Permit Management
- Submit excavation permit requests with location details
- Automated conflict detection with existing utilities
- Multi-stakeholder approval workflow
- Permit expiration tracking

### Locate Request Coordination
- Request utility locates before excavation
- Track locate request status and completion
- Coordinate with multiple utility operators
- Emergency locate prioritization

### Infrastructure Records
- Immutable history of utility installations
- Excavation activity logging
- Conflict and incident tracking
- Compliance audit trails

## Smart Contract Architecture

### Core Contract: `utility-mapper`

The main contract implements:
- **Utility Registration**: Map and record underground infrastructure
- **Permit Processing**: Handle excavation permit lifecycle
- **Locate Coordination**: Manage utility locate requests
- **Conflict Prevention**: Detect and prevent excavation conflicts
- **Record Maintenance**: Store comprehensive infrastructure data

### Data Structures

- **Utilities Map**: Stores utility location and specifications
- **Permits Map**: Tracks excavation permits and approvals
- **Locate Requests Map**: Manages utility locate coordination
- **Conflicts Log**: Records detected conflicts and resolutions

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js and npm (for testing)

### Installation

```bash
# Clone the repository
git clone https://github.com/bukolaaraoluwa6/Underground-utility-mapping.git

# Navigate to project directory
cd Underground-utility-mapping

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Open Clarinet console for interactive testing
clarinet console

# Check all contracts
clarinet check
```

## Usage Examples

### Register Underground Utility

```clarity
(contract-call? .utility-mapper register-utility
  {
    location: {x: u1000, y: u2000, depth: u5},
    utility-type: "gas",
    operator: tx-sender,
    installation-date: u1234567890
  }
)
```

### Submit Dig Permit Request

```clarity
(contract-call? .utility-mapper submit-permit-request
  {
    excavation-area: {x-start: u950, x-end: u1050, y-start: u1950, y-end: u2050},
    start-date: u1234567890,
    duration-days: u7,
    purpose: "Water line installation"
  }
)
```

### Request Utility Locate

```clarity
(contract-call? .utility-mapper request-locate
  {
    permit-id: u1,
    area: {x-start: u950, x-end: u1050, y-start: u1950, y-end: u2050},
    is-emergency: false
  }
)
```

## Security Considerations

- Only authorized operators can register utilities
- Multi-signature approval for high-risk excavations
- Immutable record preventing data tampering
- Emergency override capabilities for critical situations
- Comprehensive audit logging

## Testing

The project includes comprehensive test coverage:

```bash
# Run all tests
npm test

# Run specific test file
npm test -- tests/utility-mapper.test.ts
```

## Deployment

Contracts can be deployed to Stacks blockchain:

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet (requires additional configuration)
clarinet deploy --mainnet
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Roadmap

- [ ] Mobile app integration for field workers
- [ ] GIS integration for visual mapping
- [ ] Real-time conflict alerts
- [ ] Multi-jurisdiction support
- [ ] Integration with 811 call-before-you-dig systems

## Acknowledgments

Built with Clarity smart contract language on the Stacks blockchain, providing security and transparency for critical infrastructure management.
