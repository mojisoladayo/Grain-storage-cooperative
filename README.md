# Grain Storage Cooperative

## Overview

The Grain Storage Cooperative platform is a blockchain-based agricultural system managing shared grain storage facilities, quality testing, and commodity price hedging for farmers and cooperatives.

## Purpose

- **Manage Storage Allocations**: Track member storage space and grain inventory
- **Conduct Quality Testing**: Record grain quality assessments and grades
- **Track Inventory Levels**: Monitor grain quantities and turnover
- **Coordinate Hedging**: Manage commodity price hedging strategies
- **Optimize Pricing**: Fair pricing mechanisms for storage and grain sales

## Key Features

### Storage Management
- Member storage space allocation
- Grain deposit and withdrawal tracking
- Facility capacity monitoring
- Storage fee calculation

### Quality Testing
- Grain quality grading
- Moisture content testing
- Contamination checks
- Grade certification

### Inventory Tracking
- Real-time grain quantity monitoring
- Variety and grade tracking
- Aging and rotation management
- Loss and shrinkage recording

### Price Hedging
- Commodity futures tracking
- Hedge position management
- Market price monitoring
- Risk mitigation strategies

## Smart Contract

The `grain-storage-manager` contract manages storage allocations, quality tests, inventory, hedging positions, and pricing for transparent cooperative operations.

## Getting Started

```bash
git clone https://github.com/chineduofor/Grain-storage-cooperative.git
cd Grain-storage-cooperative
npm install
clarinet check
```

## Contract Functions

**Administrative:**
- `allocate-storage`: Assign storage space to members
- `record-quality-test`: Log grain quality assessments
- `create-hedge-position`: Initiate price hedging
- `update-market-price`: Set current commodity prices

**Member:**
- `deposit-grain`: Store grain in facility
- `withdraw-grain`: Remove grain from storage
- `request-quality-test`: Initiate grain testing
- `sell-grain`: List grain for sale

**Query:**
- `get-storage-allocation`: View member storage details
- `get-inventory-level`: Check grain quantities
- `get-quality-grade`: Access grain quality data
- `get-hedge-position`: Review hedging status

## License

MIT License

## Support

Contact: mojisoladayo012@gmail.com

Built with Clarity on Stacks blockchain for transparent agricultural commodity management.
