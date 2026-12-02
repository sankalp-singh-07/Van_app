# Performance budgets

P26 · every number here is enforced. The values live in [`tool/budgets.dart`](../../tool/budgets.dart)
and are read by the CI jobs that assert them — this page explains *why* each one
is where it is, and what to do when one fails.

## The reference device

All budgets are measured on the CI reference device: an **API 26 x86_64 emulator
on the `pixel_2` profile**, deliberately the slowest thing CI runs, with KVM
enabled so the GPU is not software-rendered. A budget that only passes on a fast
machine tells you nothing about the 2019-class Android the product is aimed at.

Debug builds are never measured. Debug runs unoptimised Dart and misses every
budget on every device, which would teach everyone to ignore them.

| Budget | Value | Asserted by |
| --- | --- | --- |
| Cold start → first rasterized frame | 2500 ms | `flutter run --profile --trace-startup` + `tool/check_budgets.dart startup` |
| Reveal, frame build / raster p90 | 16.667 ms | `integration_test/reveal_jank_test.dart` |
| Home scroll, build / raster p90 | 16.667 ms | `integration_test/scroll_jank_test.dart` |
| Log scroll, build p90 / raster p90 | 16.667 / 20 ms | `integration_test/scroll_jank_test.dart` |
| Peak RSS across the arc | 220 MB | `integration_test/arc_test.dart` |
| Release APK | 45 MB | `tool/check_budgets.dart size` |
| Release IPA | 60 MB | `tool/check_budgets.dart size` |
| Battery, 24 h with sensors active | 4 %/day | manual, see [battery-measurement.md](battery-measurement.md) |

## Why p90 and not max

The first frame after a route push includes shader warm-up and one-off
allocation that no amount of tuning removes. A max-based budget is a flaky test,
and a flaky test is a disabled test within a month. The 90th percentile is
strict enough to catch a regression and stable enough to stay switched on.

## Why the log list gets more raster headroom

Build time is ours: it is our widgets, our layout, our rebuild scope, and 16.67
ms of it is not negotiable. Raster time on a long fling is partly the platform
re-rasterising real tiles, so the log list is allowed 20 ms there. If build time
on that list ever needs raising, the answer is to fix the list.

## Rebuild scope

`test/rebuild_scope_test.dart` runs on every commit and asserts the two things a
frame budget cannot see:

- a log write does **not** rebuild the tab bar or the app above the router;
- an idle frame rebuilds **nothing**.

This is the P2 refactor's regression test. A screen that rebuilds its whole tree
on every write still renders correctly and still hits 60 fps on a development
phone — it surfaces two years later as battery drain on hardware nobody tests
on.

## When a budget fails

**Cold start.** Everything that runs before the first frame is in `bootstrap`:
the database open, the profile draft read, the identity read. Each is there for
a stated reason (see the comments). Anything added is paid by every launch,
forever.

**Frame budget.** The timeline is uploaded as a CI artifact —
`build/integration_response_data/<key>.json`. Open it and find the frame, then
check rebuild scope first: an over-broad `ref.watch` is the usual cause, and
`test/rebuild_scope_test.dart` is where the assertion for it belongs.

**Memory.** The map is the suspect. Tile and image caches are where a Flutter
app quietly doubles its footprint and starts being killed in the background,
taking the user's place in the flow with it.

**Size.** In order of likelihood: an asset nobody deletes, a font weight nobody
uses, a dependency pulled in for one function.
