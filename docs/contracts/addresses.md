---
sidebar_position: 3
---

# Contract addresses

The BitChill V2 contracts are deployed on Rootstock mainnet. The deployment was made on 26 December 2026. All eight contracts have a full-match source verification on Blockscout.

## Deployment

| Item | Value |
| --- | --- |
| Deployment ID | `rsk-mainnet-v2` |
| Release | tag `v2.0.0`, commit `f2e3882fbbf49d97bff8d5ebb63932816c81dbe2` |
| Chain ID | 30 (Rootstock mainnet) |
| Deployment block | 9529462 (`OperationsAdmin` creation) |

This protocol has no deployment on Rootstock testnet (chain ID 31).

## BitChill V2 contracts

| Contract | Address |
| --- | --- |
| `OperationsAdmin` | [`0xC5DDbC3Ad1d7F4bfb86464d9041437Eb24CbbCeA`](https://rootstock.blockscout.com/address/0xC5DDbC3Ad1d7F4bfb86464d9041437Eb24CbbCeA) |
| `DcaManager` | [`0xDCA2e2c8545D0f6943597339a7631272C3F45886`](https://rootstock.blockscout.com/address/0xDCA2e2c8545D0f6943597339a7631272C3F45886) |
| DOC idle (`IdleDocHandlerMoc`) | [`0xA7d938CAa23e95f1f21d36E6020C043D50a88F3B`](https://rootstock.blockscout.com/address/0xA7d938CAa23e95f1f21d36E6020C043D50a88F3B) |
| DOC LayerBank (`LayerBankDocHandlerMoc`) | [`0x9FC9067Dd1fE1ea6c6C821168cA74e908DB21025`](https://rootstock.blockscout.com/address/0x9FC9067Dd1fE1ea6c6C821168cA74e908DB21025) |
| USDRIF idle (`IdleHandlerDex`) | [`0x931218e5c55Ea74b3641c635cE23124de930f8cD`](https://rootstock.blockscout.com/address/0x931218e5c55Ea74b3641c635cE23124de930f8cD) |
| USDRIF LayerBank (`LayerBankHandlerDex`) | [`0x7734bC3Bd1B231F53a59A664e14c0621C43Da4a3`](https://rootstock.blockscout.com/address/0x7734bC3Bd1B231F53a59A664e14c0621C43Da4a3) |
| USDT0 idle (`IdleHandlerDex`) | [`0x820d123e90d8F2DF80F6587721AD753952Fd941a`](https://rootstock.blockscout.com/address/0x820d123e90d8F2DF80F6587721AD753952Fd941a) |
| USDT0 LayerBank (`LayerBankHandlerDex`) | [`0x22C88E7d8d503A2F40C6Af29175e5587690F47e9`](https://rootstock.blockscout.com/address/0x22C88E7d8d503A2F40C6Af29175e5587690F47e9) |

## Handlers that the app uses at launch

All six handlers are deployed and assigned in `OperationsAdmin`. At launch, the app and the BitChill swapper use only the two DOC handlers: DOC idle and DOC LayerBank. The app shows USDRIF and USDT0 as "Coming soon", and it does not accept new strategies or deposits in them.

## Roles

| Role | Address |
| --- | --- |
| Owner (BitChill Safe, 2-of-3) | `0xdeAbdc410aB7B0f1Da830A6b355B5b938208315f` |
| Fee collector | `0x4f62b4De416da22f50da3Ad2d2f3a08746A4513B` |
| Keeper (initial swapper) | `0x12a4D6aBe86Ba2aa12384A40Cf65cf3c3c7D1464` |
| Deployer (no owner role after handoff) | `0xD933a9E633dC5741AfC0e7aA0F3E8123c27486B8` |

The Safe owns all eight contracts.

## Rootstock tokens

A token address in this table is an existing Rootstock token. It is not a BitChill contract. The three LayerBank receipts belong to the three LayerBank handlers.

| Token | Address |
| --- | --- |
| DOC | `0xe700691dA7b9851F2F35f8b8182c69c53CcaD9Db` |
| USDRIF | `0x3A15461d8aE0F0Fb5Fa2629e9DA7D66A794a6e37` |
| USDT0 | `0x779Ded0c9e1022225f8E0630b35a9b54bE713736` |
| LayerBank DOC receipt (lRooDOC) | `0x3F04280C66314b78E9712A41BF8C1A214460cAa2` |
| LayerBank USDRIF receipt | `0xc96fBD12bE56Dd565b258d243344bCf792A51128` |
| LayerBank USDT0 receipt | `0x6bE7d4cfCe825b106aa88F6916A412c5af230Ec0` |

USDT0 has 6 decimals. DOC and USDRIF have 18 decimals.

## Route index

| Index | Meaning |
| --- | --- |
| 0 | Idle. This route earns no lending yield. |
| 1 | LayerBank, registered as a lending route |
| 2 | Unused. Not registered. The protocol does not reuse it for another venue. |

The registry has all six pairs: DOC, USDRIF, and USDT0, each on idle and LayerBank. The app uses the two DOC pairs at launch. Sovryn and Tropykus are not routes in this protocol. See [Initial launch](/docs/getting-started/supported-assets#initial-launch-doc-only) and [Not at launch](/docs/getting-started/supported-assets#not-at-launch).

An integration can read the handler of a pair with `getHandler(token, routeIndex)` on `OperationsAdmin`.

## Read next

- [Integration notes](/docs/contracts/integration)
- [Supported tokens and routes](/docs/getting-started/supported-assets)
