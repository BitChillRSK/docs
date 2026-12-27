---
sidebar_position: 1
---

# Architecture

BitChill uses one manager, one registry, and one handler for each stablecoin and route. The V2 contracts are [deployed on Rootstock mainnet](/docs/contracts/addresses).

This page describes every production contract in the protocol source. All six handlers are deployed and assigned. The app uses two of them at launch: DOC idle and DOC LayerBank. See [Initial launch](/docs/getting-started/supported-assets#initial-launch-doc-only).

```mermaid
flowchart TB
    User[User]
    Swapper[AllowlistedSwapper]
    Manager[DcaManager]
    Admin[OperationsAdmin]
    Handler[TokenHandler]
    Venue[IdleOrLending]
    Purchase[MocOrUniswap]

    User -->|schedule funds and claims| Manager
    Swapper -->|purchase batch| Manager
    Manager -->|handler lookup| Admin
    Manager -->|stablecoin and rBTC| Handler
    Handler -->|hold or lend| Venue
    Handler -->|send retrieved stablecoin| Purchase
```

## DcaManager

The manager is the user entry and the swapper entry. It stores the schedule ledger. It does not hold the stablecoin, and it does not hold the rBTC.

A schedule is stored under the stablecoin and a decimal schedule id. The value holds the principal, the cadence anchor, the pause flag, the period, the route, the owner, and the purchase amount.

## OperationsAdmin

The registry maps a stablecoin and a route index to one handler. Index 0 is idle. The owner registers other indexes as idle or lending. The protocol uses index 1 for the LayerBank lending route. Index 2 stays unused: no live deployment script registers it, and the protocol does not reuse it for another venue. The initial launch registers index 1 only.

The owner assigns a handler once for each pair. `assignHandler(token, routeIndex, handler)` reverts unless every check below passes:

- The handler is a contract, not an externally owned account.
- The route index is registered.
- The pair has no handler yet. An assignment is add-only.
- The handler address backs no other pair.
- The handler reports the token-handler interface through ERC-165.
- A lending route takes only a lending handler, and an idle route takes only a non-lending handler.
- The handler's stablecoin is the token of the pair.
- The handler's manager points back to this registry.

The owner can pause new deposits for one assigned pair. The owner keeps the swapper allowlist.

A pair with no handler is not active. A create on it reverts. `getHandler(token, routeIndex)` returns the zero address for it. The deployment decides the active pairs, not the code: a later pair on the same registry needs a handler and an assignment, not a new manager. A pair on a route that is not registered first needs the owner to register that route.

## Handlers

A handler custodies the stablecoin for one pair and the rBTC bought for that pair. Users call the manager. The handler accepts balance changes, purchases, and rBTC payouts only from its immutable manager. The handler's own owner sets its fee curve and, on a DEX handler, its oracle floor and path allowlist.

Each handler contract combines one holding base with one purchase venue:

| Holding base | What happens to waiting stablecoin |
| --- | --- |
| Idle | The handler holds the stablecoin. Each schedule balance in the manager is the liability. The handler balance is the pooled cover. |
| LayerBank lending | The handler supplies the stablecoin to the LayerBank pool. A per-user share book stores scaled receipt-token amounts. |

| Purchase venue | How a purchase buys rBTC |
| --- | --- |
| Money on Chain | The handler redeems DOC at Money on Chain and measures the native rBTC it received. |
| Uniswap V3 | The handler swaps on its active path to WRBTC and measures the WRBTC it received. It unwraps WRBTC when it pays a claim. |

The protocol source has these production handler contracts:

| Contract | Stablecoin | Route | Holding base | Purchase venue | In the app at launch |
| --- | --- | --- | --- | --- | --- |
| `IdleDocHandlerMoc` | DOC | 0 | Idle | Money on Chain | Used |
| `LayerBankDocHandlerMoc` | DOC | 1 | LayerBank lending | Money on Chain | Used |
| `IdleHandlerDex` | USDRIF, USDT0 (one deployment each) | 0 | Idle | Uniswap V3 | Coming soon |
| `LayerBankHandlerDex` | USDRIF, USDT0 (one deployment each) | 1 | LayerBank lending | Uniswap V3 | Coming soon |

The DEX handlers are deployed. The app does not open them at launch. See [Enabling USDRIF and USDT0](/docs/getting-started/supported-assets#enabling-usdrif-and-usdt0). Sovryn and Tropykus are not handler routes in this protocol. The source keeps a test-only Sovryn adapter in `src/sovryn-legacy` and a test-only Tropykus adapter in `src/tropykus-legacy`. Both are outside the deployment and the audit scope. Only local and fork test lanes build them, and no production deployment uses them. The deploy scripts reject Sovryn on a live network and register no route 2. An idle handler does not lend. See [Not at launch](/docs/getting-started/supported-assets#not-at-launch).

### Shared building blocks

| Block | Role |
| --- | --- |
| `TokenHandler` | Deposit and withdrawal of the stablecoin, manager-only. ERC-165 interface. |
| `IdleHandler` | Holding base with no lending and no per-user book. |
| `LendingHandler` | Per-user shares, share-to-stablecoin conversion, withdrawal clamp, interest, and the exact-sum batch redeem. The LayerBank adapter adds the venue calls, including the receipt-token transfer for `withdrawShares`. Only the manager can call `withdrawShares`. |
| `PurchaseRbtc` | The purchase pipeline: retrieve the stablecoin, scale the caller minimum, buy, check that the input was fully spent, split the output, and pay claims. |
| `PurchaseFees` | The fee curve and the fee collector. |
| `PurchaseMoc` | The Money on Chain venue. |
| `PurchaseUniswap` | The Uniswap V3 venue, with the oracle floor and the path allowlist. |
| `StablecoinSource` | The handler's immutable stablecoin and the batch-funding hook that the holding base implements. |
| `DcaManagerAccessControl` | Restricts handler entry points to the manager set at construction. |
| `BitChillOwnable` | The owner policy of the manager, the registry, and each handler: two-step ownership transfer and no renounce. |

## Who can call

| Caller | Allowed work |
| --- | --- |
| Schedule owner | Create, fund, edit, pause purchases, withdraw, delete, and claim for that account. On a lending route, a fallback call withdraws the lending shares as receipt tokens. |
| Allowlisted swapper | Submit a purchase batch and open the protected purchase window |
| Owner | Set routes, handlers, deposit pauses, swappers, fee parameters, token minimums, and schedule limits |

## Purchase path

The swapper submits one or more due schedule ids for one stablecoin and one route. The manager reads the buyer and the gross amount from the schedule and debits that amount. The handler spends the stablecoin that it retrieves. The fee is a share of the measured rBTC output. The buyer is credited with buyer-net rBTC.

On a lending route, a user's shares can be worth less than the scheduled amount. The handler then lowers that row's weight to what the shares cover, and spends the stablecoin actually redeemed. The fee and each buyer's part use these funded weights. A row worth zero reverts the batch. See [How rBTC is split](/docs/user-guide/fees#how-rbtc-is-split).

A batch carries a gross minimum output and the stablecoin input that the minimum was quoted for. The handler scales the minimum to the actual input and rounds up. If the measured gross output is below the scaled minimum, the purchase reverts. See [Purchase minimum](/docs/contracts/core-contracts#purchase-minimum).

The handler also checks that the venue took exactly the retrieved stablecoin. A partial spend reverts the batch with `PurchaseRbtc__InputAmountNotFullySpent`. A DEX handler also requires the router's balance of each intermediate token to end where it started.

## Lending-share withdrawal

A lending route can fail to pay stablecoin, for example after an unexpected upgrade of the lending protocol. `DcaManager.withdrawLendingShares(token, routeIndex)` is the fallback for that case. It clears the caller's schedule balances on one token and lending route, then calls `withdrawShares(user)` on the handler. The handler transfers the caller's receipt tokens to the caller, measures the fall in its own receipt-share balance, and debits the caller exactly that fall. It redeems no stablecoin. The call is blocked during a protected window and while the lending protocol blocks receipt-token transfers. The full entry is on the [core calls page](/docs/contracts/core-contracts#withdraw-lending-shares).

## Read next

- [Core calls](/docs/contracts/core-contracts)
- [Contract addresses](/docs/contracts/addresses)
- [Integration notes](/docs/contracts/integration)
- [Offchain services](/docs/contracts/offchain-services)
