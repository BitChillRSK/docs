---
sidebar_position: 1
slug: /
---

# What is BitChill?

BitChill is a dollar-cost averaging protocol on [Rootstock](https://rootstock.io/). You deposit a stablecoin on a schedule. An allowlisted swapper can buy rBTC for that schedule. rBTC is the native asset of Rootstock.

These pages describe BitChill V2. Its contracts were deployed on Rootstock mainnet on 26 December 2026. See the [contract addresses](/docs/contracts/addresses). Users of the earlier version can read [BitChill V1](/docs/resources/faq#bitchill-v1).

## What a schedule does

- You choose one stablecoin and one route.
- You set a purchase amount and a cadence. The cadence is a whole number of UTC days.
- Each purchase debits the gross purchase amount from your schedule. On a lending route, the stablecoin actually spent can differ. The purchase fee is taken in rBTC from the swap output. You receive the buyer-net rBTC.
- A lending route can lend the stablecoin that is still waiting. The idle route earns no lending yield.
- You withdraw, delete, and claim rBTC with your own transaction. Website data never blocks that exit.

## How a purchase moves

```mermaid
flowchart TB
    User[User]
    Manager[DcaManager]
    Admin[OperationsAdmin]
    Handler[TokenHandler]
    Venue[RouteVenue]
    Purchase[PurchaseVenue]

    User -->|create deposit withdraw delete claim| Manager
    Manager -->|resolve token and route| Admin
    Manager -->|move stablecoin and rBTC| Handler
    Handler -->|hold or lend stablecoin| Venue
    Handler -->|send retrieved stablecoin| Purchase
    Purchase -->|rBTC output| Handler
```

1. You create a schedule. You name the stablecoin, the deposit, the purchase amount, the cadence, and the route.
2. The handler holds the stablecoin. A lending handler can lend it. An idle handler does not lend it.
3. The first purchase can run from the creation day on, when the swapper submits it. The first successful purchase [starts the cadence](/docs/getting-started/how-dca-works#cadence) at midnight UTC of the day it runs. The schedule is debited the full gross purchase amount. The fee is a share of the measured rBTC output.
4. The handler stores your buyer-net rBTC until you claim it. That balance is per user, per stablecoin, and per route. It is not stored on each schedule.
5. You can withdraw principal, delete the schedule, or claim rBTC. A delete closes the schedule and requests the remaining principal. It does not claim interest or rBTC. See [Withdraw and delete](/docs/user-guide/manage-schedules#withdraw-and-delete).

A purchase has no guaranteed minute. A missed cadence slot is skipped. There is no catch-up. A purchase also needs the swapper, enough balance, and a schedule that is not purchase-paused. A deposit pause does not by itself stop a purchase. The purchase also needs liquidity, a non-zero rBTC output that meets the minimum when one is set, and a successful transaction.

## Initial launch

:::info[Initial launch]

The initial launch supports DOC, USDRIF, and USDT0, each on the idle route (index 0) and the LayerBank route (index 1). A DOC purchase redeems at Money on Chain. A USDRIF or USDT0 purchase swaps on Uniswap V3, and the [DEX purchase rules](/docs/user-guide/purchase-limits) apply to it. A new USDRIF or USDT0 schedule can have to wait when the pools cannot take it within the published cost limit.

:::

## What the protocol implements

Each handler serves one stablecoin on one route. The protocol source has these handlers:

| Stablecoin | Decimals | Purchase venue | Routes in the protocol | Initial launch |
| --- | --- | --- | --- | --- |
| DOC | 18 | Money on Chain redemption | Idle (index 0), LayerBank (index 1) | Idle and LayerBank |
| USDRIF | 18 | Uniswap V3 swap through USDT0 | Idle (index 0), LayerBank (index 1) | Idle and LayerBank |
| USDT0 | 6 | Uniswap V3 swap | Idle (index 0), LayerBank (index 1) | Idle and LayerBank |

All stablecoins share one manager, one registry, one schedule model, one fee formula, and one claim call. Only the purchase venue and the holding route differ by handler. Sovryn and Tropykus are not routes in this protocol. Route index 2 stays unused. The [supported tokens page](/docs/getting-started/supported-assets#initial-launch) explains what opens at launch, route index 2, and the earlier BitChill deployment.

## Security status

Kann Audits (November 2026) and Zealynx Security (December 2026) reviewed the V2 contracts by hand. A review is not a guarantee. The 2025 Ivan Fitro reports cover the V1 protocol, not this version.

[Read the audit status](/docs/security/audits)

## Read next

1. [How a schedule runs](/docs/getting-started/how-dca-works)
2. [Stablecoins and routes](/docs/getting-started/supported-assets)
3. [Prepare a Rootstock wallet](/docs/user-guide/connect-wallet)
4. [Contract architecture](/docs/contracts/architecture)
