---
sidebar_position: 8
---

# Capacity controls: acceptance results

The [DEX purchase rules](/docs/user-guide/purchase-limits) apply to USDRIF and USDT0. Before the app opens those two stablecoins for deposits, each acceptance case of the capacity policy needs a test result. This page lists them.

**Date of these results:** 31 December 2026 (UTC).

These are automated tests with a simulated chain and simulated pool prices. They are not a purchase on Rootstock mainnet. They send no transaction.

## Totals

All 24 cases have a passing test.

| Service | What it does | Commit | Full test suite |
| --- | --- | --- | --- |
| data-api | Decides which schedules are accepted | `2723f99` | 1,515 passed, 0 failed, 0 skipped |
| swapper-bot (keeper) | Sends the purchases | `53a0819` | 1,568 passed, 0 failed, 0 skipped |
| bitchill-monitoring | Reads the chain and reports to data-api | `91d1dc4` | 2,514 passed, 0 failed, 11 skipped |

The totals are the full test suites of each service, not only the tests on this page. The code of these services is private, so the test names are for reference.

## Reserved weeks and first purchases

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 1 | A change from 7 to 14 days reserves the runs of days 21 and 35, and not those of days 14 and 28. | data-api: "keeps the period-change example of section 3.4" | `2723f99` |
| 2 | A change from 14 to 28 days, or from 28 to 14 days, counts the new runs from the current anchor. | data-api: "releases runs on a change from 14 to 28 days, from the current anchor" | `2723f99` |
|  |  | data-api: "tests a change from 28 to 14 days that adds a run" | `2723f99` |
|  |  | data-api: "takes the current anchor, not the first purchase, on a change from 14 to 28 days" | `2723f99` |
|  |  | data-api: "takes the current anchor, not the first purchase, on a change from 28 to 14 days" | `2723f99` |
| 3 | A first purchase that is left out is placed again, and the run of the next boundary can take it. | data-api: "places a left-out unanchored 14-day schedule again, from the next boundary run" | `2723f99` |
| 4 | The keeper does not send a first purchase on a later UTC day than its run. | swapper-bot: "sends an unanchored row only on the UTC day of its run, before 23:00 UTC" | `53a0819` |
|  |  | swapper-bot: "acceptance: a first purchase on a later UTC day than its run is not sent" | `53a0819` |
| 5 | The keeper stops sending first purchases at 23:00 UTC, and one that is mined after midnight gets its real anchor, frees the planned runs and is tested again, with both results. | swapper-bot: "acceptance: a first purchase after 23:00 UTC of that day is not sent" | `53a0819` |
|  |  | data-api: "tests the actual pattern when a first purchase mines the next day and it passes" | `2723f99` |
|  |  | data-api: "releases the provisional runs and admits the actual pattern when it fits" | `2723f99` |
|  |  | data-api: "waits with its key when the actual pattern does not fit a fresh capacity record" | `2723f99` |

## Accepted, waiting and inactive schedules

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 6 | A paused schedule that increases above capacity and resumes is waiting and is not sent. | data-api: "keeps a paused increase above capacity waiting after unpause" | `2723f99` |
|  |  | swapper-bot: "does not send waiting, inactive or unsupported rows" | `53a0819` |
| 7 | A waiting schedule that becomes able to buy is accepted by the queue check that follows. | data-api: "admits a waiting schedule from the queue pass after it becomes eligible" | `2723f99` |
|  |  | data-api: "keeps a schedule that cannot pay waiting until the queue pass after its deposit" | `2723f99` |
| 8 | A paused schedule with an unsupported period that moves to a supported period becomes inactive, and a resume brings it back. | data-api: "moves a paused unsupported schedule to inactive, then admits it on unpause" | `2723f99` |
| 9 | An inactive schedule comes back through a resume, a deposit, a top-up, a smaller amount or another period, and a resume without funds does not bring it back. | data-api: "recovers an inactive schedule through an unpause" | `2723f99` |
|  |  | data-api: "recovers an inactive schedule through a deposit" | `2723f99` |
|  |  | data-api: "recovers an inactive schedule through a top-up" | `2723f99` |
|  |  | data-api: "recovers an inactive schedule through an amount decrease" | `2723f99` |
|  |  | data-api: "recovers an eligible inactive schedule through a period change" | `2723f99` |
|  |  | data-api: "keeps a lapsed schedule inactive on an unpause without funds" | `2723f99` |
| 10 | A pause or a withdrawal keeps the capacity until the run boundary. | data-api: "holds capacity through a pause and a withdrawal until the run boundary" | `2723f99` |

## Run boundaries and missed purchases

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 11 | At a run boundary, schedules lapse, then make-ups are assigned, then the queue is checked once. | data-api: "lapses, then assigns make-ups, then runs one queue pass" | `2723f99` |
| 12 | The keeper does not start a run before data-api says that the boundary of that run is complete. | swapper-bot: "does not start a run without its completed-boundary marker" | `53a0819` |
|  |  | swapper-bot: "marker missing: DOC is sent, DEX rows are left out, and the alert names the code" | `53a0819` |
| 13 | A 14-day or 28-day purchase is made up when a week has room, is lost when none has room before the next reserved week, and never moves the reserved weeks. | data-api: "assigns an anchored make-up without moving the reserved runs" | `2723f99` |
|  |  | data-api: "keeps an overdue schedule out of a run that has no make-up room" | `2723f99` |
|  |  | data-api: "keeps the reserved runs after the make-up purchase of an anchored schedule" | `2723f99` |
| 14 | An overdue schedule does not join a run unless that run was assigned to it as a make-up. | swapper-bot: "does not send an overdue row that has no assigned make-up run" | `53a0819` |
|  |  | swapper-bot: "acceptance: an overdue row without an assigned make-up run is not sent" | `53a0819` |
|  |  | swapper-bot: "acceptance: an overdue row with an assigned make-up run is sent" | `53a0819` |

## Cost, order and the minimum amount of rBTC

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 15 | A USDT0 group is checked against the largest load that the USDRIF group before it can put on the shared pool. | data-api: "checks a later USDT0 group against the upper-bound USDRIF load" | `2723f99` |
| 16 | An amount that ends in a partly measured step at the end of the pool curve does not pass. | data-api: "fails a partial bucket at the end of the grid" | `2723f99` |
| 17 | A fill that would cost more than the execution level is rejected by the minimum that the keeper signs. | swapper-bot: "takes the larger of the slippage floor and the Y floor" | `53a0819` |
|  |  | swapper-bot: "acceptance: an actual fill below the Y floor, above the slippage floor is rejected by the signed minimum" | `53a0819` |
|  |  | swapper-bot: "acceptance: an actual fill at the Y floor or above is bought" | `53a0819` |
| 18 | Admission, keeper quotes and the batch call use one order: USDRIF LayerBank, USDRIF no lending, USDT0 LayerBank, USDT0 no lending. | data-api: "places a 14-day LayerBank schedule on the first run" | `2723f99` |
|  |  | data-api: "the four launch groups" | `2723f99` |
|  |  | data-api: "matches the bucket-by-bucket reference for every group" | `2723f99` |
|  |  | swapper-bot: "matches the group order vectors that data-api also pins" | `53a0819` |
|  |  | swapper-bot: "acceptance: the four DEX groups are quoted and sent in the published order" | `53a0819` |

## Changes in flight, replay and chain reorganisations

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 19 | Two increases that are not yet final, and that fit one at a time but not together, leave one schedule out. | data-api: "defers the second of two increases that fit only one at a time" | `2723f99` |
|  |  | swapper-bot: "a working-copy defer leaves the row out, records it and alerts, while the others go" | `53a0819` |
| 20 | A pool measurement that arrives late makes data-api replay. | data-api: "takes a record above the cursor without a replay, and a late record with one" | `2723f99` |
| 21 | A replay uses only the stored pool measurements and reads nothing from the chain. | data-api: "replays the same inputs to the same states, including a late capacity record" | `2723f99` |
| 22 | A full replay of the same inputs gives the same states. | data-api: "gives the same states as a full replay of every stored input" | `2723f99` |
|  |  | data-api: "equals a replay in steps, and from a cursor inside a block" | `2723f99` |
| 23 | A chain reorganisation inside the confirmation depth leaves no fact from the replaced blocks, and a deeper one is rolled back. | bitchill-monitoring: "rolls back one block when a running loop meets a one-block reorg" | `91d1dc4` |
|  |  | bitchill-monitoring: "posts nothing from a branch replaced inside the confirmation depth, with no rollback" | `91d1dc4` |
|  |  | data-api: "replays in full for a rollback, and continues again after it" | `2723f99` |
|  |  | data-api: "drops the boundary blocks above a rolled-back cursor and keeps the records" | `2723f99` |

## Removed settings

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 24 | The keeper has no fixed size limit and no old price-impact limit in its code, examples, preflight or README. | swapper-bot: "are not named in code, examples, preflight or the README" | `53a0819` |

## Notes on some cases

- Case 11: data-api alone decides the states, the make-up runs and the queue. The keeper sends a row only when it is accepted and its reserved or make-up run is the current one. A first purchase has one more limit: it is sent only on the UTC day of its run and before 23:00 UTC, so a reserved first purchase can still be left out. Cases 4, 5, 6, 12 and 14 test the keeper side.
- Case 13: the tests use a 14-day purchase as the example. In the test of a run with no make-up room, a 28-day schedule takes the room. None of the three tests misses a 28-day purchase.
- The group order is also checked by one shared list of examples that data-api and the keeper both test.
- For the minimum amount of rBTC, the tests use a model of the exchange that rejects a fill below the signed minimum. They do not run the exchange contract.

## Read next

- [DEX purchase rules](/docs/user-guide/purchase-limits)
