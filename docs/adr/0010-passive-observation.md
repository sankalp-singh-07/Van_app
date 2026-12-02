# 10. Passive observation: the phone as the sensor

Date: 2026-08-09

## Status

Accepted.

## Context

P5's estimator converges on **observation count**, not observation precision. A
user who logs four times a week with a slider beats one who logs monthly with a
shunt. So the way to make the number right faster is to get more observations,
and to make each one carry more context — not to make each one more precise.

Two terms in the P4 model were being guessed at with nothing feeding them:

- **`Conditions.driveHoursPerDay`** had an alternator coefficient and a hardcoded
  default of 0.5 h for every van on every day.
- **`Conditions.ambientC`** defaulted to 15 °C, which is nobody's January.

Both are things the phone already knows, for free, under permission the app has
already asked for.

## Decision

### One observation type

`Observation` in `vantera_domain` is the estimator's only input. Manual logs,
inferences and future sensor readings are three *sources* of it. It carries a
required `provenance` string — the structural version of "never invent a
number": a value that cannot say where it came from cannot be constructed.

Confidence is a weight folded into the filter's observation noise (`1/conf²`),
not a gate. A half-confident inference moves the estimate by a quarter as much
as a certain reading, rather than being dropped or trusted outright.

### Motion, and the prior it conditions

`classifyDays` turns position fixes into one `DayContext` per day: driving or
parked, with drive hours and a confidence. `observeFrom` gained
`priorRateOn(day)`, so each interval's prior is the mean of what the P4 model
predicted for the days it actually spans, instead of one flat number.

**This is the only part of the phase that had to justify itself with numbers.**
`packages/vantera_domain/test/conditioning_test.dart` replays 100 synthetic
histories, five times over, with and without conditioning:

| metric | flat prior | conditioned |
| --- | --- | --- |
| median factor error | 5.0–6.9 % | 4.2–5.2 % |
| p90 factor error | 12.4–13.1 % | 11.6–12.4 % |
| intervals to within 8 % of truth | 17–19 | 14–17 |
| displayed accuracy (1 − MAPE) | 62–63 % | 73–75 % |

That test is a gate, not a record. If conditioning stops paying, the honest
response is to delete `priorRateOn` and `priorRateOnProvider`, not to loosen
the thresholds.

Time-to-convergence is measured as *convergence on the truth*, not as reaching
`Confidence.measured`. The confidence gate is driven by the filter's own
variance, which is a function of assumed observation noise and elapsed time —
it moves at the same rate in both arms by construction, so measuring it would
be measuring nothing.

### Sampling: one fix per app open

Foreground only, via the same `silentPosition` the quick-log sheet already
calls. No stream, no timer, no background execution, no new dependency, no new
permission. A user who opens the app at each end of a drive gets a correctly
classified travel day out of two fixes.

The cost of that simplicity is that a day the app was never opened is invisible.
That is the right trade: an invisible day falls back to the flat prior, which
is exactly the pre-P12 behaviour, and it keeps the battery question trivial
enough that it does not need a multi-week fight to answer.

### Privacy

- **The classified day is the storage unit, not the fix.** `day_contexts` has
  no full-precision coordinate column to forget to round.
- The one coordinate stored is the day's last fix, rounded to ~1 km by
  `coarsen` before it is written. It exists because distance is a difference
  between two fixes and a process death between them would otherwise lose every
  travel day. A 1 km cell names a valley, not a parking spot.
- **No position, coarse or otherwise, enters any outbound payload.**
  `test/passive_observation_test.dart` decodes every outbox row and checks by
  field name *and* by value; `tool/check_no_position_egress.dart` fails CI on
  the next one someone writes.
- `whenInUse` only. Nothing here needs `always`, and if something ever appears
  to, it does not ship without its own ADR and a store disclosure naming it.
- Location denied → every one of these features silently disables and the app
  is fully functional. Stated once, quietly, in the model's provenance. Never
  nagged.
- One switch, `passiveObservation`, defaulting on. Turning it off stops
  sampling, stops prompting, and **deletes the classified days already stored**
  — "stop watching where I am" does not mean "keep what you worked out".

### The prompt

Arrival and departure are the two moments a level reading is both accurate and
cheap to ask for, and log frequency is the biggest lever on convergence. One
dismissible card on the dashboard, capped four ways: the switch, quiet hours
(21:00–08:00), a 20-hour cooldown that anything logged resets, and a
session-scoped dismissal. There is no second ask.

## What was deliberately not built

- **Shore-power inference.** "Charging without sun" is weak evidence, and
  `LogType.shorePower` already lets the user state it as fact. Revisit if the
  P13 irradiance feed makes the signal strong enough to be worth being wrong
  about out loud.
- **Service-point arrival inference.** P16 has no data source: `service_points`
  is an empty table with no repository. Nothing to match against. This is a P16
  deliverable now, not a P12 one — the `Observation` type and the coarse
  position it can carry are already in place for it.
- **Ambient temperature is wired but currently inert.** `conditionsForDay` takes
  it and `priorRateOnProvider` reads it from the forecast cache, but nothing
  writes that cache until P13. The seam is real and the backtest above measures
  it; it pays nothing until there is a feed.
- **Barometric altitude.** P12 said "only if it earns it", and the P13 backtest
  that could show that does not exist. Not written. Reconsider when P13 lands,
  and only with a measured improvement.
- **Weighting an interval down by the confidence of the days it spans.** The
  day confidence is stored and available. It is not wired in, because the
  backtest does not currently model uncertain days and adding it to the app but
  not the experiment would be a change nothing measured.
- **The 24-hour battery measurement on a real low-end device.** Cannot be
  asserted from a laptop, is not pretended to be, and remains outstanding before
  release. The design is one cached low-accuracy fix per app open, which should
  make it a formality — but "should" is not a measurement.

## Consequences

- A ferry crossing reads as a driving day. Nothing on the phone can tell it from
  a road journey without a coastline, and the cost is bounded: ~0.6 h of
  alternator credit the engine did not produce, once per crossing.
  `motion_test.dart` asserts this explicitly rather than hiding it.
- A drive straddling midnight lands entirely on the day it ended.
- `VanState` gained a field, the schema gained a table and a column, and the
  estimator's input type changed from `LogPoint` to `Observation`. The last of
  those is the one that pays later: a BLE adapter under P12b implements
  `ObservationSource` and touches nothing else.
