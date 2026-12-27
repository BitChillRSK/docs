---
sidebar_position: 6
---

# Fees

The purchase fee is taken in rBTC from the swap output. Your schedule is debited the gross stablecoin amount. The handler sends the retrieved stablecoin to the purchase venue. A [lending shortfall](#how-rbtc-is-split) can lower what it spends. You receive the buyer-net rBTC.

The fee is not taken from the stablecoin before the purchase.

The owner sets the fee parameters on each handler. These pages do not publish a percentage. `getFeeSettings()` on a [handler](/docs/contracts/addresses) returns the current settings.

## What the screen shows

The screen shows the gross purchase amount and the buyer-net rBTC. The screen does not show an exact fee row.

## How the weight works

Each purchase has its own fee weight. The weight uses the gross purchase amount and three owner settings:

| Setting | Meaning |
| --- | --- |
| `maxFeeRate` | Rate used at or below the lower bound, in basis points |
| `minFeeRate` | Rate the curve approaches above the lower bound, in basis points |
| `feePurchaseLowerBound` | Gross purchase amount at or below which the maximum rate applies |

One basis point is one ten-thousandth. The denominator is 10,000. The owner sets all three values in one call, `setFeeRateParams`. The contract rejects a minimum rate above the maximum rate. The contract rejects a maximum rate above 500 basis points. That cap is a limit on the setting. It is not a live fee.

At or below the lower bound, the weight uses the maximum rate. Above the lower bound, the rate falls toward the minimum rate. When the two rates differ and the bound is positive, the minimum rate is a limit the curve approaches. A larger purchase does not produce a smaller absolute weight.

The weight is a stablecoin-sized number. It selects the rBTC share. It does not reduce the stablecoin sent into the purchase.

## Fee formula

For one purchase, `x` is the gross purchase amount in token base units. `L` is `feePurchaseLowerBound`. `maxRate` and `minRate` are in basis points. Each result is rounded down.

| Case | Fee weight |
| --- | --- |
| `minRate` equals `maxRate` | `x × maxRate / 10,000` |
| `x ≤ L` | `x × maxRate / 10,000` |
| `x > L` | `(minRate × x² + (maxRate − minRate) × L × (2x − L)) / (x × 10,000)` |

Above the lower bound, the effective rate is:

```text
rate(x) = minRate + (maxRate − minRate) × L × (2x − L) / x²
```

- At `x = L`, the rate is `maxRate`, so the curve has no step at the bound.
- At `x = 2L`, the rate is `minRate + 0.75 × (maxRate − minRate)`.
- At `x = 4L`, the rate is `minRate + 0.4375 × (maxRate − minRate)`.
- At `x = 10L`, the rate is `minRate + 0.19 × (maxRate − minRate)`.
- As `x` grows, the rate approaches `minRate`.
- With the same fee settings, a larger funded amount cannot have a smaller fee weight. The contract rounds the absolute fee once. The rBTC fee also depends on the measured batch output.

The bound is in the token's base units. A handler for a 6-decimal stablecoin needs a bound in 6-decimal units. The owner sets each handler's values. These pages do not publish them.

## How rBTC is split

For a batch, each purchase keeps its own weight. The handler measures the gross rBTC output `Q` once for the batch. `xᵢ` is the funded weight of row `i`: the gross purchase amount, or less on a lending route as described below. `G` is the sum of these weights. `F` is the sum of their fee weights.

| Recipient | Credit |
| --- | --- |
| Buyer of row `i` | `floor(Q × (xᵢ − feeᵢ) / G)` |
| Fee collector | `floor(Q × F / G)` |

The manager always debits the scheduled gross amount. On a lending route, a row whose user shares cannot cover the full amount gets a smaller weight: the value that the shares cover. That value is the row's `xᵢ` for its fee weight and its split, so no other buyer funds the shortfall. The handler spends the stablecoin actually redeemed. A row worth zero reverts the batch.

The collector's share and each buyer's share are floored. Small dust can remain uncredited. The buyer-net amount is the buyer's floored share. The same split applies to every venue: Money on Chain at the initial launch, and Uniswap V3 on a DEX handler.

The collector later withdraws that rBTC through the accumulated-rBTC path. The [address page](/docs/contracts/addresses#roles) lists the fee collector.

## What else you pay

You pay Rootstock gas for a transaction you send. The swapper sends the purchase transaction. A lending venue or a pool can have its own cost. That cost is separate from this purchase-fee weight.

A deposit, a principal withdrawal, a delete, a schedule edit, an rBTC claim, and an interest withdrawal do not apply this purchase-fee weight. A delete requests only principal.

## Read next

- [Contract addresses](/docs/contracts/addresses)
- [Security model](/docs/security/security-model)
- [FAQ](/docs/resources/faq)
