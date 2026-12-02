# Battery measurement

P26's headline metric: **battery drain per day with background BLE and location
active**, budget **4 %/day**. This is the number that decides whether a van
dweller keeps the app installed, and it is the one budget CI cannot assert — it
needs 24 hours and real hardware.

Run it against every release candidate. Record the result at the bottom of this
file.

## Setup

- Two devices, one Android and one iOS, both **release** builds of the `prod`
  flavor. Profile builds carry the observatory and drain differently.
- Charge to 100 %, then unplug. Screen off, in a pocket or a drawer — not on a
  desk under a lamp, because ambient light changes nothing here but motion does.
- Location permission **while-in-use** (the app never asks for `always`), passive
  observation **on**, notifications **on**, sync **on**. This is the worst case
  the product actually ships.
- Airplane mode off, Wi-Fi off, cellular on. Wi-Fi masks the sync cost.
- No other app installed that logs location.

## Android

```sh
adb shell dumpsys batterystats --reset
# ... 24 hours ...
adb shell dumpsys batterystats > batterystats.txt
adb shell dumpsys batterystats --charged com.vantera.app > vantera.txt
```

Read from `vantera.txt`:

- **Estimated power use (mAh)** for the app's UID, as a percentage of the
  battery's design capacity — this is the number the budget is about.
- **Wake locks**: total held time. Anything over a few minutes a day means
  background work is not yielding.
- **Job/Alarm counts**: the sync worker and the notification reconcile. A count
  in the hundreds means a debounce is not debouncing.
- **Sensor** section: GPS time. The app takes a coarse fix for latitude only, so
  this should be seconds a day, not minutes. Minutes means something is holding
  a continuous location stream.

## iOS

Instruments is the only honest source; Settings → Battery rounds to a
percentage and hides the breakdown.

1. Xcode → Product → Profile → **Energy Log** on a wired device, or
2. Settings → Developer → **Logging** → Energy, then
   `sysdiagnose` after 24 hours and read `powerlog` with the Energy instrument.

Record: overall energy impact, plus the location and network components
separately. The budget is against the total.

## What to do when it is over

In the order these actually cause it:

1. **Location**: a stream that was meant to be a single fix. Latitude changes by
   a degree a day at most — a one-shot coarse fix is all the model needs.
2. **Wake locks around sync**: the outbox worker holding one across a retry
   backoff instead of releasing and rescheduling.
3. **The debounces**: the surface push and the notification reconcile both
   coalesce on a two-second timer. A provider that invalidates itself keeps
   re-arming them.
4. **BLE scanning**: sensors are deferred (ADR 0011), so any BLE cost at all is
   a bug, not a tuning problem.

Every one of these has a kill switch (P29). If a release candidate is over
budget and the cause is not fixable in time, ship with the subsystem flagged off
rather than shipping the drain.

## Results

Newest first.

| Date | Build | Device / OS | Drain per day | Verdict |
| --- | --- | --- | --- | --- |
| — | — | — | — | not yet run against a release build |
