---
sidebar_position: 8
---

# Capacity controls: acceptance results

The [DEX purchase rules](/docs/user-guide/purchase-limits) apply to USDRIF and USDT0. Before the app opens those two stablecoins for deposits, each acceptance case of the capacity policy needs a test result. This page lists them.

:::info[Results pending]

The final results are not recorded yet. They will be taken from the main branch of each service after the last new tests are merged. Until then, the date, the commits and the counts on this page show as pending.

:::

**Date of these results:** pending.

These are automated tests with a simulated chain and simulated pool prices. They are not a purchase on Rootstock mainnet. They send no transaction.

## Totals

The page lists 24 cases, each with its tests.

| Service | What it does | Commit | Full test suite |
| --- | --- | --- | --- |
| data-api | Decides which schedules are accepted | Pending | Pending |
| swapper-bot (keeper) | Sends the purchases | Pending | Pending |
| bitchill-monitoring | Reads the chain and reports to data-api | Pending | Pending |

The totals are the full test suites of each service, not only the tests on this page. The code of these services is private, so the test names are for reference.

## Reserved weeks and first purchases

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 1 | A change from 7 to 14 days reserves the runs of days 21 and 35, and not those of days 14 and 28. | data-api: "keeps the period-change example of section 3.4" | Pending |
| 2 | A change from 14 to 28 days, or from 28 to 14 days, counts the new runs from the current anchor. | data-api: "releases runs on a change from 14 to 28 days, from the current anchor" | Pending |
|  |  | data-api: "tests a change from 28 to 14 days that adds a run" | Pending |
|  |  | data-api: "takes the current anchor, not the first purchase, on a change from 14 to 28 days" | Pending |
|  |  | data-api: "takes the current anchor, not the first purchase, on a change from 28 to 14 days" | Pending |
| 3 | A first purchase that is left out is placed again, and the run of the next boundary can take it. | data-api: "places a left-out unanchored 14-day schedule again, from the next boundary run" | Pending |
| 4 | The keeper does not send a first purchase on a later UTC day than its run. | swapper-bot: "sends an unanchored row only on the UTC day of its run, before 23:00 UTC" | Pending |
|  |  | swapper-bot: "acceptance: a first purchase on a later UTC day than its run is not sent" | Pending |
| 5 | The keeper stops sending first purchases at 23:00 UTC, and one that is mined after midnight gets its real anchor, frees the planned runs and is tested again, with both results. | swapper-bot: "acceptance: a first purchase after 23:00 UTC of that day is not sent" | Pending |
|  |  | data-api: "tests the actual pattern when a first purchase mines the next day and it passes" | Pending |
|  |  | data-api: "releases the provisional runs and admits the actual pattern when it fits" | Pending |
|  |  | data-api: "waits with its key when the actual pattern does not fit a fresh capacity record" | Pending |

## Accepted, waiting and inactive schedules

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 6 | A paused schedule that increases above capacity and resumes is waiting and is not sent. | data-api: "keeps a paused increase above capacity waiting after unpause" | Pending |
|  |  | swapper-bot: "does not send waiting, inactive or unsupported rows" | Pending |
| 7 | A waiting schedule that becomes able to buy is accepted by the queue check that follows. | data-api: "admits a waiting schedule from the queue pass after it becomes eligible" | Pending |
|  |  | data-api: "keeps a schedule that cannot pay waiting until the queue pass after its deposit" | Pending |
| 8 | A paused schedule with an unsupported period that moves to a supported period becomes inactive, and a resume brings it back. | data-api: "moves a paused unsupported schedule to inactive, then admits it on unpause" | Pending |
| 9 | An inactive schedule comes back through a resume, a deposit, a top-up, a smaller amount or another period, and a resume without funds does not bring it back. | data-api: "recovers an inactive schedule through an unpause" | Pending |
|  |  | data-api: "recovers an inactive schedule through a deposit" | Pending |
|  |  | data-api: "recovers an inactive schedule through a top-up" | Pending |
|  |  | data-api: "recovers an inactive schedule through an amount decrease" | Pending |
|  |  | data-api: "recovers an eligible inactive schedule through a period change" | Pending |
|  |  | data-api: "keeps a lapsed schedule inactive on an unpause without funds" | Pending |
| 10 | A pause or a withdrawal keeps the capacity until the run boundary. | data-api: "holds capacity through a pause and a withdrawal until the run boundary" | Pending |

## Run boundaries and missed purchases

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 11 | At a run boundary, schedules lapse, then make-ups are assigned, then the queue is checked once. | data-api: "lapses, then assigns make-ups, then runs one queue pass" | Pending |
| 12 | The keeper does not start a run before data-api says that the boundary of that run is complete. | swapper-bot: "does not start a run without its completed-boundary marker" | Pending |
|  |  | swapper-bot: "marker missing: DOC is sent, DEX rows are left out, and the alert names the code" | Pending |
| 13 | A 14-day or 28-day purchase is made up when a week has room, is lost when none has room before the next reserved week, and never moves the reserved weeks. | data-api: "assigns an anchored make-up without moving the reserved runs" | Pending |
|  |  | data-api: "keeps an overdue schedule out of a run that has no make-up room" | Pending |
|  |  | data-api: "keeps the reserved runs after the make-up purchase of an anchored schedule" | Pending |
| 14 | An overdue schedule does not join a run unless that run was assigned to it as a make-up. | swapper-bot: "does not send an overdue row that has no assigned make-up run" | Pending |
|  |  | swapper-bot: "acceptance: an overdue row without an assigned make-up run is not sent" | Pending |
|  |  | swapper-bot: "acceptance: an overdue row with an assigned make-up run is sent" | Pending |

## Cost, order and the minimum amount of rBTC

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 15 | A USDT0 group is checked against the largest load that the USDRIF group before it can put on the shared pool. | data-api: "checks a later USDT0 group against the upper-bound USDRIF load" | Pending |
| 16 | An amount that ends in a partly measured step at the end of the pool curve does not pass. | data-api: "fails a partial bucket at the end of the grid" | Pending |
| 17 | A fill that would cost more than the execution level is rejected by the minimum that the keeper signs. | swapper-bot: "takes the larger of the slippage floor and the Y floor" | Pending |
|  |  | swapper-bot: "acceptance: an actual fill below the Y floor, above the slippage floor is rejected by the signed minimum" | Pending |
|  |  | swapper-bot: "acceptance: an actual fill at the Y floor or above is bought" | Pending |
| 18 | Admission, keeper quotes and the batch call use one order: USDRIF LayerBank, USDRIF no lending, USDT0 LayerBank, USDT0 no lending. | data-api: "places a 14-day LayerBank schedule on the first run" | Pending |
|  |  | data-api: "the four launch groups" | Pending |
|  |  | data-api: "matches the bucket-by-bucket reference for every group" | Pending |
|  |  | swapper-bot: "matches the group order vectors that data-api also pins" | Pending |
|  |  | swapper-bot: "acceptance: the four DEX groups are quoted and sent in the published order" | Pending |

## Changes in flight, replay and chain reorganisations

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 19 | Two increases that are not yet final, and that fit one at a time but not together, leave one schedule out. | data-api: "defers the second of two increases that fit only one at a time" | Pending |
|  |  | swapper-bot: "a working-copy defer leaves the row out, records it and alerts, while the others go" | Pending |
| 20 | A pool measurement that arrives late makes data-api replay. | data-api: "takes a record above the cursor without a replay, and a late record with one" | Pending |
| 21 | A replay uses only the stored pool measurements and reads nothing from the chain. | data-api: "replays the same inputs to the same states, including a late capacity record" | Pending |
| 22 | A full replay of the same inputs gives the same states. | data-api: "gives the same states as a full replay of every stored input" | Pending |
|  |  | data-api: "equals a replay in steps, and from a cursor inside a block" | Pending |
| 23 | A chain reorganisation inside the confirmation depth leaves no fact from the replaced blocks, and a deeper one is rolled back. | bitchill-monitoring: "rolls back one block when a running loop meets a one-block reorg" | Pending |
|  |  | bitchill-monitoring: "posts nothing from a branch replaced inside the confirmation depth, with no rollback" | Pending |
|  |  | data-api: "replays in full for a rollback, and continues again after it" | Pending |
|  |  | data-api: "drops the boundary blocks above a rolled-back cursor and keeps the records" | Pending |

## Removed settings

| Case | What it proves | Test | Result taken at |
| --- | --- | --- | --- |
| 24 | The keeper has no fixed size limit and no old price-impact limit in its code, examples, preflight or README. | swapper-bot: "are not named in code, examples, preflight or the README" | Pending |

## Notes on some cases

- Case 11: data-api alone decides the states, the make-up runs and the queue. The keeper sends exactly the rows whose reserved or make-up run is the current one. Cases 12 and 14 test the keeper side.
- The group order is also checked by one shared list of examples that data-api and the keeper both test.
- For the minimum amount of rBTC, the tests use a model of the exchange that rejects a fill below the signed minimum. They do not run the exchange contract.

## Read next

- [DEX purchase rules](/docs/user-guide/purchase-limits)
