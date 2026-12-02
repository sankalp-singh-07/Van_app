# 5. Learned consumption

Date: 2026-08-09

## Status

Accepted.

## Context

P4 gave the app a defensible prior: a documented physical model of what a van
of a given shape, in given weather, with a given crew, consumes per day. It is
a good prior and it is still wrong for any particular van, because it cannot
know that you shower at the gym, that your partner does the washing-up under a
running tap, or that your fridge is a badly-insulated 1990s three-way.

The product promise is the correction: *"Your actual water use is 9 L/day, not
the 12 L we assumed. Your number just got 2 days longer."* Delivering it means
learning from logged fills and dumps — and being honest about when we have
learned enough to say so.

## Decision

### Learn a correction factor, not a rate

The estimator learns a **scalar multiplier on the P4 prior**, per resource, not
an absolute litres-per-day figure.

This is the load-bearing decision:

- **Context comes free.** The prior already models temperature. A factor
  learned across a January Alpine pass still applies on an August coast,
  because both the January and the August prediction already contain the
  weather. Learning an absolute rate would mean relearning the seasons every
  year, and would need a separate seasonality model we have no data to fit.
- **It is explainable.** "You use 1.18× what we assumed" is one number, and
  screen C7 can show the prior, the factor, and the product. An absolute rate
  learned by an opaque model could not be shown at all.
- **Cold start is not a special case.** With no logs the factor is exactly 1.0
  and the app displays the P4 prior. There is no second code path to keep in
  sync, and no threshold at which the number visibly jumps.

### A scalar Kalman filter in log space

State is the mean and variance of `ln(actual ÷ predicted)`.

- **Log space** so the factor cannot go negative, and so ±20 % is symmetric.
- **Kalman rather than a plain EWMA** because the variance is the product. It
  is what drives the estimated → learning → measured transition, the width of
  the band on screen, and the decision not to display an accuracy percentage
  yet. An EWMA would need all three hand-tuned separately.
- **Observation noise shrinks with interval length** (`dailyVariationCv² / days
  + measurementCv²`): a six-day interval averages six days of variation, a
  six-hour one averages nothing. This is why the filter naturally trusts long
  intervals more, with no special-casing.
- **Process noise** (`driftVariancePerDay`) lets the estimate follow a genuine
  change of habits, and — more importantly — sets a floor under the variance.
  Without it the filter would eventually claim near-total certainty from a
  dozen fills. At 0.0002/day the steady-state 1-sigma is ~7 %, which is the
  honest ceiling on this design.
- **Huber-weighted updates** (k = 1.5σ): a guest week or a laundry day is real
  data, so it moves the estimate, but its influence is capped. One anomaly
  cannot poison the model. Backtest: a single 4× fill moves the converged
  factor by less than 0.25.

Everything is on-device, in `vantera_domain`, in pure Dart. No server-side
training, no cross-user modelling. It is faster, it works offline in a valley
with no signal, and it is a privacy promise we can actually keep.

### Intervals, not log rows

A fill measures the consumption since the previous fill: you top up to full, so
what went in is what came out. Two rules make that safe against real logs:

- Entries closer together than `minIntervalDays` (0.25 d) are collapsed into
  one event. A fill logged in three taps is one fill; 500 taps of a stuck
  button are one fill.
- Entries dated in the future are dropped. A wrong device clock must not be
  able to invent a 300-day interval.

Capacity is never an input to the estimator. Editing your tank size after 60
days changes the days on screen and leaves the learned rate untouched.

### The transition

| Phase | Condition | UI |
| --- | --- | --- |
| `estimated` | fewer than **2** intervals | dashed gauge, "est." prefix, no accuracy shown |
| `learning` | ≥ 2 intervals, not yet converged | band displayed, still hedged |
| `measured` | ≥ **4** intervals **and** 1-sigma ≤ **10 %** | solid gauge, "measured" prefix |

Two gates, not one, deliberately. The variance gate alone could be satisfied by
a run of three suspiciously agreeing observations; the count gate alone would
promise precision the filter has not got. In the backtest, vans reach
`measured` at five fills — about three weeks of typical logging.

### Accuracy means one thing

**`accuracy = 100 × (1 − MAPE)`**, where MAPE is the mean absolute percentage
error of *one-step-ahead predictions of interval consumption* — for each
interval, what the estimator predicted before seeing it, against what actually
happened — over the trailing 8 intervals.

It is null until there are at least 3 such predictions, and null renders as
nothing. There is no fallback value and no default. A test reproduces the
displayed figure from stored observations by recomputing it the long way.

### The "aha" event

`detectShift` fires when the estimate is off the prior *and* the learned rate
changes the autonomy by ≥ 1 day. Days, not litres — a 15 % change in a rate is
not news, two extra days is. P18 turns the emitted `RateShift` into the D4
retention card.

## Consequences

The backtest (`dart run test/backtest_report.dart`, 200 synthetic vans per row)
is the source of every accuracy claim in the UI:

| Logging | Fills | Median error | 90th pct | Within 8 % | Reached "measured" | Median displayed accuracy |
| --- | --- | --- | --- | --- | --- | --- |
| 1 week | 1 | 15.3 % | 28.5 % | 29 % | 0 % | — |
| 2 weeks | 3 | 7.3 % | 18.0 % | 52 % | 0 % | 77 % |
| 3 weeks | 5 | 6.5 % | 14.7 % | 62 % | 100 % | 78 % |
| 4 weeks | 7 | 4.6 % | 11.4 % | 76 % | 100 % | 79 % |
| 6 weeks | 11 | 3.7 % | 10.6 % | 83 % | 100 % | 84 % |
| 9 weeks | 15 | 3.4 % | 8.6 % | 88 % | 100 % | 86 % |

**The design copy said "most users are within 8% after two weeks". That is not
true and the copy changed.** Two weeks is three fills, and three fills puts
52 % of vans inside 8 % — a coin flip, not "most". The screen now says "six in
ten vans are inside 8 % by the fifth fill, and five in six after six weeks",
which is the 62 % and 83 % rows. Anyone tempted to round this back up should
read the table, not the marketing.

The design's "model is 84 % accurate" survives unchanged — the displayed MAPE
figure lands at 84 % around six weeks, which is where a user who has been
logging that long would see it.

Accepted costs:

- A van whose consumption depends on something the prior does not model at all
  (a partner who joins every other month) will show a factor that oscillates.
  The process noise bounds how fast it moves; nothing else protects it.
- Power is learned against the *net deficit*, because net drain is what a
  battery monitor measures. On a van that is often on shore power there is
  little to learn from, and the factor stays near 1.
- The 7 % variance floor means the app will never display better than ~93 %
  confidence in a rate. That is the intended ceiling, not a bug to tune away.
