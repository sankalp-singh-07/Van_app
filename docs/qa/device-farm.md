# Device farm

P28 · "Device farm run on the top 10 devices by projected user share before
every release."

CI runs one emulator — API 26, `pixel_2`, x86_64 — because it is the slowest
thing that can run on every pull request. That catches performance regressions.
It does not catch the things that only real hardware has: manufacturer skins,
notch and cutout geometry, aggressive background-process killers, and GPU
drivers that disagree with Skia.

## The device list

Ranked by projected share for a European van-life audience — which skews older
and cheaper than a general consumer app, and much more towards Android outside
the UK.

| # | Device | OS | Why it is on the list |
| --- | --- | --- | --- |
| 1 | iPhone SE (2nd gen) | iOS 16 | The smallest screen still in wide use. The 88 pt hero number and the reveal have the least room here; if anything clips, it clips first. |
| 2 | iPhone 13 / 14 | iOS 17–18 | The volume device. Notch geometry for the reveal and the map. |
| 3 | iPhone 15 Pro | iOS 18 | Dynamic Island overlapping the top of the map, and the only ProMotion device — 120 Hz halves the frame budget. |
| 4 | Samsung Galaxy A-series (A13/A15) | Android 13–14 | The volume Android device in Europe, and a slow one. One Sam UI restyles system dialogs including the permission primer. |
| 5 | Samsung Galaxy S22/S23 | Android 14–15 | High-end Android; different GPU driver path from the A-series. |
| 6 | Google Pixel 6a | Android 14–15 | Reference Android behaviour. The device to reproduce on before blaming a skin. |
| 7 | Xiaomi Redmi Note (11/12) | Android 12–13 | **The background-kill test.** MIUI kills background work far more aggressively than stock; the sync worker and the notification schedule are what break here. |
| 8 | Motorola Moto G | Android 12–13 | Low RAM. The memory ceiling and the map's tile cache. |
| 9 | Fairphone 4/5 | Android 13–14 | Over-represented in this audience for the obvious reason, and an unusual OEM stack. |
| 10 | Older iPad / Android tablet | latest | Not a target, but people mount them in vans. Assert the layout does not break; nothing more. |

## What to run

Per device, before every release:

1. `integration_test/arc_test.dart` — the full arc, plus the offline start and
   the memory ceiling.
2. `integration_test/reveal_jank_test.dart` and
   `integration_test/scroll_jank_test.dart` — the frame budgets. On the
   120 Hz device the budget is 8.3 ms, not 16.67; record the result rather
   than failing the build, until a 120 Hz budget is set deliberately.
3. **Cold start**, `--trace-startup`, checked with
   `dart run tool/check_budgets.dart startup`.
4. **The background-kill scenario** — device 7 especially: background the app
   mid-onboarding and mid-sync, wait ten minutes, return. The resume must land
   on the step it died on and the outbox must still drain.
5. One **screen-reader script** from `screen-reader-scripts.md`, rotating so
   that all four are covered across the fleet.

## What is not automated, and why

The device farm is a release gate, not a per-commit one. A ten-device matrix on
every pull request would cost more in wall-clock and money than it catches, and
CI's job — see `performance-budgets.md` — is to be the fastest honest signal.
The farm's job is to be the broadest one.

## Results

Newest first. One row per release, not per device; attach the per-device log.

| Date | Release | Devices passing | Notes |
| --- | --- | --- | --- |
| — | — | — | not yet run |
