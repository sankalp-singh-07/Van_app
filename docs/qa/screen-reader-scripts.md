# Screen-reader scripts

P25 · one script per core task, run manually with **VoiceOver** (iOS) and
**TalkBack** (Android) before every release. `test/a11y_test.dart` scans every
screen automatically on every commit; it cannot tell you whether a label makes
sense, whether the focus order matches the reading order, or whether a task is
completable without sight. That is what these are for.

## How to run them

- **Do not look at the screen.** Turn it off if you can (VoiceOver: triple-click
  the side button for screen curtain; TalkBack: the "Dark screen" shortcut).
  A script run while glancing at the layout proves nothing.
- **Use the real gestures.** Swipe right to advance focus, double-tap to
  activate, two-finger swipe up to read from the top. Do not use the keyboard
  or an inspector.
- **Hand it to someone who has not seen the screen.** Every criterion below is
  written as something they either can or cannot do. If they need a hint, the
  step failed.
- Record the build number, the OS version, and one line per step: pass, or what
  was heard instead.

## The bar

A step passes only if all four hold:

1. Every focus stop says **what it is** and **what it will do**.
2. Nothing is reachable that does nothing, and nothing that does something is
   unreachable.
3. Focus order follows the visual reading order, and never jumps backwards.
4. State changes are announced. Silence after an action is a failure even if
   the action worked.

---

## S1 · Cold open to the reveal (first launch)

The arc the whole product is built around, done blind.

| # | Step | Expected |
| --- | --- | --- |
| 1 | Launch the app | First focus lands on the heading, not on the button. VoiceOver reads the cold open's promise before offering "Set up my van". |
| 2 | Swipe to the primary action, double-tap | Announces `Set up my van, button`. Activating moves to step 1 and announces `Step 1 of 4. Which van?` |
| 3 | Swipe through the van list | Each row reads `<make> <model>, <trim>. n of m`. The position is what tells you the search narrowed anything. |
| 4 | Type into the search field | Field announces `Search vans by make or model`. After typing, the list count in each row has changed — swipe back to a row and confirm. |
| 5 | Pick a van, find Continue | Before picking: `Continue, dimmed, button. Choose a van first`. After picking: enabled, no hint. |
| 6 | Step 2, sliders | Each slider announces its own name (`Fresh water capacity`) and its value *with a unit* (`100 litres`), not a bare number. Adjusting with swipe-up/down changes the value by one step and re-announces. |
| 7 | Step 3, crew | The dog control announces as a **switch**, not as a radio button, and says `on`/`off`. The adult/child counts are steppers with names. |
| 8 | Step 4, location | The primer is read in full before the two actions. `Not now` is reachable and does not sound like an error. |
| 9 | Summary | Announces `Review your answers. Check this over.` Each row reads `<field>: <value>` with hint `Edit`, and double-tapping goes to that step. |
| 10 | Finish | The reveal is announced as a single result — `Autonomy 3 days 4 hours` — **once**, not per animated frame. |
| 11 | After the reveal | The four gauges each read `<resource>, <n> days, <confidence>` — e.g. `Fresh water, 3 days, estimated from your setup`. |

**Fails if:** the count-up is announced repeatedly; any slider is unnamed; the
reveal has to be watched to be understood.

---

## S2 · Quick log (the task done most often, and usually one-handed)

| # | Step | Expected |
| --- | --- | --- |
| 1 | From home, find the log action | Announces `Log, button` and its purpose. Reachable within four swipes from the top of home. |
| 2 | Open it | Focus moves **into** the sheet and the sheet is announced. Everything behind it is out of the swipe order. |
| 3 | Pick a resource | Options announce as a mutually exclusive group: `Fresh water, selected, 1 of 5`. |
| 4 | Enter an amount | The field is named with its unit. Increment/decrement controls are named, not `button, button`. |
| 5 | Save | Announces the result — what was logged, and the new autonomy. |
| 6 | Undo | The undo affordance is announced when it appears, is reachable, and states its window. Dismissing it is not the only way to leave. |
| 7 | Back on home | The hero number's new value is announced once. |

**Fails if:** the sheet does not trap focus; undo is only discoverable visually;
saving is silent.

---

## S3 · The map and finding a stop

The hardest screen, and the one an automated scan cannot cover — the map itself
is a platform view.

| # | Step | Expected |
| --- | --- | --- |
| 1 | Open the map tab | Announces the tab as `Map, selected, 3 of 4`. Focus lands on the filter bar or the list, **never inside the map canvas**. |
| 2 | Swipe past the map | The map surface is a single focus stop that states what it shows and how many stops are on it — not an unlabelled region, and not hundreds of individual pins. |
| 3 | The nearest panel | Reads the nearest stop: name, type, distance, detour cost, and whether it is open. |
| 4 | The list | Each row is one stop with the same facts in the same order. Position (`3 of 12`) is spoken. |
| 5 | Filters | Each filter announces as a toggle with its state. Changing one announces the new result count. |
| 6 | Open a stop | Detail screen is announced by name. Facts are read as label-value pairs, not as a table of orphaned numbers. |
| 7 | Directions | Announces where it will take you and that it leaves the app. |
| 8 | Offline | With the network off, the offline state is *spoken* — the pill is not a visual-only signal — and the cached region is still navigable. |

**Fails if:** the map is an unlabelled region; the result count is only visible;
any stop is reachable only by tapping the canvas.

---

## S4 · Degraded and locked states

State Rules 1–4, heard rather than seen.

| # | Step | Expected |
| --- | --- | --- |
| 1 | Turn off the network, open home | The offline pill is announced as `Offline` plus what is still cached. It is not announced as an error, and there is no alert to dismiss. |
| 2 | Force a forecast failure | The inline error card is announced as a live region, and says what is unavailable **and what is being used instead**. The hero number is still reachable and still spoken. |
| 3 | Let the subscription lapse | The locked state announces what is still available and when the number was last updated. The last known good number is still reachable. |
| 4 | Learning state | A gauge whose rate is estimated says `estimated from your setup`; a measured one says `measured from your logs`. The dashed ring is never the only difference. |

**Fails if:** any degraded state blocks access to the last known good number, or
is conveyed only by a dash, a colour, or a dimmed opacity.

---

## Recording results

Append to this file, newest first:

| Date | Build | Platform | Script | Result |
| --- | --- | --- | --- | --- |
| — | — | — | — | not yet run against a release build |
