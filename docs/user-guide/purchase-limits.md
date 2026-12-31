---
sidebar_position: 7
---

# DEX purchase rules

These rules apply to a USDRIF or USDT0 purchase. Both stablecoins buy rBTC through Uniswap V3. They share the same Bitcoin pool, so a large weekly batch moves the price for every schedule in that batch. These rules do not apply to DOC, but the [pricing section](#why-each-stablecoin-buys-a-different-amount-of-rbtc) covers all three stablecoins. A DOC purchase redeems at Money on Chain. It depends on Money on Chain's free-DOC redemption capacity and its gas-price cap. A redemption that spends less than the input reverts the batch.

The queue, the cost limits, and the list of 7, 14, or 28-day periods on this page are policy of the BitChill app and swapper. The `DcaManager` contract does not enforce them.

## What the cost includes

The cost of a purchase is the gap between the rBTC the exchange delivers and the rBTC that the input buys at the pool price before the transaction. That pool price has no pool fee in it.

The cost includes the pool fees on the full path. It includes the price move from the batch. It also includes the price move from earlier purchases in the same transaction.

USDRIF pays a 0.05% pool fee into USDT0, and then the 0.30% fee of the Bitcoin pool. USDT0 pays only the 0.30% fee. USDRIF therefore has less room for a price move inside the same limit.

This cost is the exchange cost. It is not the BitChill purchase fee. The [fee page](/docs/user-guide/fees) describes that fee.

## The two limits

The same two limits apply to USDRIF and to USDT0.

| Limit | Level | What it checks |
| --- | --- | --- |
| Acceptance | 0.50% | Every projected purchase in the next four weekly runs stays at or below this cost |
| Execution | 0.75% | The cost of the actual fill stays at or below this level |

These are the levels at launch.

The execution limit applies to the rBTC the fill delivers. It is not only a check on a quote. The purchase sets a minimum amount of rBTC from the pool price at the quote. The exchange enforces that minimum. If the fill would cost more than the execution level (0.75%), the transaction does not complete.

Two market prices sit outside both limits. [Prices the limit does not include](#prices-the-limit-does-not-include) explains them.

## A cost limit does not split a batch

If a weekly batch does not fit a DEX cost limit, BitChill leaves schedules out. It does not split the batch for that purpose. Gas limits can still need separate transactions.

## Accepted schedules and the queue

A schedule can be accepted only when all three points are true:

- it is not paused
- its balance covers one purchase
- its period is 7, 14, or 28 days

BitChill then checks the acceptance level (0.50%) on every USDRIF and USDT0 purchase in the next four weekly runs. One purchase can make a later purchase in the shared Bitcoin pool more expensive, so the check covers the whole batch.

If the schedule fits, it is accepted. The app shows this as Admitted. If it does not fit, it waits. The app shows this as Waiting. A new schedule joins at the back of the queue. There is no set waiting time.

BitChill checks waiting schedules in arrival order. It accepts each one that fits. A large schedule at the front does not block a smaller schedule behind it.

Before the first purchase, BitChill places a 14-day or 28-day schedule on the earliest weekly run whose reserved weeks stay inside the acceptance level. A 7-day schedule is due on every weekly run. The app shows the date of the first purchase as "Planned first purchase". That first purchase is sent only on the UTC day of its run. If it is not bought that day, BitChill places the schedule again. If no run fits, the schedule waits and keeps its queue place.

Your place in line is set by the event that opened the current request. That event is one of these:

- the create
- an increase that is accepted
- the change that brings an Inactive schedule back: a resume, a deposit, a top-up, or a decrease that funds a purchase
- the change that brings a "Period not allowed" schedule back to 7, 14, or 28 days, when the schedule is not paused and can fund a purchase

These rules also apply:

- An increase that still fits keeps the schedule accepted. From that increase, the schedule counts as a new request. Newer requests are left out first when the batch is too expensive.
- An increase of a waiting schedule takes a new queue place from that increase.
- The app warns you before you sign either increase.
- A decrease keeps your place. Spare capacity is released at once, and BitChill checks the queue again.
- A period change that only removes reserved weeks does the same.
- A period change that adds a week the schedule did not already have is checked like an increase. If it does not fit, the whole schedule waits.
- If an accepted schedule increases above the limit, the whole schedule waits. BitChill does not keep buying the old amount.
- An increase is checked even while the schedule is paused.

If a create or an edit would wait, the app tells you before you sign. It shows your queue place. It tells you that there is no set waiting time, and that you can withdraw the funds. It sends the transaction only after you confirm. It does not block the action.

While the pool measurement is out of date, every new request waits. That includes a new schedule, an increase, a period change that adds a week, and a return from Inactive. An Admitted schedule that does not change keeps its purchases. Those purchases still use the execution check.

## What the app shows

The app uses these labels for the status of a DEX schedule:

- **Admitted**: the schedule fits the acceptance level, and BitChill buys it on its reserved runs.
- **Waiting**: the schedule does not fit yet. It keeps its queue place until it fits.
- **Inactive**: the schedule was paused or could not fund a purchase at its reserved week, so BitChill released its capacity.
- **Period not allowed**: the period is not 7, 14, or 28 days. BitChill does not buy the schedule.
- **Confirming admission**: BitChill is still checking the result of your last action.

The app also shows "Queue position" for a waiting schedule, and "Planned first purchase" for the date of the first purchase.

## When pool liquidity falls

When the quoted cost of a group is above the execution level (0.75%), BitChill leaves out the newest requests that can lower that cost. Those requests are in the failing group. They are also in the groups that run before it and share its pool.

USDRIF purchases run before USDT0 purchases. Within each stablecoin, LayerBank purchases run before no-lending purchases (see [the order in a weekly batch](#the-order-in-a-weekly-batch)). Thus a USDRIF cost that is too high never leaves out a USDT0 purchase. A USDT0 cost that is too high can leave out a newer USDRIF purchase as well as a newer USDT0 purchase.

BitChill stops when the remaining purchases fit. It does not split the batch to meet this limit.

If liquidity falls after the quote, and the fill would miss the minimum amount of rBTC, the transaction does not complete. The stablecoins for that purchase stay in the schedule. You take that risk on a purchase that was sent.

## A purchase that is left out

A 14-day or 28-day purchase that is left out is made up in the next week that has room, before the next reserved week. BitChill buys it only when that week stays at or below the acceptance level (0.50%) for every purchase in the batch. The make-up purchase replaces the missed purchase. It does not buy two periods at once, and it does not move the later reserved weeks. If no week has room before the next reserved week, that purchase is lost. The next reserved week is a normal purchase.

A 7-day purchase that is left out is lost. Every week is already reserved, and the contract allows one purchase in each period. There is no later week in which to make that purchase up.

If the first purchase is left out, BitChill places the schedule again. The new first-purchase date must fit the acceptance level. If no run fits, the schedule waits and keeps its queue place.

## Periods BitChill will buy

BitChill buys a DEX schedule only when the period is 7, 14, or 28 days. After the first purchase, the reserved weeks are:

| Period | Reserved weeks |
| --- | --- |
| 7 days | Every weekly run |
| 14 days | One run every two weeks |
| 28 days | One run every four weeks |

A schedule with any other period is never in a batch. It uses no capacity. This includes a period that you set by a direct call to the contract. You can change that schedule to 7, 14, or 28 days. If the schedule is not paused and can fund a purchase, BitChill then checks the limit again. The change counts as a new request, and your queue place is set by that change. If the schedule is paused or cannot fund a purchase, it becomes Inactive instead, and a later resume, deposit, top-up, or decrease that funds a purchase sets your place. The app does not warn about a new place. It warns about the period change only when the result is Waiting or Inactive.

## A change by a direct call

The contract does not enforce these rules, so a direct call or a block explorer can make any change that the contract allows. BitChill applies its policy to the result: a change that takes the schedule over the limit makes the whole schedule wait.

## A pause or a withdrawal

A pause does not free the reserved capacity at once. A withdrawal that leaves the balance below one purchase does not free it at once either. The schedule keeps that capacity until its next reserved week. You can resume the schedule, or deposit again, before that week and keep the place.

At that week, if the schedule is still paused or still cannot fund the purchase, the schedule becomes Inactive. The capacity is released then, and BitChill checks the queue.

After the schedule becomes Inactive, a resume or a deposit counts as a new request. Your queue place is set by that resume or deposit, not by the earlier request. The app does not warn about this new place. It warns only when the action would wait.

A waiting schedule that is paused, or that cannot fund the next purchase, keeps its queue place. BitChill skips it until it is ready.

## Why each stablecoin buys a different amount of rBTC

100 DOC, 100 USDT0, and 100 USDRIF do not buy the same amount of rBTC. They buy it in different places.

| Stablecoin | Where it buys | What sets the amount |
| --- | --- | --- |
| DOC | Money on Chain redemption | The oracle price, less Money on Chain's commission |
| USDT0 | Uniswap V3: the USDT0/WRBTC pool (0.30% fee) | The pool price, the pool fee, and the price impact |
| USDRIF | Uniswap V3: the USDRIF/USDT0 pool (0.05% fee), then the USDT0/WRBTC pool (0.30% fee) | Both pool prices, both pool fees, and the price impact in both pools |

The BitChill [purchase fee](/docs/user-guide/fees) follows the same formula for all three.

### DOC

Money on Chain redeems DOC for rBTC at the BTC price of its oracle. It takes its own commission from the rBTC. That commission was 0.15% on 31 December 2026 (read on chain at Rootstock block 9543790), and Money on Chain can change it. No pool is involved, so there is no price impact: the size of the batch does not change the price.

### Prices the limit does not include

The acceptance level (0.50%) and the execution level (0.75%) do not include two market prices.

The Bitcoin pool can price rBTC above the Money on Chain reference. A very small swap can then return less rBTC than that reference, even before the pool fee.

USDRIF can trade below one USDT0. That discount is a market price of its own.

BitChill cannot change these two prices. A larger batch does not create them. They can change at any time. You can receive less rBTC than a reference-only estimate because of them. That result is not a breach of the acceptance level or the execution level.

### Price impact and the two limits

A swap moves the pool price against itself. How far depends on the liquidity in the pool and on the size of the whole batch. The acceptance level and the execution level cover the pool fees plus this price impact. They do not cover the premium or the discount above.

### Guards against a broken pool

Two more checks compare a swap with the Money on Chain oracle price. They guard against a broken or manipulated pool. They are not a price standard.

- Before the send, the BitChill swapper leaves out a group of purchases whose quote is more than 2% (200 basis points) below the amount that the oracle price implies. That is today's server setting. The check counts the pool premium and the USDRIF discount, so a much wider discount can leave USDRIF purchases out.
- On chain, the swap does not complete if it would return less than the handler's [oracle floor](/docs/contracts/core-contracts#dex-handler-settings). The floor is 97% of the oracle-implied amount today.

### The order in a weekly batch

The purchases of one batch transaction trade in this order:

1. USDRIF on LayerBank
2. USDRIF with no lending
3. USDT0 on LayerBank
4. USDT0 with no lending

All four trade in the USDT0/WRBTC pool. An earlier group gets the price before the later groups move it. USDRIF goes first because it pays one more pool fee, so it has less room under the limits. Within each stablecoin, LayerBank goes before no lending. LayerBank purchases can get the better price when the no-lending purchases of the same stablecoin are in the same batch. The gain depends on the amounts and can be zero. If gas limits split a run into several transactions, this order applies inside each transaction. It does not order the transactions.

### A snapshot: 31 December 2026

These figures are for Rootstock block 9543774, on 31 December 2026. They change with the market. They are not a quote and not a promise. They are before the BitChill purchase fee.

| Input | rBTC (about) |
| --- | --- |
| 100 DOC | 0.001962 |
| 100 USDT0 | 0.001958 |
| 100 USDRIF | 0.001947 |

The DOC figure is 100 divided by the oracle price (50,888.70), less the 0.15% commission. The other two are pool quotes for a purchase of that size alone.

At that block:

- The USDT0/WRBTC pool priced BTC about 0.06% above the oracle.
- USDRIF traded about 0.48% below USDT0.
- A batch of 1,000 tokens had a price impact of about 0.20%.
- The largest single group within the 0.50% acceptance level was about 1,000 USDT0, or about 750 USDRIF. All four DEX groups share the USDT0/WRBTC pool, and a later group also pays for the price move of the groups before it. Each earlier group therefore leaves less room for the groups after it than they would have if they traded alone.

The acceptance check in the app uses recent pool measurements, not this block, so its room can be smaller.

## Exits stay open

The stablecoins of a waiting schedule stay in the schedule. The same applies to a schedule that is left out of a purchase. A wait or a missed purchase does not block a withdrawal or a delete.

The usual route and window conditions apply to these calls. See [Withdraw and delete](/docs/user-guide/manage-schedules#withdraw-and-delete).

## Read next

- [Supported tokens and routes](/docs/getting-started/supported-assets)
- [Manage a schedule](/docs/user-guide/manage-schedules)
- [Fees](/docs/user-guide/fees)
- [FAQ](/docs/resources/faq)
