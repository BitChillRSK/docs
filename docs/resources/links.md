---
sidebar_position: 3
---

# Links and resources

## BitChill

| Resource | URL |
| --- | --- |
| Website | [bitchill.app](https://bitchill.app) |
| Documentation | [docs.bitchill.app](https://docs.bitchill.app) |
| Twitter | [@BitChillApp](https://x.com/BitChillApp) |
| GitHub | [BitChillRSK](https://github.com/BitChillRSK) |

The app link in the site header is not a deployment of the contracts in these pages. Those contracts are not deployed.

| Repository | What it contains |
| --- | --- |
| [dca-contracts](https://github.com/BitChillRSK/dca-contracts) | Solidity contracts |
| [docs](https://github.com/BitChillRSK/docs) | This documentation site |

The audit status is on the [audit page](/docs/security/audits). The reports are in the contract repository:

| Report | Covers |
| --- | --- |
| [Kann Audits, 2 December 2026](https://github.com/BitChillRSK/dca-contracts/blob/d518620f925674c9265e13ff266d27431e3cb522/audits/independent/2026-12-02-Kann-Audits.pdf) | The relaunch contracts |
| [Ivan Fitro, 29 April 2025](https://github.com/BitChillRSK/dca-contracts/blob/d518620f925674c9265e13ff266d27431e3cb522/audits/v1/2025-04-29-Ivan-Fitro.pdf) | The V1 protocol |
| [Ivan Fitro, 2 June 2025](https://github.com/BitChillRSK/dca-contracts/blob/d518620f925674c9265e13ff266d27431e3cb522/audits/v1/2025-06-02-Ivan-Fitro.pdf) | The V1 protocol |

## Rootstock

| Resource | URL |
| --- | --- |
| Website | [rootstock.io](https://rootstock.io/) |
| Developer docs | [dev.rootstock.io](https://dev.rootstock.io/) |
| Block explorer | [rootstock.blockscout.com](https://rootstock.blockscout.com/) |
| PowPeg | [powpeg.rootstock.io](https://powpeg.rootstock.io/) |
| Testnet faucet | [faucet.rootstock.io](https://faucet.rootstock.io/) |

| Network | RPC |
| --- | --- |
| Mainnet, chain ID 30 | `https://public-node.rsk.co` |
| Testnet, chain ID 31 | `https://public-node.testnet.rsk.co` |

A PowPeg transfer is not a cost-free 1:1 conversion. Backing and an exchange price are different facts.

## Venues named by this protocol

| Venue | Role here |
| --- | --- |
| Money on Chain | DOC purchases, and the DOC stablecoin. [moneyonchain.com](https://moneyonchain.com/) |
| RIF on Chain | USDRIF. [rif.moneyonchain.com](https://rif.moneyonchain.com/) |
| Uniswap | USDRIF and USDT0 purchases through the DEX handlers. The initial launch does not enable them. [uniswap.org](https://uniswap.org/) |
| LayerBank | Lending route. DOC at the initial launch. [app.layerbank.finance](https://app.layerbank.finance/bank?chain=rootstock&network=rootstock) |

The initial launch supports DOC only, on idle and LayerBank. Sovryn and Tropykus are not venues in this protocol. The idle route is not a lending venue.

## Wallets

| Wallet | Site |
| --- | --- |
| Rabby | [rabby.io](https://rabby.io/) |
| MetaMask | [metamask.io](https://metamask.io/) |
| Defiant | [defiantapp.tech](https://defiantapp.tech/) |
| Ledger | [ledger.com](https://www.ledger.com/) |

You can add chain ID 30 from [Chainlist](https://chainlist.org/?search=rootstock) or with these values:

```text
Network: Rootstock Mainnet
RPC: https://public-node.rsk.co
Chain ID: 30
Symbol: RBTC
Explorer: https://rootstock.blockscout.com
```

## Contract addresses

The protocol contracts are not deployed. The only token addresses in this documentation are existing Rootstock tokens on the [address page](/docs/contracts/addresses).
