# Grocery List vs Actual Purchase Chaos Map

## Overview

A blockchain-based system that tracks the eternal struggle between planned grocery shopping and impulse buying reality. This smart contract platform monitors shopping behavior patterns, measuring the gap between healthy intentions and snack aisle temptations.

## Description

Compares healthy shopping list against impulse buy reality through two core tracking mechanisms:

1. **Willpower Collapse Tracking** - Monitors the exact moment when good intentions meet the chip aisle
2. **Produce Optimism Predictor** - Estimates the lifecycle of vegetables from cart to compost

## Smart Contracts

### chip-aisle-willpower-collapse

Tracks seconds between entering snack aisle and cart contamination. This contract records:
- Entry timestamps into snack zones
- Time-to-contamination metrics
- Impulse purchase patterns
- Willpower resistance scores
- Historical collapse rates

**Key Features:**
- Real-time willpower monitoring
- Contamination event logging
- Statistical analysis of shopping behavior
- Aisle-specific tracking
- User resistance scoring system

### vegetable-rot-inevitability-predictor

Estimates when optimistic produce purchases become compost. This contract manages:
- Produce purchase tracking
- Freshness decay calculations
- Rot probability predictions
- Consumption vs waste ratios
- Optimism calibration metrics

**Key Features:**
- Purchase date recording
- Decay rate predictions
- Consumption tracking
- Waste pattern analysis
- Optimism adjustment algorithms

## Technical Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing:** Vitest

## Project Structure

```
Grocery-List-vs-Actual-Purchase-Chaos-Map/
├── contracts/
│   ├── chip-aisle-willpower-collapse.clar
│   └── vegetable-rot-inevitability-predictor.clar
├── tests/
│   ├── chip-aisle-willpower-collapse.test.ts
│   └── vegetable-rot-inevitability-predictor.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v16 or higher)
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/hytffjihg45-source/Grocery-List-vs-Actual-Purchase-Chaos-Map.git
cd Grocery-List-vs-Actual-Purchase-Chaos-Map
```

2. Install dependencies:
```bash
npm install
```

### Development

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
npm test
```

Start local development environment:
```bash
clarinet console
```

## Contract Interactions

### chip-aisle-willpower-collapse

**Record Entry:**
```clarity
(contract-call? .chip-aisle-willpower-collapse record-aisle-entry)
```

**Record Contamination:**
```clarity
(contract-call? .chip-aisle-willpower-collapse record-cart-contamination u120)
```

**Get Statistics:**
```clarity
(contract-call? .chip-aisle-willpower-collapse get-user-stats tx-sender)
```

### vegetable-rot-inevitability-predictor

**Record Purchase:**
```clarity
(contract-call? .vegetable-rot-inevitability-predictor record-produce-purchase "spinach" u500)
```

**Predict Rot Date:**
```clarity
(contract-call? .vegetable-rot-inevitability-predictor calculate-rot-probability u1)
```

**Mark as Consumed:**
```clarity
(contract-call? .vegetable-rot-inevitability-predictor mark-consumed u1)
```

## Data Models

### Willpower Event
- User address
- Entry timestamp
- Contamination timestamp
- Seconds to collapse
- Resistance score

### Produce Purchase
- Purchase ID
- Item name
- Purchase date
- Quantity (grams)
- Estimated rot date
- Consumption status

## Use Cases

1. **Personal Shopping Accountability** - Track your own shopping patterns and improve decision-making
2. **Behavioral Research** - Aggregate anonymous data for shopping behavior studies
3. **Gamification** - Compete with friends for best willpower scores
4. **Waste Reduction** - Predict and prevent food waste through better planning
5. **Budget Management** - Understand impulse buying patterns to control spending

## Security Considerations

- All user data is associated with wallet addresses
- No personal information is stored on-chain
- Users have full control over their data
- Read-only functions for statistics don't modify state
- Input validation prevents invalid data entries

## Future Enhancements

- Integration with shopping apps
- Real-time notifications
- Leaderboard systems
- Machine learning predictions
- Multi-store tracking
- Family account linking

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or suggestions:
- Open an issue on GitHub
- Contact: github.com/hytffjihg45-source

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.

---

*"The road to the produce aisle is paved with good intentions, but the chip aisle is paved with regret."*
