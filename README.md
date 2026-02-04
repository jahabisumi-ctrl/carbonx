## Overview

CarbonX is a decentralized marketplace for trading verified carbon emission credits as NFTs. Each NFT represents a verified carbon offset credit that can be bought, sold, and retired to claim environmental impact.

## Features

- **Mint Carbon Credits**: Create NFTs representing verified carbon offset credits
- **Marketplace Trading**: List, buy, and transfer carbon credit NFTs
- **Credit Retirement**: Permanently retire credits to claim emission offsets
- **Verification System**: Track verification status and metadata for each credit
- **Price Discovery**: Market-based pricing for carbon credits
- **Ownership Tracking**: Complete history of credit ownership and retirement

## Contract Architecture

### Core Functions

1. **Minting**: Authorized verifiers can mint new carbon credits with metadata
2. **Listing**: Owners can list credits for sale at specified prices
3. **Trading**: Buy and sell carbon credits on the marketplace
4. **Retirement**: Permanently retire credits to claim environmental impact
5. **Verification**: Track verification details and credit authenticity

## Data Structures

- **Carbon Credits**: NFT tokens with unique IDs, metadata, and verification info
- **Listings**: Active marketplace listings with prices
- **Retired Credits**: Permanent record of retired offsets
- **Verifiers**: Authorized entities that can mint credits

## Usage

### For Verifiers
- Mint new carbon credits with project details
- Update verification status

### For Traders
- List credits for sale
- Purchase credits from marketplace
- Transfer credits to other addresses

### For Offset Claimants
- Retire credits to claim emission offsets
- View retirement history

## Technology

- **Language**: Clarity Smart Contract
- **Blockchain**: Stacks
- **Development Tool**: Clarinet

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## License

MIT
