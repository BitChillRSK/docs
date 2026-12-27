---
sidebar_position: 3
---

# Manage a schedule

You manage a schedule with the stablecoin and the decimal schedule id. The app calls a schedule a strategy.

## Actions

| Action | Call | What it changes |
| --- | --- | --- |
| Add principal | `depositToken` | Increases the schedule balance. On a LayerBank route, the call reverts if the lending market does not take exactly the deposit. |
| Change the purchase amount | `setPurchaseAmount` | Sets the next gross purchase |
| Change the cadence | `setPurchasePeriod` | Sets the new whole-day period. The [anchor stays](/docs/getting-started/how-dca-works#cadence), so the schedule can become due at once |
| Pause or resume purchases | `setSchedulePaused` | Blocks or allows purchases for this schedule |
| Withdraw principal | `withdrawToken` | Requests stablecoin principal |
| Delete | `deleteDcaSchedule` | Closes the schedule and requests the remaining principal |

`deleteDcaSchedule` also takes the current index of that id in your list for the token. Read the list, then submit the index that contains the id. A delete moves another id into the freed list slot. Use the id, not an old list position.

## Pause

A schedule pause blocks purchases for that schedule. Only the schedule owner sets it. A deposit pause blocks new schedules and deposits for one token and one route. Only the Safe sets it.

Neither pause blocks an eligible interest top-up, an edit, a withdrawal, a delete, or an rBTC claim. The [protected purchase window](/docs/user-guide/manage-schedules#protected-purchase-window) is separate. Website data never blocks a user exit. You exit by calling the contract from your account. The [pause questions](/docs/resources/faq#pauses) say what each pause does.

## Protected purchase window

A swapper can open a window of five blocks. A window opened in block `N` blocks these calls from block `N` through block `N + 4`:

- a purchase-amount edit
- a cadence edit
- a schedule pause edit
- a delete
- a principal withdrawal
- a principal-and-interest withdrawal
- a bulk interest withdrawal
- a lending-share withdrawal, the fallback call described in [Withdraw lending shares](/docs/contracts/core-contracts#withdraw-lending-shares)

The calls are possible again from block `N + 5`, if no new window has opened. An allowlisted swapper can open a new window as soon as the last one ends. Consecutive windows can therefore keep these calls blocked. The [BitChill Safe](/docs/contracts/addresses#roles) can revoke a swapper.

The window does not block a new schedule, a deposit, an interest top-up, a purchase, or an rBTC claim. A deposit pause can still block a new schedule or a deposit.

## Withdraw and delete

A withdrawal requests principal from the schedule. A delete closes the schedule and requests all that remains. The booked amount is not a guaranteed payout:

- Either call can revert.
- On LayerBank, either call can also succeed and pay less than the booked amount, or pay nothing.
- A successful withdrawal debits the requested amount. A successful delete removes the schedule.

Interest and rBTC have separate claims. A delete does not claim interest. It does not claim accumulated rBTC.

These calls stay available for USDRIF and USDT0 schedules, which the app does not open at launch. The same route and window conditions apply.

The deleted-schedule event reports the amount the handler paid.

## Several schedules

You can hold more than one schedule for the same stablecoin, up to the owner cap. Each schedule has its own balance, purchase amount, cadence, anchor, pause flag, and route. rBTC from schedules on the same token and route is stored together in that handler.

## Read next

- [Claim rBTC](/docs/user-guide/withdraw-rbtc)
- [Lending and idle balances](/docs/user-guide/earning-yield)
- [FAQ](/docs/resources/faq)
