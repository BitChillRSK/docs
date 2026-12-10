---
sidebar_position: 1
---

# Audit status

Kann Audits' security researchers reviewed the relaunch contracts by hand from 16 to 23 November 2026, and reviewed the fixes from 25 November to 1 December 2026. Their report counts no Critical, High or Medium findings, and 6 Low and 30 Informational findings. Of those 36, 22 were fixed and 14 were acknowledged.

The scope was the 17 relaunch implementation files under `src/`. The interfaces and the legacy handlers were not in scope. The report is not a guarantee that the contracts are free of defects.

A further audit is planned. The protocol is not deployed before that audit.

## Reports

| Report | Reviewer | Covers |
| --- | --- | --- |
| [Kann Audits, 2 December 2026](https://github.com/BitChillRSK/dca-contracts/blob/d518620f925674c9265e13ff266d27431e3cb522/audits/independent/2026-12-02-Kann-Audits.pdf) | Kann Audits | The relaunch contracts (this protocol version) |
| [Ivan Fitro, 29 April 2025](https://github.com/BitChillRSK/dca-contracts/blob/d518620f925674c9265e13ff266d27431e3cb522/audits/v1/2025-04-29-Ivan-Fitro.pdf) | Ivan Fitro | The V1 protocol |
| [Ivan Fitro, 2 June 2025](https://github.com/BitChillRSK/dca-contracts/blob/d518620f925674c9265e13ff266d27431e3cb522/audits/v1/2025-06-02-Ivan-Fitro.pdf) | Ivan Fitro | The V1 protocol |

The [audits index](https://github.com/BitChillRSK/dca-contracts/blob/main/audits/README.md) in the contract repository has the scope, BitChill's own automated reviews, and the mapping from the audit issue numbers to the IDs in the Kann Audits report. Each finding in the report ends with BitChill's response.

## Earlier reports

The two 2025 Ivan Fitro reports cover the V1 protocol, not the relaunch contracts. They are not an audit of this version. This page does not say that this version passed those reviews. This page does not say that their findings were addressed in this version.

## Before deployment

The initial launch needs the manager, the registry, and the two DOC handlers (idle and LayerBank) on Rootstock mainnet. That deployment waits for the planned further audit. Until then, the address page has no protocol contract address. The USDRIF and USDT0 DEX handlers are in the same contract source. The initial launch does not enable them.

## Report a vulnerability

When you have a security report, send it in private. Use a direct message to [@BitChillApp](https://x.com/BitChillApp).

For a bug that is not a vulnerability, open an issue on [dca-contracts](https://github.com/BitChillRSK/dca-contracts/issues).
