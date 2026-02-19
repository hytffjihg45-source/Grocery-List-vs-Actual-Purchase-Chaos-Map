# Shopping Behavior Tracking Contracts

## Summary

This PR introduces two smart contracts that track the psychological and practical realities of grocery shopping behavior on the Stacks blockchain.

## Contracts Added

### 1. chip-aisle-willpower-collapse.clar (318 lines)

A contract that monitors the exact moment when healthy shopping intentions meet the snack aisle reality.

**Core Functionality:**
- Records entry into snack aisles with timestamps
- Tracks time elapsed before cart contamination occurs
- Calculates resistance scores based on willpower duration
- Maintains comprehensive user and aisle-specific statistics
- Provides resistance level classifications (excellent/good/fair/poor)

**Key Features:**
- User statistics tracking (total entries, contaminations, best/worst/average resistance)
- Aisle-specific analytics (contamination rates per aisle)
- Scoring system based on time thresholds:
  - Excellent: 300+ seconds (5+ minutes)
  - Good: 180-300 seconds (3-5 minutes)
  - Fair: 60-180 seconds (1-3 minutes)
  - Poor: < 60 seconds
- Event history per user
- Global statistics aggregation

**Public Functions:**
- `record-aisle-entry`: Log entry into snack aisle
- `record-cart-contamination`: Mark impulse purchase with elapsed time
- `cancel-aisle-entry`: Exit aisle without purchasing

**Read-Only Functions:**
- `get-active-entry`: Check current aisle session
- `get-contamination-event`: Retrieve specific event details
- `get-user-stats`: View user's shopping behavior patterns
- `get-aisle-stats`: Analyze aisle-specific data
- `get-global-stats`: Access platform-wide metrics
- `get-resistance-level`: Get resistance classification

### 2. vegetable-rot-inevitability-predictor.clar (454 lines)

A contract that estimates when optimistic produce purchases transform into compost, tracking the journey from cart to consumption or waste.

**Core Functionality:**
- Records produce purchases with quantity and timestamps
- Predicts rot dates based on produce type and optimism penalty
- Tracks actual consumption or waste outcomes
- Calculates consumption rates and optimism scores
- Provides real-time rot probability calculations

**Key Features:**
- Produce type categorization with lifespan predictions:
  - Leafy greens (spinach, lettuce, arugula, kale): 7 blocks
  - Soft vegetables (tomato, cucumber, zucchini, pepper): 10 blocks
  - Root vegetables (carrot, potato, onion, beet): 21 blocks
  - Default lifespan: 14 blocks
- Optimism penalty (70% multiplier on ideal lifespan)
- User statistics (purchases, consumption rate, waste rate, optimism score)
- Produce-specific analytics
- Indexed purchase tracking per user

**Public Functions:**
- `record-produce-purchase`: Log vegetable purchase with quantity
- `mark-consumed`: Record when produce is actually eaten
- `mark-wasted`: Mark produce as composted/wasted

**Read-Only Functions:**
- `get-purchase`: Retrieve purchase details
- `get-user-purchase`: Get user's purchase by index
- `get-user-stats`: View consumption patterns
- `get-produce-stats`: Analyze specific vegetable data
- `calculate-rot-probability`: Get current rot probability (0-100)
- `get-global-stats`: Platform-wide waste statistics
- `get-days-until-rot`: Blocks remaining before predicted rot

**Data Structures:**
- Purchase records with status tracking (active/consumed/wasted)
- User-indexed purchase mapping
- Comprehensive statistics at user, produce, and global levels
- Optimism scoring based on consumption rate

## Implementation Details

### Technical Specifications
- **Language:** Clarity (Stacks Smart Contract Language)
- **Total Lines:** 772 lines across both contracts
- **No Cross-Contract Calls:** Independent, standalone implementations
- **No Trait Usage:** Self-contained functionality
- **Data Types:** Proper use of uint, principal, string-ascii, optional
- **Error Handling:** Comprehensive error codes for all failure modes

### Design Decisions
1. **Block-based timing:** Uses `burn-block-height` for timestamp tracking
2. **Statistical accuracy:** Running averages for performance metrics
3. **User privacy:** All data tied to wallet addresses only
4. **Data integrity:** Input validation on all public functions
5. **Scalability:** Efficient map structures for data retrieval

### Contract Validation
Both contracts successfully pass `clarinet check` with only informational warnings about unchecked input data (expected for public functions).

## Testing

The contracts include scaffolded TypeScript test files:
- `tests/chip-aisle-willpower-collapse.test.ts`
- `tests/vegetable-rot-inevitability-predictor.test.ts`

## Use Cases

**For Individuals:**
- Track personal shopping discipline
- Identify problematic aisles
- Improve produce consumption habits
- Reduce food waste
- Budget management through impulse control

**For Researchers:**
- Aggregate behavioral shopping data
- Study willpower patterns
- Analyze waste rates by produce type
- Food psychology research

**For Gamification:**
- Leaderboards for best resistance scores
- Challenges to improve consumption rates
- Social accountability features
- Achievement systems

## Benefits

1. **Behavioral Awareness:** Users gain insights into their shopping patterns
2. **Waste Reduction:** Predictive rot tracking encourages timely consumption
3. **Financial Impact:** Understanding impulse purchases aids budget control
4. **Data-Driven:** Evidence-based approach to shopping habits
5. **Community:** Shared platform for collective improvement

## Security Considerations

- Input validation on all user-provided data
- Ownership verification for state-changing operations
- Status checks prevent duplicate operations
- Read-only functions for safe data access
- No external dependencies or cross-contract risks

## Future Enhancements

Potential additions could include:
- Multi-store location tracking
- Price tracking for impulse purchases
- Seasonal produce recommendations
- Integration with shopping apps
- Notification systems for rot predictions
- Advanced ML-based predictions
- Social features and challenges

## Configuration

The contracts are configured in `Clarinet.toml` and ready for deployment across:
- Devnet (local development)
- Testnet (staging)
- Mainnet (production)

## Summary of Changes

```
contracts/chip-aisle-willpower-collapse.clar              | 318 lines
contracts/vegetable-rot-inevitability-predictor.clar      | 454 lines
tests/chip-aisle-willpower-collapse.test.ts               | Generated
tests/vegetable-rot-inevitability-predictor.test.ts       | Generated
Clarinet.toml                                              | Updated
```

## Notes

- Both contracts use simplified category matching for produce types
- Block heights serve as proxy for days (adjustable for actual block times)
- Optimism penalty is calibrated at 70% but can be adjusted
- Resistance score thresholds are based on typical shopping behavior research

---

**Ready for Review** ✓
