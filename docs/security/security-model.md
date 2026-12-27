---
sidebar_position: 2
---

# Security model

This page describes the controls in the V2 contracts. Kann Audits and Zealynx Security reviewed this version by hand in 2026. A review is not a guarantee. See [Audit status](/docs/security/audits). The contract owner is the [BitChill Safe](/docs/contracts/addresses#roles).

## User control

You sign the calls that move your funds:

- create, fund, edit, and pause a schedule
- withdraw principal
- delete a schedule, which returns principal
- claim rBTC
- on a lending route, withdraw or credit interest
- on a lending route, as a fallback, withdraw your lending shares as receipt tokens

The manager stores the schedule. The handler holds the stablecoin and the rBTC. A claim pays rBTC when you request it. The purchase transaction does not force that payment.

Website data never blocks a user exit. A missing or stale page is not a lock on the contract.

## Pauses

| Pause | Who sets it | What it blocks |
| --- | --- | --- |
| Schedule pause | The schedule owner | Purchases for that schedule |
| Deposit pause | The owner, for one token and one route | New deposits for that pair |

Neither pause blocks a withdrawal, a delete, an rBTC claim, or an edit.

## Protected window

A swapper can open a five-block window before a purchase batch. During that window the contract refuses an amount edit, a period edit, a pause edit, a delete, a principal withdrawal, an interest withdrawal, and a lending-share withdrawal. An rBTC claim stays available. A deposit stays available unless that pair is deposit-paused.

The window stops a user from changing the purchased state after the swapper has prepared the batch. It is not a pause of the exit forever. The blocked calls return after the window.

## Callers

| Caller | Gate |
| --- | --- |
| User | The schedule's `user` field must be the caller |
| Swapper | The registry allowlist |
| Owner | Owner-only configuration |
| Handler entry | The call must come from the manager |

The manager uses a reentrancy guard on the user calls that change balances, edit schedules, and pay claims. The purchase calls are swapper-only and do not take that guard. A token or a lending market can therefore run a purchase from a callback during a user call. For that reason, a deposit or a withdrawal stores and logs the new balance before the handler call. See [Event order](/docs/contracts/integration#event-order).

## Purchase limits

- The purchase amount meets the token minimum. At creation it does not exceed the deposit. An edit can set it above the schedule balance, and the schedule then does not buy until its balance covers one purchase.
- The period is a whole number of UTC days and meets the minimum.
- The first purchase is eligible on the creation UTC day once the swapper submits it. A later purchase becomes eligible at 00:00 UTC on the due day.
- Missed slots are skipped. There is no catch-up.
- The measured gross rBTC is checked against the batch minimum, scaled to the actual input and rounded up. A short result reverts the purchase.
- A schedule pause reverts a batch that includes that schedule.

## Fee limit

The owner sets the fee curve on each handler. The contract rejects a maximum rate above 500 basis points. The fee is taken from the rBTC output. The gross stablecoin amount is still spent. No live rate is published.

## External systems

A purchase or a lending route depends on systems outside these contracts:

- Money on Chain, for a DOC purchase
- LayerBank, for a LayerBank route
- Rootstock block production and gas
- Uniswap V3 and the Money on Chain BTC/USD oracle, for a USDRIF or USDT0 purchase through a DEX handler. The app does not open those handlers at launch.

The initial launch supports DOC only, on idle and LayerBank. Sovryn and Tropykus are not routes in this protocol. The idle route does not depend on a lending venue.

A lending route can fail to pay stablecoin, for example after an unexpected upgrade of the lending protocol. The fallback call `withdrawLendingShares` moves the caller's receipt tokens to the caller's wallet and redeems no stablecoin. It gives no guarantee of a stablecoin payout. The holder redeems the receipt tokens at the lending protocol, on its conditions. The fallback does not help when the lending protocol blocks receipt-token transfers. On LayerBank, a paused reserve blocks the call and a frozen reserve does not. See [Withdraw lending shares](/docs/contracts/core-contracts#withdraw-lending-shares).

A Money on Chain redemption uses the Money on Chain price. The DOC handler passes no minimum to Money on Chain and has no oracle floor, so the scaled batch minimum is its only output check. The BitChill swapper always sends a positive DOC minimum. A DEX handler gives the router the larger of the scaled batch minimum and an oracle floor as `amountOutMinimum`, so the router enforces the floor. The handler then checks the measured output against the scaled batch minimum. Its swap path must be on the handler's allowlist. A failed check reverts the purchase. See [Purchase minimum](/docs/contracts/core-contracts#purchase-minimum) and [DEX handler settings](/docs/contracts/core-contracts#dex-handler-settings).

### Oracle floor on a DEX handler

The floor is a configurable percentage of the rBTC output that the Money on Chain BTC/USD oracle implies. The contract repository's deployment configuration starts it at 97%. The owner can move it between 95% and 100%. The 95% lower bound is the contract constant `MIN_AMOUNT_OUT_MINIMUM_PERCENT`, so no owner call can set the percentage below 95%. The owner can still replace the oracle, as described below.

The swapper's quote-derived minimum is the normal bound on each batch. The oracle floor is the backstop for a missing or bad caller minimum.

The bound applies to the percentage only. Replacing the oracle with `setMocOracle` is not bounded by it: the owner can point the handler at any non-zero oracle address that differs from the current one.

## Deployment shape

The V2 deployment created new contract instances. They are not upgradeable proxies. The registry owner assigns each handler once, and an assignment cannot be replaced. The deployment assigned the six handlers. A later pair is a new handler contract and a new assignment on the same registry.

## Read next

- [Audit status](/docs/security/audits)
- [Contract source](https://github.com/BitChillRSK/dca-contracts)
