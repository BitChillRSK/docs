---
sidebar_position: 8
---

# Capacity controls: acceptance results

The [DEX purchase rules](/docs/user-guide/purchase-limits) apply to USDRIF and USDT0. Before the app opens those two stablecoins for deposits, each acceptance case of the capacity policy needs a test result. This page lists them.

**Date of these results:** 31 December 2026.

These are automated tests with a simulated chain and simulated pool prices. They are not a purchase on Rootstock mainnet. They send no transaction.

## Totals

All 24 cases have a passing test. Some of those tests are new and are not merged yet. The table marks them.

| Service | What it does | Deployed code | With the new tests |
| --- | --- | --- | --- |
| data-api | Decides which schedules are accepted | 1,498 passed at `a45dec9` | 1,504 passed at `4a88cbf` |
| swapper-bot (keeper) | Sends the purchases | 1,528 passed at `ddd741e` | 1,537 passed at `1cbd5dc` |
| bitchill-monitoring | Reads the chain and reports to data-api | 2,420 passed, 11 skipped at `0a2fd31` | 2,422 passed, 11 skipped at `ce89e5d` |

The totals are the full test suites of each service, not only the tests on this page. No test on this page is skipped. The new commits change tests only. The code of these services is private, so the test names are for reference.

## Reserved weeks and first purchases

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 1 | A change from 7 to 14 days reserves the runs of days 21 and 35, and not those of days 14 and 28. | data-api: "keeps the period-change example of section 3.4" | `a45dec9` |
| 2 | A change from 14 to 28 days, or from 28 to 14 days, counts the new runs from the current anchor. | data-api: "releases runs on a change from 14 to 28 days, from the current anchor" | `a45dec9` |
|  |  | data-api: "tests a change from 28 to 14 days that adds a run" | `a45dec9` |
|  |  | data-api: "takes the current anchor, not the first purchase, on a change from 14 to 28 days" | `4a88cbf`, pending merge of data-api PR #71 |
|  |  | data-api: "takes the current anchor, not the first purchase, on a change from 28 to 14 days" | `4a88cbf`, pending merge of data-api PR #71 |
| 3 | A first purchase that is left out is placed again, and the run of the next boundary can take it. | data-api: "places a left-out unanchored 14-day schedule again, from the next boundary run" | `a45dec9` |
| 4 | The keeper does not send a first purchase on a later UTC day than its run. | swapper-bot: "sends an unanchored row only on the UTC day of its run, before 23:00 UTC" | `ddd741e` |
|  |  | swapper-bot: "acceptance: a first purchase on a later UTC day than its run is not sent" | `1cbd5dc`, pending merge of swapper-bot PR #82 |
| 5 | The keeper stops sending first purchases at 23:00 UTC, and one that is mined after midnight gets its real anchor, frees the planned runs and is tested again, with both results. | swapper-bot: "acceptance: a first purchase after 23:00 UTC of that day is not sent" | `1cbd5dc`, pending merge of swapper-bot PR #82 |
|  |  | data-api: "tests the actual pattern when a first purchase mines the next day and it passes" | `a45dec9` |
|  |  | data-api: "releases the provisional runs and admits the actual pattern when it fits" | `4a88cbf`, pending merge of data-api PR #71 |
|  |  | data-api: "waits with its key when the actual pattern does not fit a fresh capacity record" | `4a88cbf`, pending merge of data-api PR #71 |

## Accepted, waiting and inactive schedules

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 6 | A paused schedule that increases above capacity and resumes is waiting and is not sent. | data-api: "keeps a paused increase above capacity waiting after unpause" | `a45dec9` |
|  |  | swapper-bot: "does not send waiting, inactive or unsupported rows" | `ddd741e` |
| 7 | A waiting schedule that becomes able to buy is accepted by the queue check that follows. | data-api: "admits a waiting schedule from the queue pass after it becomes eligible" | `a45dec9` |
|  |  | data-api: "keeps a schedule that cannot pay waiting until the queue pass after its deposit" | `4a88cbf`, pending merge of data-api PR #71 |
| 8 | A paused schedule that moves to a supported period becomes inactive, and a resume brings it back. | data-api: "moves a paused unsupported schedule to inactive, then admits it on unpause" | `a45dec9` |
| 9 | An inactive schedule comes back through a resume, a deposit, a top-up, a smaller amount or another period, and a resume without funds does not bring it back. | data-api: "recovers an inactive schedule through an unpause" | `a45dec9` |
|  |  | data-api: "recovers an inactive schedule through a deposit" | `a45dec9` |
|  |  | data-api: "recovers an inactive schedule through a top-up" | `a45dec9` |
|  |  | data-api: "recovers an inactive schedule through an amount decrease" | `a45dec9` |
|  |  | data-api: "recovers an eligible inactive schedule through a period change" | `a45dec9` |
|  |  | data-api: "keeps a lapsed schedule inactive on an unpause without funds" | `a45dec9` |
| 10 | A pause or a withdrawal keeps the capacity until the run boundary. | data-api: "holds capacity through a pause and a withdrawal until the run boundary" | `a45dec9` |

## Run boundaries and missed purchases

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 11 | At a run boundary, schedules lapse, then make-ups are assigned, then the queue is checked once. | data-api: "lapses, then assigns make-ups, then runs one queue pass" | `a45dec9` |
| 12 | The keeper does not start a run before data-api says that the boundary of that run is complete. | swapper-bot: "does not start a run without its completed-boundary marker" | `ddd741e` |
|  |  | swapper-bot: "marker missing: DOC is sent, DEX rows are left out, and the alert names the code" | `ddd741e` |
| 13 | A 14-day or 28-day purchase is made up when a week has room, is lost when none has room before the next reserved week, and never moves the reserved weeks. | data-api: "assigns an anchored make-up without moving the reserved runs" | `a45dec9` |
|  |  | data-api: "keeps an overdue schedule out of a run that has no make-up room" | `a45dec9` |
|  |  | data-api: "keeps the reserved runs after the make-up purchase of an anchored schedule" | `4a88cbf`, pending merge of data-api PR #71 |
| 14 | An overdue schedule does not join a run unless that run was assigned to it as a make-up. | swapper-bot: "does not send an overdue row that has no assigned make-up run" | `ddd741e` |
|  |  | swapper-bot: "acceptance: an overdue row without an assigned make-up run is not sent" | `1cbd5dc`, pending merge of swapper-bot PR #82 |
|  |  | swapper-bot: "acceptance: an overdue row with an assigned make-up run is sent" | `1cbd5dc`, pending merge of swapper-bot PR #82 |

## Cost, order and the minimum amount of rBTC

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 15 | A USDT0 group is checked against the largest load that the USDRIF group before it can put on the shared pool. | data-api: "checks a later USDT0 group against the upper-bound USDRIF load" | `a45dec9` |
| 16 | An amount that ends in a partly measured step at the end of the pool curve does not pass. | data-api: "fails a partial bucket at the end of the grid" | `a45dec9` |
| 17 | A fill that would cost more than the execution level is rejected by the minimum that the keeper signs. | swapper-bot: "takes the larger of the slippage floor and the Y floor" | `ddd741e` |
|  |  | swapper-bot: "acceptance: an actual fill below the Y floor, above the slippage floor is rejected by the signed minimum" | `1cbd5dc`, pending merge of swapper-bot PR #82 |
|  |  | swapper-bot: "acceptance: an actual fill at the Y floor or above is bought" | `1cbd5dc`, pending merge of swapper-bot PR #82 |
| 18 | Admission, keeper quotes and the batch call use one order: USDRIF LayerBank, USDRIF no lending, USDT0 LayerBank, USDT0 no lending. | data-api: "places a 14-day LayerBank schedule on the first run" | `a45dec9` |
|  |  | swapper-bot: "matches the group order vectors that data-api also pins" | `ddd741e` |
|  |  | swapper-bot: "acceptance: the four DEX groups are quoted and sent in the published order" | `1cbd5dc`, pending merge of swapper-bot PR #82 |

## Changes in flight, replay and chain reorganisations

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 19 | Two increases that are not yet final, and that fit one at a time but not together, leave one schedule out. | data-api: "defers the second of two increases that fit only one at a time" | `a45dec9` |
|  |  | swapper-bot: "a working-copy defer leaves the row out, records it and alerts, while the others go" | `ddd741e` |
| 20 | A pool measurement that arrives late makes data-api replay. | data-api: "takes a record above the cursor without a replay, and a late record with one" | `a45dec9` |
| 21 | A replay uses only the stored pool measurements and reads nothing from the chain. | data-api: "replays the same inputs to the same states, including a late capacity record" | `a45dec9` |
| 22 | A full replay of the same inputs gives the same states. | data-api: "gives the same states as a full replay of every stored input" | `a45dec9` |
|  |  | data-api: "equals a replay in steps, and from a cursor inside a block" | `a45dec9` |
| 23 | A chain reorganisation inside the confirmation depth leaves no fact from the replaced blocks. | bitchill-monitoring: "rolls back one block when a running loop meets a one-block reorg" | `0a2fd31` |
|  |  | bitchill-monitoring: "posts nothing from a branch replaced inside the confirmation depth, with no rollback" | `ce89e5d`, pending merge of bitchill-monitoring PR #117 |
|  |  | data-api: "replays in full for a rollback, and continues again after it" | `a45dec9` |
|  |  | data-api: "drops the boundary blocks above a rolled-back cursor and keeps the records" | `a45dec9` |

## Removed settings

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 24 | The keeper has no fixed size limit and no old price-impact limit in its code, examples, preflight or README. | swapper-bot: "are not named in code, examples, preflight or the README" | `1cbd5dc`, pending merge of swapper-bot PR #82 |

## Notes on some cases

- The keeper has no admission rules of its own. data-api alone decides the states, the make-up runs and the queue, and the keeper reads the result. So the run-boundary case has no second implementation to compare.
- The group order is also checked by one shared list of examples that data-api and the keeper both test.
- For the minimum amount of rBTC, the tests use a model of the exchange that rejects a fill below the signed minimum. They do not run the exchange contract.

## Read next

- [DEX purchase rules](/docs/user-guide/purchase-limits)
