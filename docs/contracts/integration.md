---
sidebar_position: 4
---

# Integration notes

BitChill V2 is deployed on Rootstock mainnet. Take the addresses from the [address page](/docs/contracts/addresses). Do not point an integration at a V1 manager, registry, handler, swapper, or fee collector.

Build the call against the signatures below.

## Read a schedule

The key is the stablecoin and the decimal schedule id.

```solidity
function getDcaSchedule(address token, uint64 scheduleId) external view returns (
    uint128 tokenBalance,
    uint48 cadenceAnchor,
    bool paused,
    uint32 purchasePeriod,
    uint32 routeIndex,
    address user,
    uint96 purchaseAmount
);
```

`getDcaSchedules(user, token)` returns two arrays. `scheduleIds[i]` matches `schedules[i]`. Store the id. A later delete can change the list order.

`cadenceAnchor` is a UTC midnight after the first purchase, or zero before it. It is not the purchase timestamp. The first purchase can run from the creation day on. The first successful purchase sets the anchor to midnight UTC of the day it runs. `setPurchasePeriod` keeps the anchor, so a schedule can become due at once. A later purchase becomes eligible at 00:00 UTC on the due day. Missed slots are skipped. There is no catch-up.

## Read buyer-net rBTC

```solidity
function getAccumulatedRbtcBalance(address user, address token, uint256 routeIndex) external view returns (uint256);
```

The unit is wei of rBTC. The balance is for that account, token, and route.

Read accrued interest on chain with `getAccruedInterest(user, token, routeIndex)` on a lending route. Do not store or display an accrued-interest quote from an offchain cache. Do not present a lending rate as guaranteed. The BitChill app labels the LayerBank supply APY as indicative.

Read the token minimum on chain with `getTokenMinPurchaseAmount(token)` before a create or an amount edit. The owner can change it after launch.

## Create

```solidity
function createDcaSchedule(
    address token,
    uint256 depositAmount,
    uint256 purchaseAmount,
    uint256 purchasePeriod,
    uint256 routeIndex
) external;
```

`purchasePeriod` is a whole number of UTC days, in seconds. `purchaseAmount` is the gross stablecoin amount. At creation it cannot exceed the deposit. A later `setPurchaseAmount` can set an amount above the schedule balance. A schedule whose balance is below its purchase amount does not buy until a deposit, an interest top-up, or a lower purchase amount lets the balance cover one purchase. Approve the handler for that token and route, for the full deposit. The handler pulls the deposit. The handler addresses are on the [address page](/docs/contracts/addresses).

Route indexes are 0 for idle and 1 for LayerBank. The registry has six pairs: DOC, USDRIF, and USDT0, each on both indexes. A create on a pair with no handler reverts. Index 2 is unused on this protocol. It is not registered, and the protocol never reuses it for another venue. A DOC create with index 2 reverts with `DcaManager__TokenNotAccepted`. `withdrawAllAccumulatedRbtc` and `withdrawAllAccumulatedInterest` skip a pair with no handler, including a pair with index 2. Use a pair from the [route table](/docs/getting-started/supported-assets#route-pairs). Sovryn and Tropykus are not routes of this protocol.

At launch, the app and the BitChill swapper use all six pairs. BitChill adds its own policy to a USDRIF or USDT0 schedule: it buys one only when the period is 7, 14, or 28 days and the schedule is accepted under the [DEX purchase rules](/docs/user-guide/purchase-limits). The contracts do not enforce that policy, so a direct call can create a schedule that BitChill does not buy. The exit calls remain available, under the same route and window conditions. An integration should tell its users that BitChill never buys a USDRIF or USDT0 schedule with another period, and that a schedule with a supported period can still wait in the queue.

Take the active pairs from the deployment, not from a fixed list. Read the handler with `getHandler(token, routeIndex)` on the registry. A zero address means that pair has no handler. An assigned handler does not show that BitChill buys that pair. A later reviewed configuration can assign a new pair on the same registry. An integration that reads the registry needs no code change for it. Do not map index 2 to any venue.

## Claim rBTC

```solidity
function withdrawAllAccumulatedRbtc(address[] calldata tokens, uint256[] calldata routeIndexes) external;
```

This is the only rBTC claim call on the manager. The manager has no single-pair claim function. The two arrays are positional pairs: `tokens[i]` is claimed only from `routeIndexes[i]`.

- One pair: pass one-element arrays, for example `([DOC], [1])` for DOC on LayerBank.
- Several pairs: pass one entry for each pair, for example `([DOC, DOC], [0, 1])` for both DOC pairs.
- Protocol example with a DEX token: `([DOC, USDT0], [0, 1])`. When the account has no rBTC on the USDT0 pair, the call skips that pair. It still pays the DOC pair when that pair has a balance.
- The arrays must have the same length and must not be empty. Otherwise the call reverts with `DcaManager__ArraysLengthMismatch` or `DcaManager__EmptyWithdrawalArrays`.
- A pair with no handler or with a zero balance is skipped.
- The caller must accept native rBTC with empty calldata. If one payment fails, the whole call reverts and every accumulated balance stays in place.

Read the balance of one pair first with `getAccumulatedRbtcBalance(user, token, routeIndex)` if you want to send only pairs that have rBTC.

## Events to follow

No single event is a complete record. Read these events together:

| Fact | Event |
| --- | --- |
| Opening balance of a new schedule | `DcaManager__DcaScheduleCreated` (`depositAmount`) |
| Later principal changes: deposit, withdrawal, purchase, interest top-up, lending-share withdrawal | `DcaManager__TokenBalanceUpdated` |
| Schedule deleted | `DcaManager__DcaScheduleDeleted`. `refundedAmount` is the measured handler outflow, which can differ from the last balance. Creation and deletion emit no `DcaManager__TokenBalanceUpdated` |
| Principal paid out | `TokenHandler__TokenWithdrawn` |
| Interest paid out | `LendingHandler__InterestWithdrawn`. It does not emit `TokenHandler__TokenWithdrawn` |
| Purchase per schedule | `PurchaseRbtc__RbtcBought`. No event reports the new cadence anchor: recompute it from the earlier anchor and the period, or read `getDcaSchedule` |
| rBTC claimed | `PurchaseRbtc__rBtcWithdrawn` |

From the manager:

- `DcaManager__DcaScheduleCreated`
- `DcaManager__TokenBalanceUpdated`
- `DcaManager__PurchaseAmountSet`
- `DcaManager__PurchasePeriodSet`
- `DcaManager__SchedulePauseSet`
- `DcaManager__DcaScheduleDeleted`
- `DcaManager__ScheduleToppedUpFromInterest`
- `DcaManager__ProtectedPurchaseWindowActivated`
- `DcaManager__TokenMinPurchaseAmountSet`, `DcaManager__MinPurchasePeriodSet`, and `DcaManager__MaxSchedulesPerTokenSet` (see [Configuration events](#configuration-events))

`DcaManager__TokenBalanceUpdated` reports the resulting principal balance, not the change. `withdrawLendingShares` emits only `DcaManager__TokenBalanceUpdated` on the manager side, and only for a schedule whose balance was nonzero. It emits no created, deleted, or pause event.

The created, deleted, and balance events include the token and the decimal schedule id. The pause event, the purchase amount event, and the purchase period event include the user and the schedule id.

From a handler:

- `TokenHandler__TokenDeposited` and `TokenHandler__TokenWithdrawn`
- `PurchaseRbtc__RbtcBought`, `PurchaseRbtc__SuccessfulRbtcBatchPurchase`, and `PurchaseFees__FeeCredited`
- `PurchaseRbtc__rBtcWithdrawn`
- On a DEX handler (USDRIF or USDT0): `PurchaseUniswap__NewPathSet`, `PurchaseUniswap__PurchasePathAllowedSet`, `PurchaseUniswap__AmountOutMinimumPercentSet`, and `PurchaseUniswap__OracleSet`.
- On a LayerBank handler: `LendingHandler__UserSharesUpdated`, `LendingHandler__SharesRedeemed`, `LendingHandler__SharesRedeemedBatch`, `LendingHandler__InterestWithdrawn`, and `LendingHandler__SharesWithdrawn`. A purchase emits one `LendingHandler__SharesRedeemedBatch` for the batch and no `LendingHandler__SharesRedeemed`. A user withdrawal or an interest withdrawal emits `LendingHandler__SharesRedeemed`.

### Configuration events

A setter emits its `…Set` event, and each constructor logs its initial settings with the same events:

- Manager constructor: `DcaManager__MinPurchasePeriodSet` and `DcaManager__MaxSchedulesPerTokenSet`.
- Handler constructor, fee settings: `PurchaseFees__FeeCollectorAddressSet`, `PurchaseFees__MinFeeRateSet`, `PurchaseFees__MaxFeeRateSet`, and `PurchaseFees__PurchaseLowerBoundSet`. `setFeeRateParams` emits one of the three rate and bound events for each field that changes, and none for a field that stays the same.
- DEX handler constructor: `PurchaseUniswap__OracleSet(address(0), oracle)`, `PurchaseUniswap__AmountOutMinimumPercentSet(0, percent)`, `PurchaseUniswap__NewPathSet`, and `PurchaseUniswap__PurchasePathAllowedSet` with `allowed` true. The old value is zero in the first two.
- `OperationsAdmin` constructor: `OperationsAdmin__RouteRegistered(0, false)`.

A configuration setter that writes the value it already holds reverts with an `…Unchanged` error and emits nothing. `setPurchaseAmount` and `setPurchasePeriod` are user edits, not configuration setters: they do not revert on an equal value and still emit `DcaManager__PurchaseAmountSet` or `DcaManager__PurchasePeriodSet`, with the previous and new values equal. See [Unchanged writes and constructor logs](/docs/contracts/core-contracts#unchanged-writes-and-constructor-logs).

### Event order

The order of logs inside one transaction matters when an indexer follows the state of a schedule.

| Call | Order of logs |
| --- | --- |
| `depositToken` | The manager stores the new balance and emits `DcaManager__TokenBalanceUpdated`. Then the handler pulls the deposit and emits its events. |
| `withdrawToken`, `withdrawTokenAndInterest` | The manager stores the debit and emits `DcaManager__TokenBalanceUpdated`. Then the handler pays out and emits its events. |
| `createDcaSchedule` | The handler pulls the deposit and emits its events. Then the manager emits `DcaManager__DcaScheduleCreated`. |
| `deleteDcaSchedule` | The handler pays out and emits its events. Then the manager emits `DcaManager__DcaScheduleDeleted`. |
| A purchase | The manager emits `DcaManager__TokenBalanceUpdated` for each row. Then the handler buys and emits its purchase events. |
| `withdrawLendingShares` | The manager emits `DcaManager__TokenBalanceUpdated(token, scheduleId, 0)` for each funded schedule on the route. It emits none for a schedule that is already at zero. Then the handler emits `LendingHandler__UserSharesUpdated(user, previous, finalBook)`, then `LendingHandler__SharesWithdrawn(user, receiptToken, shares)`. |

The purchase calls share the reentrancy guard of the user calls. A callback during a user call cannot run a purchase. Apply schedule events in log order. A balance update records principal at that point. A later delete event retires the schedule.

### Lending-share withdrawal

`withdrawLendingShares` emits this event on the handler:

```solidity
event LendingHandler__SharesWithdrawn(address indexed user, address indexed receiptToken, uint256 shares);
```

- `shares` is in receipt-share units of the lending protocol. On LayerBank this is the scaled aToken amount. It is not a stablecoin amount. Do not add it to a stablecoin total, and do not turn it into a stablecoin value without the current index.
- `shares` is the measured transfer: the fall in the handler's receipt-share balance. It is positive. `LendingHandler__UserSharesUpdated` of the same transaction reports the final book, `finalBook`.
- If exactly one booked share remains after the transfer, the handler forfeits it. The share stays on the handler, the final book is zero, and `previous - finalBook` equals `shares + 1`. Otherwise `previous - finalBook` equals `shares`.
- A larger remainder stays booked to the user, so `finalBook` can be above zero. A lending protocol that transfers less than requested can cause it. Do not assume that `finalBook` is zero. A later call can withdraw the remaining shares, even when every schedule balance is zero.
- `receiptToken` is the token that the handler transferred to the user.
- The balance events are principal debits. They are not stablecoin cash payouts. A share withdrawal emits no `TokenHandler__TokenWithdrawn`, no `LendingHandler__SharesRedeemed`, and no `LendingHandler__InterestWithdrawn`. No stablecoin leaves the handler.
- A schedule balance debit to zero in this transaction does not mean that the user received stablecoin. A cash ledger must not record a payout for it.

Example with a one-share remainder, in receipt-share units: the user holds 1,000 booked shares and one funded schedule, and the handler transfers 999. The transaction logs `DcaManager__TokenBalanceUpdated(token, scheduleId, 0)`, then `LendingHandler__UserSharesUpdated(user, 1000, 0)`, then `LendingHandler__SharesWithdrawn(user, receiptToken, 999)`. The remaining share is forfeited and stays on the handler. The user's book is zero.

Example with a larger remainder: the handler transfers 998 of 1,000. The logs end with `LendingHandler__UserSharesUpdated(user, 1000, 2)` and `LendingHandler__SharesWithdrawn(user, receiptToken, 998)`. The user keeps 2 booked shares. Another call can withdraw them, and it clears any schedule balance that the user funded again before it.

A LayerBank principal withdrawal that redeems nothing emits only `DcaManager__TokenBalanceUpdated`. The handler logs nothing, so there is no `TokenHandler__TokenWithdrawn`. This happens when the user's shares are worth zero. The manager still debits the requested principal.

## Checks that revert

User calls, examples:

- `DcaManager__InexistentSchedule`
- `DcaManager__NotScheduleOwner`
- `DcaManager__ScheduleIdIndexMismatch`
- `DcaManager__DepositsPaused`
- `DcaManager__SchedulePaused`
- `DcaManager__PurchaseAmountExceedsBalance` (`createDcaSchedule` only)
- `DcaManager__PurchasePeriodMustBeWholeDays`
- `DcaManager__CannotBuyIfPurchasePeriodHasNotElapsed`
- `DcaManager__ScheduleBalanceNotEnoughForPurchase`
- `DcaManager__UserMutationsLocked`
- `DcaManager__TokenNotAccepted`
- `DcaManager__TokenIsNotLent` (a `withdrawLendingShares` call on an idle or unregistered route)
- `LendingHandler__NoSharesToWithdraw(user)` (a `withdrawLendingShares` call by a user with no shares in that handler)
- `LendingHandler__ShareConsumptionMismatch(intendedDecrease, balanceBefore, balanceAfter)`. A lending redeem, a purchase, or a `withdrawLendingShares` call can raise it. In a share withdrawal, the handler's receipt-share balance did not fall, or fell by more than the booked shares.
- `LendingHandler__DepositConsumptionMismatch(intendedDecrease, balanceBefore, balanceAfter)` (selector `0x64ec060f`). A deposit or a create on a LayerBank route reverts when the lending market does not take exactly the deposit. The revert keeps the user's tokens in the user's account.

Purchase calls, examples:

- `PurchaseRbtc__BelowSwapperMinimum(received, scaledMinimum)`
- `PurchaseRbtc__ZeroQuotedStablecoinInput()` (selector `0x4e339109`)
- `PurchaseRbtc__InputAmountNotFullySpent`
- `LendingHandler__ZeroShareValue`

The second argument of `PurchaseRbtc__BelowSwapperMinimum` is the minimum after scaling to the actual input. It can differ from the `minRbtcOut` value of the batch. On a DEX handler, the router enforces the oracle floor as part of `amountOutMinimum`, so an output below the floor is a router revert, not a BitChill error. See [Purchase minimum](/docs/contracts/core-contracts#purchase-minimum).

## Exit rules for a client

A schedule pause blocks purchases for that schedule. A deposit pause blocks schedule creation and `depositToken` for one token and one route. Neither pause blocks an eligible `topUpFromInterest`, an edit, a withdrawal, a delete, or an rBTC claim.

The protected window blocks the schedule edits, a delete, both principal withdrawal calls, a bulk interest withdrawal, and a lending-share withdrawal. A window opened in block `N` blocks these calls through block `N + 4`. They are possible from block `N + 5`, if no new window has opened. A swapper can open consecutive windows. See [Protected purchase window](/docs/user-guide/manage-schedules#protected-purchase-window). An rBTC claim stays available.

A lending-share withdrawal is a fallback for a lending route that cannot pay stablecoin. It transfers receipt tokens and no stablecoin. A client does not use it as an ordinary exit, and the BitChill front end keeps it disabled unless a lending protocol failure makes the stablecoin withdrawal impossible. See [Withdraw lending shares](/docs/contracts/core-contracts#withdraw-lending-shares).

A delete closes the schedule and requests the remaining principal. It does not claim interest or rBTC. A client must not show the booked amount as a guaranteed payout. See [Withdraw and delete](/docs/user-guide/manage-schedules#withdraw-and-delete).

Keep the exit calls available when your stored copy is missing or stale. Website data must not be required for a withdrawal, a delete, or an rBTC claim.

The [offchain services page](/docs/contracts/offchain-services) describes how BitChill's own swapper, monitoring service, data API, and app follow these rules.
