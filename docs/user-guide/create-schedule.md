---
sidebar_position: 2
---

# Create a schedule

A schedule spends one stablecoin on one route and buys rBTC on a UTC-day cadence.

A schedule uses DOC, USDRIF, or USDT0, on the idle route (index 0) or the LayerBank route (index 1). See [Initial launch](/docs/getting-started/supported-assets#initial-launch).

For USDRIF or USDT0, choose a period of 7, 14, or 28 days: BitChill does not buy other periods. A new schedule may also have to wait for room in the pools. The app tells you before you sign. See [DEX purchase rules](/docs/user-guide/purchase-limits).

## Call

`createDcaSchedule` takes:

- `token`, the stablecoin
- `depositAmount`, the first principal
- `purchaseAmount`, the gross stablecoin amount of each purchase
- `purchasePeriod`, the cadence in seconds
- `routeIndex`, the route that will hold the funds

Approve the handler for that token and route. Approve the full deposit. Then call the manager. The handler pulls the deposit to itself. The schedule is credited with that full amount. The handler addresses are on the [address page](/docs/contracts/addresses).

## Checks

The call reverts when any of these checks fail:

- The deposit is zero.
- This token and route have no handler.
- New deposits are paused for this token and route.
- This token has no minimum purchase amount.
- The purchase amount is below that minimum.
- The purchase amount is above the deposit.
- The period is below the protocol minimum.
- The period is not a whole number of UTC days.
- You already hold the maximum number of schedules for this token.
- On a LayerBank route, the lending market does not take exactly the deposit. The call then reverts, and your tokens stay in your account.

### Minimum purchase

The DcaManager owner sets the minimum purchase amount for each stablecoin with `setTokenMinPurchaseAmount`. The owner can change it after launch. The app reads the current value on chain with `getTokenMinPurchaseAmount` and accepts a schedule only against that value.

- A change applies to a new schedule and to a purchase-amount edit. It does not change the stored amount of an existing schedule. A purchase does not check the minimum.
- The minimum is in the token's own base units. There is no single raw-unit minimum for every stablecoin. USDT0 uses 6 decimals. DOC and USDRIF use 18 decimals.
- The contract repository's deployment configuration starts DOC at 25 whole tokens. That is a starting value, not a fixed rule.
- The deployment configuration also set a minimum of 25 whole tokens for USDRIF and USDT0. Without a minimum, a create for a token reverts.

### Period and schedule cap

The deployment configuration sets the minimum period to 7 days and the schedule cap to 10 schedules for each token. The owner can change these values. The app reads the current values on chain.

## Schedule id

The new id is the next decimal counter value. The first id is 1. You keep the id with the stablecoin. A later call uses that pair. The id is not a row number in a list, and it is not a hash.

## Cadence anchor

A new schedule has a cadence anchor of zero. The anchor is not the creation time, and it is not the purchase time. The first purchase can run from the creation day on, when the swapper submits it. The first successful purchase sets the anchor to midnight UTC of the day it runs. A later purchase becomes eligible at 00:00 UTC on the due day. Missed slots are skipped. There is no catch-up. The contract does not promise a minute.

## After creation

The stablecoin is in the handler for that token and route. An idle handler holds it and earns no lending yield. A LayerBank handler can lend it. Purchased rBTC is claimed later. It is not sent to you inside the purchase.

## Read next

- [Manage a schedule](/docs/user-guide/manage-schedules)
- [Fees](/docs/user-guide/fees)
