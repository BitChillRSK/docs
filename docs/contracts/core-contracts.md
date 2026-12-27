---
sidebar_position: 2
---

# Core calls

These signatures describe BitChill V2. Take the manager address from the [address page](/docs/contracts/addresses). Do not send these calls to a V1 contract.

## DcaManager user calls

```solidity
function createDcaSchedule(
    address token,
    uint256 depositAmount,
    uint256 purchaseAmount,
    uint256 purchasePeriod,
    uint256 routeIndex
) external;

function depositToken(address token, uint64 scheduleId, uint256 depositAmount) external;
function setPurchaseAmount(address token, uint64 scheduleId, uint256 newPurchaseAmount) external;
function setPurchasePeriod(address token, uint64 scheduleId, uint256 newPurchasePeriod) external;
function setSchedulePaused(address token, uint64 scheduleId, bool paused) external;
function deleteDcaSchedule(address token, uint64 scheduleId, uint256 scheduleIdIndex) external;
function withdrawToken(address token, uint64 scheduleId, uint256 withdrawalAmount) external;
function withdrawTokenAndInterest(address token, uint64 scheduleId, uint256 withdrawalAmount) external;
function topUpFromInterest(address token, uint64 scheduleId, uint256 amount) external;
function withdrawAllAccumulatedInterest(address[] calldata tokens, uint256[] calldata routeIndexes) external;
function withdrawLendingShares(address token, uint256 routeIndex) external;
function withdrawAllAccumulatedRbtc(address[] calldata tokens, uint256[] calldata routeIndexes) external;
```

`withdrawAllAccumulatedRbtc` is the only rBTC claim call. Its two arrays are positional pairs of token and route. For one pair, pass one-element arrays. For several pairs, pass one entry for each pair. A pair with no handler or with a zero balance is skipped. Empty arrays or arrays of different length revert. The [integration notes](/docs/contracts/integration#claim-rbtc) give examples.

`withdrawTokenAndInterest` and `topUpFromInterest` are for a lending route. An idle schedule reverts those calls, and so does `getAccruedInterest` on an idle route. `withdrawAllAccumulatedInterest` does not revert for an idle or unassigned pair: it skips it. `topUpFromInterest` adds lending interest to one schedule's principal. It does not move tokens out. The new balance must pay for at least one more whole purchase than the old balance. A delete requests the remaining principal and does not claim interest or rBTC. The [payout can be lower](/docs/user-guide/manage-schedules#withdraw-and-delete) than the booked amount. Read accrued interest with `getAccruedInterest`. These pages do not publish an interest figure.

A withdrawal amount of the maximum `uint256` value means the whole principal of that schedule.

`withdrawLendingShares` is a fallback call for one lending route. It does not pay stablecoin. See [Withdraw lending shares](#withdraw-lending-shares).

## Withdraw lending shares

```solidity
function withdrawLendingShares(address token, uint256 routeIndex) external;
```

**Purpose.** This call is a fallback. It is for the case where a withdrawal of stablecoin from a lending route becomes impossible, for example after an unexpected upgrade of the lending protocol. In that case BitChill enables it in its front end. Calling it in any other case, on a block explorer or elsewhere, is not recommended. The front end does not offer it by default.

**Effect.** The call acts on one stablecoin and one lending route, for the whole position of the caller:

- Every schedule balance that the caller holds on that token and route becomes zero. The schedules stay and can be funded again.
- The caller's wallet receives the lending protocol's receipt token, not stablecoin. On LayerBank this is the aToken of the handler. The transfer covers principal and interest together. The contract does not split them.
- No stablecoin is redeemed, and no stablecoin leaves the handler.

**After the call.** The receipt tokens are in the caller's own wallet. The holder redeems them at LayerBank directly, on LayerBank's conditions, such as its liquidity and pauses. Holding receipt tokens does not guarantee immediate stablecoin. BitChill does not redeem them for the holder.

**Remainder.** The handler measures the fall in its own receipt-share balance and debits the caller that amount. If exactly one booked share remains after the transfer, the handler forfeits it: the share stays on the handler and the caller's book becomes zero. A larger remainder stays booked to the caller, and a later call can request it. The schedules are cleared again on each call. A lending protocol that transfers less than requested can leave a larger remainder, so a client must not assume that the booked shares end at zero. `LendingHandler__SharesWithdrawn.shares` is the measured transfer and does not include a forfeited share. `LendingHandler__UserSharesUpdated` reports the final book.

**When it is blocked.**

- During a protected window. A window opened in block `N` blocks the call from block `N` through block `N + 4`, inclusive. The call is possible from block `N + 5`, if no new window has opened. A swapper can open consecutive windows.
- While the lending protocol blocks receipt-token transfers. On LayerBank, a paused reserve blocks the transfer and so blocks this call. A frozen reserve does not block it under the pinned implementation.

**Reverts.**

| Case | Error |
| --- | --- |
| The route is idle, or the route is not registered | `DcaManager__TokenIsNotLent(token)` |
| The route is a lending route but has no handler for the token | `DcaManager__TokenNotAccepted(token, routeIndex)` |
| The caller holds no shares in that handler | `LendingHandler__NoSharesToWithdraw(user)` |
| The handler's receipt-share balance did not fall, or fell by more than the booked shares | `LendingHandler__ShareConsumptionMismatch` |
| A protected window is active | `DcaManager__UserMutationsLocked(unlockBlock)` |

A revert undoes the whole call, including the schedule balance changes.

**Units.** A share amount is in receipt-share units of the lending protocol. For LayerBank this is the scaled aToken amount (`scaledBalanceOf`). It is not a stablecoin amount. A share amount does not give a stablecoin value without the current LayerBank index. The [integration notes](/docs/contracts/integration#lending-share-withdrawal) give the events and their order.

## Schedule record

```solidity
struct DcaSchedule {
    uint128 tokenBalance;
    uint48 cadenceAnchor;
    bool paused;
    uint32 purchasePeriod;
    uint32 routeIndex;
    address user;
    uint96 purchaseAmount;
}
```

`tokenBalance` is principal the schedule can spend or withdraw. `cadenceAnchor` is a UTC midnight, or zero before the first purchase. `purchasePeriod` is a whole number of UTC days, stored in seconds. `scheduleId` is not inside this struct. You pass the decimal id with the stablecoin.

## Reads

```solidity
function getDcaSchedule(address token, uint64 scheduleId) external view returns (DcaSchedule memory);
function getDcaSchedules(address user, address token)
    external view returns (uint64[] memory scheduleIds, DcaSchedule[] memory schedules);
function getAccumulatedRbtcBalance(address user, address token, uint256 routeIndex) external view returns (uint256);
function getAccruedInterest(address user, address token, uint256 routeIndex) external view returns (uint256);
function getMinPurchasePeriod() external view returns (uint256);
function getMaxSchedulesPerToken() external view returns (uint256);
function getTokenMinPurchaseAmount(address token) external view returns (uint256);
```

`getDcaSchedules` returns ids and records in the same order. A delete can move the last id into a freed slot. Address a schedule by the id and the token.

`getAccruedInterest` returns the lending interest of one account on one stablecoin and lending route, above the principal that its schedules hold. It is a quote at the market's current rate. It reverts on an idle route. The offchain system stores no copy. These pages do not publish an interest figure or an APY.

`getTokenMinPurchaseAmount` returns the current minimum in the token's base units, or zero when no minimum is set.

## Swapper calls

```solidity
struct Batch {
    uint64[] scheduleIds;
    address token;
    uint256 routeIndex;
    uint256 minRbtcOut;
    uint256 quotedStablecoinIn;
}

function batchBuyRbtc(Batch calldata batch) external;                   // selector 0xe34eeaa8
function batchBuyRbtcAcrossHandlers(Batch[] calldata batches) external; // selector 0xaaef8304
function activateProtectedPurchaseWindow() external;
```

Only an allowlisted swapper can call these. A paused schedule in a batch reverts that batch. In a multi-handler call, one failed batch reverts every handler in the call.

The ABI type of `Batch` is `(uint64[],address,uint256,uint256,uint256)`. `quotedStablecoinIn` comes after `minRbtcOut`. An encoder that still uses a four-field tuple gets a different selector, and its call fails.

The manager reads the buyer and the gross purchase amount of each row from storage. It then calls the handler with `batchBuyRbtc(address[],uint64[],uint256[],uint256,uint256)` (selector `0x3f412b64`). Only the manager can call that handler function.

The protected window lasts five blocks. During it, the contract refuses amount edits, period edits, pause edits, deletes, principal withdrawals, interest withdrawals, and lending-share withdrawals. An rBTC claim stays open. A deposit, a new schedule, and an interest top-up stay open. A window opened in block `N` blocks these calls from block `N` through block `N + 4`, inclusive. They are possible again from block `N + 5`, if no new window has opened. A swapper can open the next window at once, so consecutive windows can keep the calls blocked. `revokeSwapper` removes a swapper. See [Protected purchase window](/docs/user-guide/manage-schedules#protected-purchase-window).

## Purchase minimum

Each `Batch` carries one quoted pair: the input of the quote and the minimum output for that input.

- `quotedStablecoinIn` is the gross stablecoin input that the quote used, in the token's base units. It is normally the sum of the gross purchase amounts of the rows. USDT0 uses 6 decimals. DOC and USDRIF use 18 decimals. This value does not change a schedule debit.
- `minRbtcOut` is the gross minimum output for that input, in wei. Gross means before the BitChill purchase fee. On a DOC handler (Money on Chain) the output is native rBTC. On a DEX handler (Uniswap V3) the output is WRBTC.
- The handler first pulls the stablecoin of the rows. The actual input can differ from the quoted input, for example after lending rounding or a short lending row.
- The handler then scales the minimum to the actual input and rounds up: `ceil(minRbtcOut × actualInput / quotedStablecoinIn)`.
- The handler measures the gross output it received. If that output is below the scaled minimum, the purchase reverts with `PurchaseRbtc__BelowSwapperMinimum(received, scaledMinimum)`. Every schedule debit of the batch reverts with it.
- A zero `minRbtcOut` disables this caller check. A positive `minRbtcOut` with a zero `quotedStablecoinIn` reverts with `PurchaseRbtc__ZeroQuotedStablecoinInput()` (selector `0x4e339109`).
- The purchase fee is taken after this check, from the measured output. Buyers receive buyer-net rBTC.

Each venue adds its own check:

| Venue | Check in the handler |
| --- | --- |
| Money on Chain (DOC, initial launch) | The handler passes no minimum to Money on Chain and has no oracle floor. The handler requires a non-zero output. The minimum sent by the swapper is the price check, when it is supplied. BitChill's swapper policy is to send a positive one. |
| Uniswap V3 (USDRIF, USDT0, not open in the app at launch) | The handler gives the router the larger of the scaled caller minimum and the oracle floor as `amountOutMinimum`. The router enforces this value and reverts the swap when the output is lower. The handler does not compare the measured WRBTC with the oracle floor. The measured WRBTC must still reach the scaled caller minimum (`PurchaseRbtc__BelowSwapperMinimum`). |

## Money on Chain handler

A DOC handler calls `redeemFreeDoc(amount)` on the Money on Chain proxy from its own account. It measures the native rBTC that its balance gained. It passes no minimum to Money on Chain. Money on Chain can redeem less than the amount when its free DOC is short. The handler then reverts the batch with `PurchaseRbtc__InputAmountNotFullySpent`, because the venue did not take the whole input. The BitChill swapper reads the free DOC capacity and the Money on Chain gas price cap before it sends DOC work. See [Offchain services](/docs/contracts/offchain-services#swapper).

## DEX handler settings

The DEX handlers are deployed. The app does not open them at launch. This section is the protocol reference for them.

```solidity
// Owner only
function setPurchasePathAllowed(address[] memory intermediateTokens, uint24[] memory poolFeeRates, bool allowed) external;
function setAmountOutMinimumPercent(uint256 amountOutMinimumPercent) external;
function setMocOracle(address newOracle) external;

// Owner or an allowlisted swapper
function setPurchasePath(address[] memory intermediateTokens, uint24[] memory poolFeeRates) external;

// Anyone
function restoreSwapRouterApproval() external;

function getSwapPath() external view returns (bytes memory);
function isPurchasePathAllowed(bytes32 pathHash) external view returns (bool);
function getAmountOutMinimumPercent() external view returns (uint256);
function getMocOracle() external view returns (ICoinPairPrice);
```

### Unchanged writes and constructor logs

A configuration write that sets the value it already holds reverts with an `…Unchanged` error:

- On a DEX handler: `setPurchasePath` (`PurchaseUniswap__PurchasePathUnchanged`), `setPurchasePathAllowed` (`PurchaseUniswap__PurchasePathPermissionUnchanged`), `setAmountOutMinimumPercent` (`PurchaseUniswap__AmountOutMinimumPercentUnchanged`), and `setMocOracle` (`PurchaseUniswap__OracleUnchanged`).
- On any handler: `setFeeCollector` (`PurchaseFees__FeeCollectorUnchanged`).
- On `OperationsAdmin`: `setDepositsPaused` (`OperationsAdmin__DepositsPauseUnchanged`), and `addSwapper` and `revokeSwapper` (`OperationsAdmin__SwapperUnchanged`).
- On the manager: `setMinPurchasePeriod`, `setMaxSchedulesPerToken`, and `setTokenMinPurchaseAmount` (`DcaManager__MinPurchasePeriodUnchanged`, `DcaManager__MaxSchedulesPerTokenUnchanged`, `DcaManager__TokenMinPurchaseAmountUnchanged`).

`setFeeRateParams` does not revert on an unchanged value. It emits an event only for each field that changes.

Each constructor logs its initial settings with the same events as the matching setter. Where an event carries an old value, the constructor logs it as zero: `PurchaseUniswap__OracleSet(address(0), oracle)` and `PurchaseUniswap__AmountOutMinimumPercentSet(0, percent)`. The [integration notes](/docs/contracts/integration#configuration-events) list the events.

### Swap path

- The path is Uniswap V3 `exactInput` bytes: the handler's stablecoin, then a pool fee and an intermediate token for each hop, then the last pool fee and WRBTC. An empty intermediate list is a direct pair. `poolFeeRates` must have one more entry than `intermediateTokens`.
- The constructor installs the first path and allowlists it.
- The owner allowlists or revokes an exact encoded path. The allowlist key is the hash of the encoded bytes. The owner cannot revoke the active path.
- `setPurchasePath` activates a path that is already allowlisted. The owner or an allowlisted swapper can call it. Any other path reverts with `PurchaseUniswap__PurchasePathNotAllowed`. Activating the path that is already active reverts with `PurchaseUniswap__PurchasePathUnchanged`.
- A path change emits `PurchaseUniswap__NewPathSet(intermediateTokens, poolFeeRates, newPath)`. An allowlist change emits `PurchaseUniswap__PurchasePathAllowedSet`.
- After a swap, the router's balance of each intermediate token must equal its balance before the swap. Otherwise the purchase reverts with `PurchaseUniswap__IntermediateBalanceChangedInRouter`.

### Oracle floor

The floor is the lowest WRBTC output that the handler requires from the router:

```text
floor = stablecoinAmount × 10^(18 − stablecoinDecimals) × amountOutMinimumPercent / btcUsdPrice
```

- `btcUsdPrice` comes from the Money on Chain BTC/USD oracle, with 18 decimals. The handler assumes that the stablecoin is worth one US dollar.
- The oracle must report a valid price. Otherwise the purchase reverts with `PurchaseUniswap__OutdatedPrice`.
- `amountOutMinimumPercent` is scaled to 1e18, so 1e18 is 100%. The handler gives the router the larger of the scaled caller minimum and the floor as `amountOutMinimum`, so the router enforces the floor. The handler does not compare the measured WRBTC with the floor. It compares the measured WRBTC only with the scaled caller minimum.
- The floor is a loose emergency bound. The swapper's per-batch minimum is the operational bound.
- Bounds: the floor is at least 95% and at most 100%. The lower bound is the contract constant `MIN_AMOUNT_OUT_MINIMUM_PERCENT` (0.95 ether), so no owner call can set the floor below 95%. The owner can still replace the oracle (see `setMocOracle` below). `setAmountOutMinimumPercent` reverts with `PurchaseUniswap__AmountOutMinimumPercentTooLow` below 95% and with `PurchaseUniswap__AmountOutMinimumPercentTooHigh` above 100%. The constructor applies the same bounds.
- The contract repository's deployment configuration starts with a floor of 97%. The owner can change it between 95% and 100%.
- `setMocOracle` is not bounded by that constant. It rejects the zero address and the current oracle, and accepts any other address.
- A stablecoin with more than 18 decimals is rejected at construction.

## BitChill swapper behaviour

The BitChill swapper is operated software, not a contract. It decides which due schedules to send, quotes the pair of `quotedStablecoinIn` and `minRbtcOut`, and checks the result before a send. Its behaviour is on the [offchain services page](/docs/contracts/offchain-services#swapper). Its operator values are not published.

## Owner settings on the manager

```solidity
function setMinPurchasePeriod(uint256 minPurchasePeriod) external;
function setMaxSchedulesPerToken(uint256 maxSchedulesPerToken) external;
function setTokenMinPurchaseAmount(address token, uint256 minPurchaseAmount) external;
```

The minimum period is a whole number of UTC days and is at least one day. Each stablecoin has its own purchase minimum. A zero minimum is rejected.

The owner can change a token minimum after launch. Setting the value it already holds reverts with `DcaManager__TokenMinPurchaseAmountUnchanged`. Each change emits `DcaManager__TokenMinPurchaseAmountSet(token, amount)`. The manager checks the minimum when a schedule is created and when its purchase amount is edited. An existing schedule keeps its stored amount, and a purchase does not check the minimum. A client reads the current value on chain. A create for a token with no minimum reverts with `DcaManager__TokenMinPurchaseAmountNotSet`.

## OperationsAdmin

```solidity
function registerRoute(uint256 index, bool lends) external;
function assignHandler(address token, uint256 routeIndex, address handler) external;
function setDepositsPaused(address token, uint256 routeIndex, bool paused) external;
function addSwapper(address swapper) external;
function revokeSwapper(address swapper) external;

function getHandler(address token, uint256 routeIndex) external view returns (address handler);
function getRouteClass(uint256 index) external view returns (RouteClass);
function areDepositsPaused(address token, uint256 routeIndex) external view returns (bool paused);
function isSwapper(address account) external view returns (bool);
```

A route class is set once. A handler assignment is add-only. One handler address backs one pair. The [architecture page](/docs/contracts/architecture#operationsadmin) lists the checks of `assignHandler`. The V2 deployment registered route 1 as a lending route and assigned the six handlers. It did not register route 2. Only the `OperationsAdmin` owner sets a deposit pause. It blocks `createDcaSchedule` and `depositToken` for that pair. It does not block a purchase, `topUpFromInterest`, an edit, a withdrawal, a delete, or an rBTC claim.

## Fee settings on a handler

```solidity
struct FeeSettings {
    uint16 minFeeRate;
    uint16 maxFeeRate;
    uint112 feePurchaseLowerBound;
}

function setFeeRateParams(uint256 minFeeRate, uint256 maxFeeRate, uint256 feePurchaseLowerBound) external;
function getFeeSettings() external view returns (FeeSettings memory);
```

Rates are basis points. The maximum rate cannot be above 500. The weight is applied to the rBTC output. The schedule is still debited the gross amount. These pages do not publish a live rate. The [fees page](/docs/user-guide/fees#fee-formula) gives the formula and the rBTC split.

## Validation that callers hit

- The deposit is greater than zero.
- The purchase amount meets the token minimum. At creation it also cannot exceed the deposit (`DcaManager__PurchaseAmountExceedsBalance`). `setPurchaseAmount` has no such check, so an edit can set an amount above the schedule balance. A purchase for a schedule whose balance is below its purchase amount reverts with `DcaManager__ScheduleBalanceNotEnoughForPurchase`, so the schedule does not buy until its balance covers one purchase.
- The period is a whole number of UTC days and meets the protocol minimum.
- The schedule id exists for that token and belongs to the caller.
- A delete index currently points at that id.
- The first purchase has no due date. It sets the anchor to midnight UTC of the day it runs. A later purchase becomes eligible at 00:00 UTC on the due day. `setPurchasePeriod` keeps the anchor. Missed slots are skipped. There is no catch-up.
- A purchase needs enough principal for one gross purchase.

## Source

The public contract repository is [dca-contracts](https://github.com/BitChillRSK/dca-contracts). The [address page](/docs/contracts/addresses) lists the deployed contracts and the release.
