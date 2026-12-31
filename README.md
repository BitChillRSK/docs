# BitChill documentation

Documentation for the BitChill dollar-cost averaging protocol on Rootstock.

**Site**: [docs.bitchill.app](https://docs.bitchill.app)

## About these pages

These pages describe BitChill V2. Its contracts were deployed on Rootstock mainnet on 26 December 2026. Kann Audits and Zealynx Security reviewed this version by hand in 2026. The contract addresses and the audit status are in `docs/contracts/addresses.md` and `docs/security/audits.md`.

Each purchase debits a gross stablecoin amount from a schedule and buys rBTC. On a lending route, the stablecoin actually spent can differ. The purchase fee is taken in rBTC from the swap output. The user receives buyer-net rBTC. The idle route earns no lending yield.

The pages describe the full protocol and what the app opens at launch. At the initial launch, the app supports DOC, USDRIF, and USDT0, each on the idle route (index 0) and the LayerBank route (index 1). DOC is redeemed at Money on Chain. USDRIF and USDT0 are swapped on Uniswap V3. LayerBank is the only lending route at launch. Sovryn and Tropykus are not routes in this protocol.

## Development

### Prerequisites

- Node.js 20+
- npm

### Installation

```bash
npm ci
```

### Local preview

```bash
npm start
```

The local server uses port 3000.

### Build

```bash
npm run build
```

The static site is written to `build`. Do not run the npm deploy script.

## Page map

```text
docs/
├── intro.md
├── getting-started/
├── user-guide/
├── contracts/
├── security/
└── resources/
```

## Links

- Website: [bitchill.app](https://bitchill.app)
- GitHub: [BitChillRSK](https://github.com/BitChillRSK)
- Twitter: [@BitChillApp](https://x.com/BitChillApp)

## License

MIT

## V2 deployment (manual only)

Nothing deploys on push. Dispatch the workflow `Deploy V2 (manual)` from `main` with a full commit SHA on `main` and the mode `check` (build in a temporary worktree) or `start`. It works in `/home/bitchill/v2/docs` with `docker-compose.v2.yaml` and the Compose project `docs-v2`, and uses the GitHub environment `production-v2`. The V2 `.env` keys are in `.env.v2.example`.
