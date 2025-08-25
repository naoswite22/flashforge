# Flash Forge ⚡

A cutting-edge flash loan protocol on Stacks blockchain enabling collateral-free borrowing, automated arbitrage, and advanced DeFi strategies.

## 🚀 Overview

Flash Forge revolutionizes DeFi on Stacks by providing instant, collateral-free loans that must be repaid within the same transaction window. Perfect for arbitrage, liquidations, collateral swaps, and other advanced DeFi strategies. The protocol features multi-pool liquidity, credit scoring, and built-in arbitrage detection.

## ⚡ Core Features

### 1. **Flash Loan Mechanism**
- **Instant Borrowing**: No collateral required
- **10-Block Window**: Flexible repayment period
- **Dynamic Fees**: 0.3% base + utilization premiums
- **Credit Scoring**: Build reputation over time

### 2. **Liquidity Pools**
| Feature | Description | Benefits |
|---------|-------------|----------|
| Multi-Pool | Create multiple isolated pools | Risk segregation |
| Dynamic APY | Utilization-based rewards | Optimal returns |
| Share System | Proportional ownership | Fair distribution |
| Auto-Compound | Reinvest fees automatically | Maximize yields |

### 3. **Arbitrage Engine**
- Automated opportunity detection
- Cross-pool arbitrage execution
- 80/20 profit sharing (executor/protocol)
- Real-time utilization monitoring

### 4. **Risk Management**
- **Credit Scores**: 1,000-10,000 scale
- **Utilization Caps**: 90% maximum
- **Liquidation System**: Expired loan recovery
- **Emergency Controls**: Pause mechanism

### 5. **Fee Structure**
| Utilization | Base Fee | Premium | Total |
|-------------|----------|---------|-------|
| 0-70% | 0.3% | 0% | 0.3% |
| 70-90% | 0.3% | 0.5% | 0.8% |
| 90%+ | Borrowing Disabled | - | - |

## 📋 Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) >= 1.0.0
- [Stacks CLI](https://docs.stacks.co/docs/cli)
- Node.js >= 14.0.0
- Minimum 1 STX for pool creation

## 🛠️ Installation

1. **Clone Repository**
```bash
git clone https://github.com/yourusername/flash-forge.git
cd flash-forge
```

2. **Install Dependencies**
```bash
npm install
clarinet install
```

3. **Verify Contract**
```bash
clarinet check
clarinet test
```

## 💻 Quick Start

### Deploy Contract
```bash
# Local deployment
clarinet console
> (deploy-contract 'flash-forge)

# Testnet deployment
clarinet deploy --testnet

# Mainnet deployment
clarinet deploy --mainnet
```

### Basic Usage Examples

#### 1. Create Liquidity Pool
```clarity
;; Create pool with 1000 STX initial liquidity
(contract-call? .flash-forge create-pool 
    'SP2J6Y09JMFWWZCT4VJX0BA5W7A9HZP5EX96Y6VZY  ;; token (STX wrapper)
    u1000000000  ;; 1000 STX in microSTX
)
```

#### 2. Add Liquidity
```clarity
;; Add 500 STX to pool #1
(contract-call? .flash-forge add-liquidity 
    u1           ;; pool-id
    u500000000   ;; 500 STX
)
```

#### 3. Take Flash Loan
```clarity
;; Borrow 100 STX from pool #1
(contract-call? .flash-forge flash-loan 
    u1           ;; pool-id
    u100000000   ;; 100 STX
    none         ;; optional callback contract
)
```

#### 4. Repay Flash Loan
```clarity
;; Repay loan #1 with fees
(contract-call? .flash-forge repay-loan u1)
```

#### 5. Execute Arbitrage
```clarity
;; Arbitrage between pool 1 and pool 2
(contract-call? .flash-forge execute-arbitrage 
    u1           ;; from-pool
    u2           ;; to-pool
    u50000000    ;; amount
)
```

## 📚 API Reference

### Core Functions

| Function | Description | Parameters | Returns |
|----------|-------------|------------|---------|
| `create-pool` | Create new liquidity pool | `token, initial-liquidity` | `pool-id` |
| `add-liquidity` | Add funds to pool | `pool-id, amount` | `success` |
| `flash-loan` | Borrow without collateral | `pool-id, amount, callback` | `loan-id` |
| `repay-loan` | Repay borrowed amount + fee | `loan-id` | `success` |
| `withdraw-liquidity` | Remove funds from pool | `pool-id, amount` | `total-withdrawn` |

### Arbitrage Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `execute-arbitrage` | Run arbitrage strategy | `from-pool, to-pool, amount` |
| `check-arbitrage` | Check if arbitrage possible | `amount, from-pool, to-pool` |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-pool-info` | Get pool details | Pool data |
| `get-loan-info` | Get loan details | Loan data |
| `get-available-liquidity` | Check pool liquidity | Amount available |
| `calculate-loan-fee` | Calculate fee for loan | Fee amount |
| `get-borrower-history` | Get user's loan history | History data |
| `get-protocol-stats` | Get global statistics | Protocol metrics |

### Admin Functions

| Function | Description | Access |
|----------|-------------|--------|
| `pause-protocol` | Pause all operations | Owner only |
| `unpause-protocol` | Resume operations | Owner only |
| `toggle-arbitrage` | Enable/disable arbitrage | Owner only |
| `withdraw-protocol-fees` | Withdraw earned fees | Owner only |

## 💰 Economics

### Fee Model
```
Total Fee = Base Fee + Utilization Premium

Base Fee: 0.3% of loan amount
Premium: 0.5% when utilization > 70%
```

### Liquidity Provider Returns
- Share of pool fees proportional to contribution
- No impermanent loss risk
- Compound rewards automatically
- Withdraw anytime (if liquidity available)

### Credit Score System
| Score Range | Status | Benefits |
|-------------|--------|----------|
| 9,000-10,000 | Excellent | Lowest fees, priority access |
| 7,000-8,999 | Good | Standard fees |
| 5,000-6,999 | Fair | Standard access |
| 3,000-4,999 | Poor | Limited access |
| 1,000-2,999 | Bad | Restricted access |
| < 1,000 | Blocked | No access |

### Arbitrage Profit Distribution
- **Executor**: 80% of profit
- **Protocol**: 20% of profit
- **Minimum Profit**: 1% of loan amount

## 🔒 Security Features

### Protection Mechanisms
1. **Time Limits**: 10-block maximum loan duration
2. **Credit System**: Track borrower reliability
3. **Utilization Caps**: Prevent pool drainage
4. **Liquidation**: Recover expired loans
5. **Emergency Pause**: Admin crisis control

### Risk Parameters
| Parameter | Value | Purpose |
|-----------|-------|---------|
| Max Loan Duration | 10 blocks | Limit exposure |
| Max Utilization | 90% | Ensure liquidity |
| Min Credit Score | 1,000 | Block bad actors |
| Liquidation Delay | 10 blocks | Grace period |
| Emergency Delay | 144 blocks | Withdrawal protection |

## 🧪 Testing

### Run Test Suite
```bash
# Run all tests
clarinet test

# Run specific test category
clarinet test --filter flash-loan
clarinet test --filter arbitrage
clarinet test --filter liquidation

# Generate coverage report
clarinet test --coverage
```

### Test Scenarios
- ✅ Flash loan lifecycle
- ✅ Multi-pool management
- ✅ Fee calculations
- ✅ Credit score updates
- ✅ Arbitrage execution
- ✅ Liquidation process
- ✅ Emergency procedures
- ✅ Edge cases

## 📊 Use Cases

### 1. **Arbitrage Trading**
```clarity
;; Detect price differences between DEXs
;; Borrow from Flash Forge
;; Execute trades
;; Repay loan + fee
;; Keep profit
```

### 2. **Collateral Swapping**
```clarity
;; Borrow assets
;; Repay existing loan
;; Deposit new collateral
;; Take new loan
;; Repay flash loan
```

### 3. **Liquidations**
```clarity
;; Borrow liquidation amount
;; Liquidate underwater position
;; Sell collateral
;; Repay flash loan
;; Keep liquidation bonus
```

### 4. **Self-Liquidation**
```clarity
;; Borrow to repay own debt
;; Avoid liquidation penalty
;; Withdraw collateral
;; Sell portion
;; Repay flash loan
```

## 🛠️ Development

### Project Structure
```
flash-forge/
├── contracts/
│   └── flash-forge.clar       # Main contract
├── tests/
│   ├── unit/
│   │   ├── loan_test.ts       # Loan tests
│   │   ├── pool_test.ts       # Pool tests
│   │   └── arbitrage_test.ts  # Arbitrage tests
│   └── integration/
│       └── e2e_test.ts         # End-to-end tests
├── scripts/
│   ├── deploy.ts              # Deployment script
│   ├── setup-pools.ts         # Pool initialization
│   ├── arbitrage-bot.ts       # Arbitrage bot
│   └── monitor.ts             # Monitoring tools
├── docs/
│   ├── architecture.md        # Technical design
│   ├── integration.md         # Integration guide
│   └── strategies.md          # Trading strategies
├── Clarinet.toml              # Project config
└── README.md                  # Documentation
```

### Local Development
```bash
# Start console
clarinet console

# Deploy contract
(deploy-contract .flash-forge)

# Create test pool
(contract-call? .flash-forge create-pool 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u10000000)

# Take test loan
(contract-call? .flash-forge flash-loan u1 u1000000 none)
```

## 🔗 Integration Guide

### For DeFi Protocols
```javascript
// JavaScript SDK example
import { FlashForge } from '@flash-forge/sdk';

async function executeFlashLoan() {
    const forge = new FlashForge(network);
    
    // Take loan
    const loanId = await forge.flashLoan(
        poolId: 1,
        amount: 100_000_000, // 100 STX
        callback: arbitrageContract
    );
    
    // Your arbitrage logic here
    await performArbitrage();
    
    // Repay loan
    await forge.repayLoan(loanId);
}
```

### For Arbitrage Bots
```javascript
// Monitor pools for opportunities
async function monitorArbitrage() {
    const pools = await forge.getAllPools();
    
    for (let i = 0; i < pools.length; i++) {
        for (let j = i + 1; j < pools.length; j++) {
            const opportunity = await forge.checkArbitrage(
                pools[i].id,
                pools[j].id,
                testAmount
            );
            
            if (opportunity.profitable) {
                await forge.executeArbitrage(
                    pools[i].id,
                    pools[j].id,
                    opportunity.optimalAmount
                );
            }
        }
    }
}
```

## 🗺️ Roadmap

### Phase 1 - Launch ✅
- [x] Core flash loan functionality
- [x] Multi-pool support
- [x] Credit scoring
- [x] Basic arbitrage

### Phase 2 - Enhancement (Q1 2025)
- [ ] Cross-chain flash loans
- [ ] Advanced arbitrage strategies
- [ ] Liquidation partnerships
- [ ] SDK development

### Phase 3 - Expansion (Q2 2025)
- [ ] Governance token
- [ ] Revenue sharing
- [ ] Institutional features
- [ ] Mobile app

### Phase 4 - Innovation (Q3 2025)
- [ ] AI-powered arbitrage
- [ ] MEV protection
- [ ] Layer 2 scaling
- [ ] DeFi aggregation

## 🤝 Contributing

We welcome contributions! See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

### How to Contribute
1. Fork the repository
2. Create feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit changes (`git commit -m 'Add AmazingFeature'`)
4. Push to branch (`git push origin feature/AmazingFeature`)
5. Open Pull Request

## ⚠️ Risk Disclaimer

**IMPORTANT**: Flash loans are advanced DeFi tools. Users should:

- Understand smart contract risks
- Test strategies thoroughly
- Never borrow more than you can repay
- Monitor gas costs and timing
- Be aware of liquidation risks
- Verify all transactions

Flash loans can result in total loss if not repaid within the time window. This protocol is provided "as is" without warranties.

## 📞 Support

### Resources
- **Documentation**: [docs.flashforge.io](https://docs.flashforge.io)
- **Discord**: [Join community](https://discord.gg/flash-forge)
- **Twitter**: [@FlashForgeSTX](https://twitter.com/flashforgestx)
- **GitHub**: [Report issues](https://github.com/flash-forge/issues)
- **Email**: support@flashforge.io

### FAQs

**Q: What happens if I don't repay in time?**
A: The loan expires and your credit score drops significantly. You may lose access to future loans.

**Q: How is the fee calculated?**
A: Base 0.3% + 0.5% premium if pool utilization > 70%.

**Q: Can I take multiple flash loans?**
A: Yes, but each must be repaid before taking another.

**Q: What's the maximum loan amount?**
A: 90% of available pool liquidity.

**Q: How do credit scores work?**
A: Start at 5,000. +10 for successful repayment, -50 for failure.

---

**Built with ⚡ for the Stacks Ecosystem**

*Flash Forge - Instant Liquidity, Infinite Possibilities*
