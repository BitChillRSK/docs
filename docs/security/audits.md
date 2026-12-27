---
sidebar_position: 1
---

# Audit status

Two manual reviews cover the V2 contracts. A review is not a guarantee that the contracts are free of defects.

## Kann Audits

Kann Audits' security researchers reviewed the contracts by hand from 16 to 23 November 2026, and reviewed the fixes from 25 November to 1 December 2026. Their report counts no Critical, High or Medium findings, and 6 Low and 30 Informational findings. Of those 36, 22 were fixed and 14 were acknowledged.

The scope was the 17 implementation files under `src/`. The interfaces and the legacy handlers were not in scope. Kann reviewed commit `c53ca0e9` (its 17 files match `a229ea3b`) and the fixes through `8cf01e68`.

## Zealynx Security

Carlos Vendrell Felici of [Zealynx Security](https://zealynx.io) reviewed the contracts by hand on five days between 10 and 16 December 2026. The work also used stateful fuzzing, mutation testing and formal verification. The report is dated 21 December 2026. It counts no Critical, High or Medium findings, one Low finding and four Informational findings. Four findings are fixed and one is acknowledged.

- Two fixes changed the BitChill swapper (L-01 and I-04). After the L-01 fix, a retry inside the protected window still needs an operator.
- Two fixes changed documentation (I-02 and I-03).
- BitChill accepted the risk in I-01: if a listed stablecoin starts to charge the sender an extra fee, idle balances could be short.

### Limits of the Zealynx review

- The scope was the same 17 implementation files, at commit `6e9a92f46c7e86cc07c7d57276c05c7030f21649`. The interfaces, the legacy handlers, external protocols, the deployment scripts and the off-chain services were not in scope. The reviewer read specific swapper changes for L-01 and I-04.
- The reviewer checked the L-01 fix by reading the code, and the I-04 fix with tests and a run on a local fork.
- The review did not verify the production deployment.
- The formal proofs start from one state and use the default compiler profile. They do not cover the build that is deployed, gas costs, or the inclusion of a purchase in time. Some proofs did not finish.
- The deployed release is tag `v2.0.0`. From commit `6e9a92f` to that release, one change touches the 17 files: the reader of the receipt-token balance is now declared `view` in `LendingHandler.sol` and `LayerBankHandler.sol`, with its comment. Outside these files, the release also changed the legacy receipt-balance declarations and the fee-collector address of the deployment.

## Reports

| Report | Reviewer | Covers |
| --- | --- | --- |
| [Zealynx Security, 21 December 2026](https://github.com/BitChillRSK/dca-contracts/blob/69c9fec32a22217a1d17631c3a748685d6afc14f/audits/independent/2026-12-21-Zealynx-Security.pdf) | Zealynx Security | V2 contracts at `6e9a92f` |
| [Kann Audits, 2 December 2026](https://github.com/BitChillRSK/dca-contracts/blob/d518620f925674c9265e13ff266d27431e3cb522/audits/independent/2026-12-02-Kann-Audits.pdf) | Kann Audits | V2 contracts at `c53ca0e9`, fixes through `8cf01e68` |
| [Ivan Fitro, 29 April 2025](https://github.com/BitChillRSK/dca-contracts/blob/d518620f925674c9265e13ff266d27431e3cb522/audits/v1/2025-04-29-Ivan-Fitro.pdf) | Ivan Fitro | The V1 protocol |
| [Ivan Fitro, 2 June 2025](https://github.com/BitChillRSK/dca-contracts/blob/d518620f925674c9265e13ff266d27431e3cb522/audits/v1/2025-06-02-Ivan-Fitro.pdf) | Ivan Fitro | The V1 protocol |

The [audits index](https://github.com/BitChillRSK/dca-contracts/blob/main/audits/README.md) in the contract repository has the scope, BitChill's own automated reviews, the findings of each manual review, and the mapping from the audit issue numbers to the IDs in the Kann Audits report. Each finding in the report ends with BitChill's response.

## Earlier reports

The two 2025 Ivan Fitro reports cover the V1 protocol, not V2. They are not an audit of this version. This page does not say that this version passed those reviews. This page does not say that their findings were addressed in this version.

## Report a vulnerability

When you have a security report, send it in private. Use a direct message to [@BitChillApp](https://x.com/BitChillApp).

For a bug that is not a vulnerability, open an issue on [dca-contracts](https://github.com/BitChillRSK/dca-contracts/issues).
