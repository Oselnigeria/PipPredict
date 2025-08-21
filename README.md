 PipPredict  Decentralized Forex Prediction Market

PipPredict is a blockchain based prediction market for forex price movements built on the Stacks blockchain using Clarity smart contracts. Users can stake STX tokens on currency pair price directions and timeframes, earning rewards for accurate predictions.

 Features

 Core Prediction Market
 Market Creation: Create prediction markets for major forex pairs
 Direction Betting: Stake on price going up or down
 Flexible Timeframes: 5 minutes to 1 week prediction windows
 Proportional Rewards: Winnings based on stake size and accuracy

 Supported Currency Pairs
 EUR/USD (Euro/US Dollar)
 GBP/USD (British Pound/US Dollar)
 USD/JPY (US Dollar/Japanese Yen)
 USD/CHF (US Dollar/Swiss Franc)
 AUD/USD (Australian Dollar/US Dollar)
 USD/CAD (US Dollar/Canadian Dollar)
 NZD/USD (New Zealand Dollar/US Dollar)

 Financial Features
 STX Staking: Native Stacks token integration
 Automatic Payouts: Smart contract handles reward distribution
 Platform Fees: Configurable fees (up to 10%) for platform sustainability
 Minimum Stakes: Configurable minimum stake amounts (default 0.1 STX)

 User Statistics
 Total predictions made
 Prediction accuracy rate
 Total amount staked
 Total winnings earned

 Smart Contract Functions

 ReadOnly Functions
 getmarket(marketid)  Retrieve market information
 getprediction(marketid, user)  Get user's prediction for a market
 getuserstats(user)  Get comprehensive user statistics
 ismarketactive(marketid)  Check if market accepts predictions
 calculatepotentialwinnings(marketid, stake, direction)  Calculate potential payout

 Public Functions
 createmarket(currencypair, startprice, timeframeminutes)  Create new prediction market
 placeprediction(marketid, direction, stakeamount)  Place prediction with stake
 resolvemarket(marketid, endprice)  Resolve market with final price
 claimwinnings(marketid)  Claim rewards for correct predictions

 Admin Functions
 setplatformfeerate(newrate)  Update platform fee percentage
 setminstakeamount(newamount)  Update minimum stake requirement
 withdrawplatformfees()  Withdraw accumulated platform fees

 Getting Started

 Prerequisites
 [Clarinet](https://github.com/hirosystems/clarinet) installed
 Stacks wallet with STX tokens
 Basic understanding of forex markets

 Installation
1. Clone the repository
2. Run clarinet check to verify contract syntax
3. Deploy using clarinet deploy

 Usage Example
clarity
 Create a EUR/USD market for 1 hour
(contractcall? .pippredict createmarket "EURUSD" u110500 u60)

 Place prediction: EUR/USD will go UP, stake 1 STX
(contractcall? .pippredict placeprediction u1 u1 u1000000)

 Resolve market after timeframe ends
(contractcall? .pippredict resolvemarket u1 u110750)

 Claim winnings if prediction was correct
(contractcall? .pippredict claimwinnings u1)

 Market Mechanics

 Market Lifecycle

1. Creation: Market creator sets currency pair, start price, and timeframe
2. Active: Users place predictions with STX stakes
3. Closed: Timeframe expires, no more predictions accepted
4. Resolved: Creator submits end price, determines winners
5. Payout: Winners claim proportional rewards


 Reward Calculation

 Winners share the losing side's stakes proportionally
 Rewards = Original stake + (Your stake / Winning pool) × Losing pool
 Platform fees deducted from total pool before distribution


 Example Scenario

 Market: EUR/USD goes UP or DOWN in 1 hour
 Total UP stakes: 10 STX, Total DOWN stakes: 5 STX
 Platform fee: 2% (0.3 STX)
 Net pool: 14.7 STX
 If UP wins: Each UP staker gets their stake + proportional share of DOWN stakes


 Security Features

 Input validation for all parameters
 Market creator authorization for resolution
 Antidoubleclaiming mechanisms
 Secure STX transfer protocols
 Comprehensive error handling


 Configuration

 Platform Fees: 010% (default 2%)
 Minimum Stake: Configurable (default 0.1 STX)
 Maximum Timeframe: 1 week
 Minimum Timeframe: 5 minutes


 Risk Disclaimer

Forex prediction markets involve financial risk. Users should only stake amounts they can afford to lose. Past performance does not guarantee future results.

 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run `clarinet check` to ensure no errors
5. Submit a pull request


 License

MIT License  see LICENSE file for details

 Support

For questions and support, please open an issue in the GitHub repository.