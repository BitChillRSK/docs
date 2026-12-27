---
sidebar_position: 1
---

# How DCA works

Dollar-cost averaging buys a fixed amount on a repeated cadence. You do not choose a single entry price. BitChill records that cadence in a schedule on Rootstock.

The V2 contracts that run this schedule are [deployed on Rootstock mainnet](/docs/contracts/addresses).

## What you set

A schedule stores these facts:

- The stablecoin. The protocol implements DOC, USDRIF, and USDT0. At launch the app takes new schedules and deposits only in DOC.
- The route: idle or LayerBank. At the initial launch, DOC has both routes.
- The deposit, which is principal the schedule can still spend or withdraw.
- The purchase amount, in that stablecoin. The schedule is debited this gross amount for each purchase. On a lending route, the stablecoin actually spent can differ.
- The cadence, as a whole number of UTC days.
- A pause flag for purchases on that schedule.

The schedule id is a decimal number. You use that id together with the stablecoin. The id comes from a counter. It starts at 1. A delete retires the id. The protocol does not reuse it.

## Cadence

The cadence is a grid of UTC midnights. The cadence anchor is the UTC midnight of the newest consumed slot. The anchor is zero before the first purchase. The anchor is not the time of the purchase transaction.

The first purchase has no due date. It can run from the creation day on, when the swapper submits it. The first successful purchase sets the anchor to midnight UTC of the day it runs. A later purchase becomes eligible at 00:00 UTC on the due day. The contract does not reserve a minute inside that day. If several due days pass before a purchase succeeds, the purchase consumes the newest due slot and skips the missed slots. There is no catch-up.

A change of the period keeps the anchor. The next due day is the anchor plus the new period, so a shorter period can make a schedule due at once.

A due day is not a completed purchase. The swapper must submit the transaction. The schedule must have enough principal for one purchase. A schedule pause blocks that purchase. Liquidity, a non-zero rBTC output, and a successful transaction are also required. For DOC, the minimum sent by the swapper is the price check, when it is supplied. BitChill's swapper policy is to send a positive one. The swapper can also leave a due purchase for a later run, for example when its quote fails, when Money on Chain cannot redeem the DOC amount yet, or when a USDRIF or USDT0 schedule waits or is left out under the [DEX purchase rules](/docs/user-guide/purchase-limits). If it waits past the next due day, the later purchase consumes only the newest due slot.

## One purchase

1. The swapper names the stablecoin, the route, and the schedule id.
2. The schedule is debited the gross purchase amount in stablecoin.
3. The handler sends the retrieved stablecoin to the purchase venue. DOC purchases redeem through Money on Chain. In the protocol, USDRIF and USDT0 purchases swap through Uniswap V3. The app does not open those two stablecoins at launch.
4. The purchase fee is a share of the measured rBTC output. The fee is not taken from the stablecoin before the purchase.
5. The handler credits you with the buyer-net rBTC.

The screen shows the gross purchase amount and the buyer-net rBTC. The screen does not show an exact fee row.

## Where rBTC sits

Purchased rBTC stays in the handler until you claim it. One handler serves one stablecoin and one route. Schedules that share that pair add rBTC to the same balance.

## Where the stablecoin sits

| Route | What happens to waiting stablecoin |
| --- | --- |
| Idle | The handler holds it. It earns no lending yield. |
| LayerBank | The handler can lend it. |

The initial launch supports DOC only, on idle and LayerBank. Sovryn is not a route in this protocol. See [Initial launch](/docs/getting-started/supported-assets#initial-launch-doc-only) and [Not at launch](/docs/getting-started/supported-assets#not-at-launch).

## A principal example

This table follows principal only. It uses a gross purchase of 100 DOC and a 7-day cadence. It does not show a fee, a price, or an interest amount.

| Due day | Principal before the purchase | Gross amount debited |
| --- | --- | --- |
| Start | 1000 DOC | None |
| First due day | 1000 DOC | 100 DOC |
| Next due day | 900 DOC | 100 DOC |

If a due day is missed, that row does not run later as an extra purchase.

## Read next

- [Stablecoins and routes](/docs/getting-started/supported-assets)
- [Create a schedule](/docs/user-guide/create-schedule)
- [Fees](/docs/user-guide/fees)
