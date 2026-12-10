---
sidebar_position: 1
---

# Frequently asked questions

## General

### What is BitChill?

BitChill is a dollar-cost averaging protocol on Rootstock. You deposit a stablecoin on a schedule. A swapper can buy rBTC for you on a UTC-day cadence. rBTC is the native asset of Rootstock.

The contracts in these pages are not deployed.

### Which stablecoins and routes does the initial launch support?

The initial launch supports DOC only, on the idle route (index 0) and the LayerBank route (index 1). That is two stablecoin and route pairs. The idle route earns no lending yield. Sovryn and Tropykus are not routes in this protocol.

### Does the protocol support other stablecoins?

Yes. The protocol implements three stablecoins:

| Stablecoin | Decimals | Purchase venue | Initial launch |
| --- | --- | --- | --- |
| DOC | 18 | Money on Chain | Idle and LayerBank |
| USDRIF | 18 | Uniswap V3 | Implemented. Not enabled. |
| USDT0 | 6 | Uniswap V3 | Implemented. Not enabled. |

The USDRIF and USDT0 DEX handlers are implemented and tested. The route table is on the [supported tokens page](/docs/getting-started/supported-assets#route-pairs).

### Why does the initial launch support DOC only?

A USDRIF or USDT0 purchase swaps on Rootstock Uniswap V3 pools. The swapper's execution-quality rules check each DEX quote against an oracle reference and against the pool price before the transaction. Those rules need pool depth. Rootstock DEX liquidity on these paths is not yet deep enough for them. A DOC purchase redeems at Money on Chain and does not trade against a pool.

### Can USDRIF and USDT0 be enabled later?

Yes. A reviewed configuration can enable them when Rootstock DEX liquidity is deep enough for the execution-quality rules. No contract code change is needed. The owner deploys and assigns the DEX handlers, and the operators configure the offchain services. See [Enabling USDRIF and USDT0](/docs/getting-started/supported-assets#enabling-usdrif-and-usdt0).

### Is this version audited?

Kann Audits reviewed this version by hand in November 2026 and found no Critical, High or Medium issues. The 2025 Ivan Fitro reports cover the V1 protocol, not this version. A further audit is planned. The protocol is not deployed before that audit. See [Audit status](/docs/security/audits).

### Where are the contracts?

The protocol contracts are not deployed. The [address page](/docs/contracts/addresses) does not list a manager, a registry, a handler, a swapper, or a fee collector.

## Schedules

### How often can a purchase run?

The cadence is a whole number of UTC days, measured from the cadence anchor. The anchor is a UTC midnight, or zero before the first purchase. It is not the purchase time. The first purchase is eligible on the creation UTC day once the swapper submits it. A later purchase becomes eligible at 00:00 UTC on the due day. There is no guaranteed minute. Missed slots are skipped. There is no catch-up.

The deployment configuration uses a minimum of 7 days. The owner can change the minimum. The contract does not allow a minimum below one UTC day.

### What else does a purchase need?

A purchase needs an allowlisted swapper, enough principal for the gross amount, no schedule pause, liquidity, a passing price check, and a successful transaction. A deposit pause does not by itself stop a purchase.

### What is the minimum purchase?

The DcaManager owner sets a minimum for each stablecoin and can change it after launch. The app reads the current value on chain before it accepts a schedule. The deployment configuration starts DOC at 25 DOC. A minimum is in that token's decimals: USDT0 has 6 decimals, and DOC and USDRIF have 18. A change applies to new schedules and to purchase-amount edits, not to the stored amount of an existing schedule. There is no live minimum yet, because the contracts are not deployed.

At creation, the purchase amount also cannot exceed the deposit. A later edit can set an amount above the schedule balance. The schedule then does not buy until its balance covers one purchase, for example after a deposit or a lower purchase amount.

### Can I hold more than one schedule?

Yes, up to the cap for that stablecoin. The deployment configuration uses a cap of 10. Each schedule has its own id, balance, amount, cadence, and route. rBTC for the same token and route is stored in one handler.

### What does a schedule pause do?

It blocks purchases for that schedule. It does not block a withdrawal, a delete, an rBTC claim, or an edit. A deposit pause blocks new deposits for one token and one route, and it also leaves those exits open.

The protected purchase window can block an edit, a delete, and some withdrawals for five blocks. This includes a lending-share withdrawal. An rBTC claim stays open. Website data never blocks your exit.

### What does delete return?

A delete returns principal. It does not claim interest. It does not claim accumulated rBTC.

### What if a lending route cannot pay stablecoin?

A lending route depends on LayerBank. If a withdrawal of stablecoin from that route becomes impossible, for example after an unexpected upgrade of the lending protocol, the contract has a fallback call, `withdrawLendingShares`. BitChill enables it in its front end only in that case. It sets your schedule balances on that token and route to zero and sends you LayerBank receipt tokens for principal and interest together. You redeem them at LayerBank on its conditions. They do not guarantee immediate stablecoin. Calling it in any other case is not recommended. See [Withdraw lending shares](/docs/contracts/core-contracts#withdraw-lending-shares).

## Fees and yield

### How is the fee charged?

You spend the gross stablecoin amount. The venue receives that stablecoin. The fee is taken in rBTC from the swap output. You receive the buyer-net rBTC. The fee is not taken from the stablecoin before the purchase.

The owner configures the fee. These pages do not state a live percentage. The screen shows the gross cost and the buyer-net rBTC. The screen does not show an exact fee row.

### What yield do I earn?

The idle route earns no lending yield. A LayerBank route can lend the waiting stablecoin. LayerBank yield is not guaranteed. The app shows an indicative LayerBank supply APY from the pool's current variable rate. It excludes incentive rewards and it is not a BitChill rate. The app reads your accrued interest on chain with `getAccruedInterest`. The offchain system does not store an accrued-interest quote. These pages do not publish an APY or an interest figure.

### Who pays gas for a purchase?

The swapper submits the purchase transaction and pays that gas. You pay gas for a transaction you send.

## rBTC

### How do I claim rBTC?

Call `withdrawAllAccumulatedRbtc` with a list of stablecoins and a matching list of route indexes. For one pair, send one entry in each list. For several pairs, send one entry for each pair. The balance is per account, token, and route. A claim does not delete the schedule. A delete does not claim the rBTC.

### Is rBTC the same as BTC with no cost?

rBTC is the Rootstock native asset. Backing and an exchange price are different facts. A conversion is not a promise of a cost-free 1:1 exchange.

## Read next

- [Security model](/docs/security/security-model)
- [Fees](/docs/user-guide/fees)
