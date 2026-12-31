---
sidebar_position: 1
---

# Frequently asked questions

## General

### What is BitChill?

BitChill is a dollar-cost averaging protocol on Rootstock. You deposit a stablecoin on a schedule. A swapper can buy rBTC for you on a UTC-day cadence. rBTC is the native asset of Rootstock.

These pages describe BitChill V2. Its contracts are on Rootstock mainnet. See the [contract addresses](/docs/contracts/addresses).

### Which stablecoins and routes does the initial launch support?

The initial launch supports DOC, USDRIF, and USDT0, each on the idle route (index 0) and the LayerBank route (index 1). That is six stablecoin and route pairs. The idle route earns no lending yield. Sovryn and Tropykus are not routes in this protocol.

### Does the protocol support other stablecoins?

Yes. The protocol implements three stablecoins:

| Stablecoin | Decimals | Purchase venue | Initial launch |
| --- | --- | --- | --- |
| DOC | 18 | Money on Chain | Idle and LayerBank |
| USDRIF | 18 | Uniswap V3 | Idle and LayerBank |
| USDT0 | 6 | Uniswap V3 | Idle and LayerBank |

The route table is on the [supported tokens page](/docs/getting-started/supported-assets#route-pairs).

### Why do 100 tokens of each stablecoin buy different amounts of rBTC?

The three stablecoins buy rBTC in different places. DOC is redeemed at Money on Chain at its oracle price, less Money on Chain's commission. USDT0 is swapped in one Uniswap V3 pool. USDRIF is swapped in two, through USDT0. A swap pays pool fees, takes the pool's market price, and moves that price. The [pricing section](/docs/user-guide/purchase-limits#why-each-stablecoin-buys-a-different-amount-of-rbtc) has the detail.

### Can a USDRIF or USDT0 schedule wait in a queue?

Yes. BitChill accepts a new USDRIF or USDT0 schedule only when the pools can take its purchases within the published cost limit. Otherwise it waits in a queue, and there is no set waiting time. You can withdraw the funds while it waits. See [DEX purchase rules](/docs/user-guide/purchase-limits#accepted-schedules-and-the-queue). DOC schedules do not use this queue.

### Is this version audited?

Two manual reviews cover V2. Kann Audits reviewed it in November 2026, and Zealynx Security reviewed it in December 2026. Neither found Critical, High or Medium issues. A review is not a guarantee. The 2025 Ivan Fitro reports cover the V1 protocol, not this version. See [Audit status](/docs/security/audits) for the findings and the limits.

### Where are the contracts?

On Rootstock mainnet. The [address page](/docs/contracts/addresses) lists the eight contracts, the roles and the tokens.

## BitChill V1

### I used BitChill V1. What about my funds?

V1 and V2 are separate. Funds in V1 stay in V1. They do not move to V2 by themselves. Use [v1.bitchill.app](https://v1.bitchill.app) to manage and withdraw your V1 funds. Withdrawals from the Sovryn route depend on Sovryn and are not available while Sovryn is paused.

## Schedules

### How often can a purchase run?

The cadence is a whole number of UTC days, measured from the cadence anchor. The anchor is a UTC midnight, or zero before the first purchase. It is not the purchase time. The first purchase can run from the creation day on, when the swapper submits it. The first successful purchase sets the anchor to midnight UTC of the day it runs. A change of the period [keeps the anchor](/docs/getting-started/how-dca-works#cadence). A later purchase becomes eligible at 00:00 UTC on the due day. There is no guaranteed minute. Missed slots are skipped. There is no catch-up.

The deployment configuration uses a minimum of 7 days. The owner can change the minimum. The contract does not allow a minimum below one UTC day. BitChill buys a USDRIF or USDT0 schedule only when its period is 7, 14, or 28 days.

### What else does a purchase need?

A purchase needs an allowlisted swapper, enough principal for the gross amount, no schedule pause, liquidity, a non-zero rBTC output, and a successful transaction. For DOC, the minimum sent by the swapper is the price check, when it is supplied. BitChill's swapper policy is to send a positive one. A deposit pause does not by itself stop a purchase.

### What is the minimum purchase?

The DcaManager owner sets a minimum for each stablecoin and can change it after launch. The app reads the current value on chain before it accepts a schedule. The deployment configuration starts each stablecoin at 25 tokens: 25 DOC, 25 USDRIF, or 25 USDT0. A minimum is in that token's decimals: USDT0 has 6 decimals, and DOC and USDRIF have 18. A change applies to new schedules and to purchase-amount edits, not to the stored amount of an existing schedule.

At creation, the purchase amount also cannot exceed the deposit. A later edit can set an amount above the schedule balance. The schedule then does not buy until its balance covers one purchase, for example after a deposit or a lower purchase amount.

### Can I hold more than one schedule?

Yes, up to the cap for that stablecoin. The deployment configuration uses a cap of 10. Each schedule has its own id, balance, amount, cadence, and route. rBTC for the same token and route is stored in one handler.

## Pauses

There are two different pauses.

| Pause | Who can set it | What it stops |
| --- | --- | --- |
| Schedule pause | Only the owner of the schedule (you) | Purchases for that one schedule |
| Deposit pause | Only the owner of `OperationsAdmin`, the [BitChill Safe](/docs/contracts/addresses#roles) | New schedules and deposits (`depositToken`) for one stablecoin and route |

### What does a schedule pause do?

It changes only the purchases. The schedule does not buy while it is paused. Your funds stay on their route:

- On the idle route (the app calls it "No lending"), the handler holds the stablecoin.
- On the LayerBank route, the stablecoin stays lent. Interest continues to accrue, and LayerBank's risk continues to apply.

You resume the schedule when you want purchases again. Missed purchases are not made up.

### What does a deposit pause do?

It blocks new schedules and new deposits for one stablecoin and one route. It does not pause existing schedules: their purchases can continue. Their funds stay on their route, and interest on the LayerBank route continues to accrue.

### What can I still do during a pause or a window?

| Action | Schedule pause | Deposit pause | Protected window |
| --- | --- | --- | --- |
| Create a schedule | Open | Blocked | Open |
| Deposit | Open | Blocked | Open |
| Top up from interest | Open | Open | Open |
| Purchases | Blocked for that schedule | Open | Open |
| Edit a schedule | Open | Open | Blocked |
| Withdraw principal (both calls) or delete | Open | Open | Blocked |
| Withdraw interest in bulk, or lending shares | Open | Open | Blocked |
| Claim rBTC | Open | Open | Open |

"Open" means that this pause or window does not block the action. The other conditions of the call still apply. A top-up needs a LayerBank route and [enough interest](/docs/user-guide/earning-yield#what-you-can-do-with-interest).

The [protected purchase window](/docs/user-guide/manage-schedules#protected-purchase-window) is separate from both pauses. While it is open, the contract refuses a delete, a withdrawal of stablecoin or interest, a lending-share withdrawal, and an edit of the amount, the cadence, or the schedule pause. One window lasts five blocks, but a swapper can open another as soon as it ends. An rBTC claim stays open. Website data never blocks your exit.

### Can a withdrawal from the LayerBank route fail?

Yes. This is not a BitChill pause. A stablecoin withdrawal from the LayerBank route needs LayerBank to have enough free stablecoin and to permit the withdrawal. The app checks LayerBank's free stablecoin. When there is not enough for your withdrawal, the app tells you and disables the withdrawal button. You can try a smaller amount, or try again later. An rBTC claim does not depend on LayerBank.

## Funds and delete

### What does a delete do?

It closes the schedule and requests the remaining principal. The payout can be lower than the booked amount. It does not claim interest or accumulated rBTC. See [Withdraw and delete](/docs/user-guide/manage-schedules#withdraw-and-delete).

### What if a lending route cannot pay stablecoin?

A lending route depends on LayerBank. If a withdrawal of stablecoin from that route becomes impossible, for example after an unexpected upgrade of the lending protocol, the contract has a fallback call, `withdrawLendingShares`. BitChill enables it in its front end only in that case. It sets your schedule balances on that token and route to zero and sends you LayerBank receipt tokens for principal and interest together. You redeem them at LayerBank on its conditions. They do not guarantee immediate stablecoin. Calling it in any other case is not recommended. See [Withdraw lending shares](/docs/contracts/core-contracts#withdraw-lending-shares).

## Fees and yield

### How is the fee charged?

Your schedule is debited the gross stablecoin amount. The handler sends the retrieved stablecoin to the venue. On a lending route, this can be less than the debit. The fee is taken in rBTC from the swap output. You receive the buyer-net rBTC. The fee is not taken from the stablecoin before the purchase.

The owner configures the fee. These pages do not state a live percentage. The screen shows the gross purchase amount and the buyer-net rBTC. The screen does not show an exact fee row.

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
