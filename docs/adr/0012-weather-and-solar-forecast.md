# 12. Weather provider, solar yield, and the degradation ladder

Date: 2026-08-09

## Status

Accepted.

## Context

P13 and P14 are the two phases that make the design's headline sentence true:
*"Clear skies for four days. Your solar covers you — water is still your
limit."* Both halves of that sentence are claims about the future, both have to
survive a week with no signal, and both were placeholders until now — ADR 0009
built the seam and left the feed to this phase.

Four decisions had to be made together, because each constrains the next: which
provider, how irradiance becomes watt-hours, what happens when there is no
forecast, and how a seven-day plan gets computed without inventing anything.

## Decision

### Open-Meteo, with met.no documented as the fallback

Open-Meteo is the provider. It is free for non-commercial use, needs no API key
(so there is no secret to ship in a binary), permits caching outright, and —
the reason it wins rather than merely qualifies — it returns **broadband
irradiance**, not a weather icon and a cloud-cover percentage. That is the
difference between feeding the solar model physics and feeding it a lookup
table someone invented.

One daily variable is requested, `shortwave_radiation_sum`, plus mean and
minimum temperature. The diffuse split is deliberately **not** requested even
though the API offers it: `diffuseFraction` recovers it from the daily total
and the geometry via the Erbs correlation, and a field we do not depend on is a
field that cannot break us when it is renamed or dropped.

**The documented fallback is met.no Locationforecast 2.0** — free, no key, a
different operator on a different continent's infrastructure, and it requires
only a `User-Agent`. It does not return irradiance. It does not have to: it
returns cloud cover, and `climatologyDay` already computes a clear-sky daily
total from latitude and the calendar, so an attenuated clear-sky number is a
complete substitute at a known accuracy cost. That fallback is documented and
**not implemented**. Implementing a second client before the first one has ever
been observed to fail would be building for a scenario we have no evidence of;
the seam it plugs into is `WeatherFetch`, which is one typedef.

### Irradiance → yield is geometry, and the geometry is in the domain

`solar.dart` is pure Dart with no Flutter, no plugin and no data file. It
carries the standard Duffie & Beckman formulations — declination, sunset hour
angle, extraterrestrial daily irradiation, Erbs diffuse split, and a numerically
integrated plane-of-array transposition.

The transposition is **numeric rather than the closed-form daily `Rb`**, for one
reason: the closed form only holds for an equator-facing surface, and "the
panels point somewhere else" is precisely the case a user would answer the
question in order to tell us about. Forty-eight half-hour steps handle any
bearing in eight lines and match the closed form to better than 1 %.

The default `ArrayGeometry` is flat, and on a flat array `planeOfArrayWhM2`
returns its input untouched — no trigonometry, no rounding, no change to any
existing user's number. That is the overwhelming majority of van roofs.

**Panel tilt and orientation are not asked for in onboarding and not persisted.**
The spec asks for the question; the arithmetic is built and tested for it, and
the question is not. A profile column, a v4 migration, a regenerated schema
fixture and an onboarding control for a value that is zero on every van roof we
have seen is a cost paid now against a benefit that arrives with the first user
who tilts a panel. The upgrade is a column plus a constructor argument, and
`solar_test.dart` already covers the arithmetic that column would feed. This is
marked `ponytail:` on `ArrayGeometry`, and it is the one deliberate gap in P13's
deliverables.

Shading is `ArrayGeometry.shadeFactor` and is distinct from
`ModelParameters.solarDerate`. The derate is soiling and wiring and applies to
every van; shading is about where *this* van is parked. Keeping them apart is
what stops a yield being derated twice, and `solar_test.dart` asserts that
`peakSunHours` applies shading and nothing else.

### The ladder is one function, and the rung travels with the data

`ForecastRung` is `live | cached | climatology | prior`, and it is a field on
every `DayForecast` rather than something the UI reconstructs.

`forecastLadder` returns **exactly the requested number of days, always**. Never
short, never empty, never a gap. Cached rows keep their rung and their age;
holes fill from `climatologyDay` when there is a latitude, and from the flat
prior when there is not. That single guarantee is what makes "airplane mode for
five days still renders a labelled forecast screen" a property of the code
instead of an aspiration, and `packages/vantera_domain/test/forecast_test.dart`
asserts it rung by rung.

Two time decisions live in `ForecastRepo` and nowhere else: inside the 6 h TTL
is `live`, past it is `cached`, and past `maxStaleDays` (10) the row is not
returned at all. Ten days is not arbitrary — beyond it the climatology rung is
*more* accurate than the forecast, so showing an eleven-day-old forecast would
be worse than admitting we have none.

`worstRung` describes a window by its weakest day. A header reading "live"
because today happened to be fresh would be describing one seventh of the
screen.

### Climatology is latitude and the calendar, and its ceiling is stated

The third rung is `extraterrestrialWhM2(lat, doy) × 0.50`, plus a latitude
sinusoid for temperature. One global clearness index, not a gridded dataset.

It is worth having: over a year at 48°N it carries ~32 % less total absolute
error than the flat 3.2 Wh/W prior it replaces, which `solar_test.dart`
asserts. It is also clearly bounded — maritime and continental cells at the same
latitude differ by ~8 °C in January, and a northern winter is murkier than a
northern summer in a way one constant cannot express. That ceiling is why this
rung is labelled *"seasonal average"* on screen and never passed off as a
forecast. The upgrade path is a coarse per-cell monthly asset; the call site
does not change.

### Zero requests on a fresh cache is a counter, not a comment

`WeatherSync` is the only thing in the app that fetches. It counts live days for
the van's cell and returns without touching the network when the horizon is
covered. `test/forecast_test.dart` installs a counting fake and asserts the
counter is zero — the criterion is a number, not a claim about caching.

Failure is silence, in every mode: offline, captive portal, provider outage,
unparseable response. The ladder already renders a correct, labelled screen from
disk; a red banner about an endpoint would be noise layered on a working app.

The predictive half is the design's "cached 200 km ahead": the last leg the van
drove, extended along its bearing. It uses the ~1 km anchors `DayContexts`
already stores — no new coordinate is captured for this, and the anchors are
already coarse by construction (ADR 0010). A van that has not moved has no
heading, and pre-caching then would spend a request filling the disk with
somewhere else's weather, so it does not.

Cells are geohashes, five characters, ~5 km. A cell is what makes a cache *hit*
possible at all: two coordinates are never equal, so a cache keyed on one never
hits. Five characters also matches the resolution of the models underneath the
provider, and it is coarse by construction for the same reason the day-context
anchors are.

### The heater is referenced against the night, not the daily mean

The one correction P13 makes to the load stack, and the place the model was
most wrong. A heater runs at night; a 24 h mean of 8 °C over a night of 1 °C and
a day of 15 °C understates run-hours by roughly a third, and that error lands on
both the electrical draw and the propane burn — the two terms a winter user
notices first.

`ModelParameters.heaterNightWeight` (0.5) puts the heating reference at the mean
of the mean and the minimum. A forecast with no minimum in it collapses the
blend to the mean, which reproduces the pre-P13 model *exactly* — asserted in
`simulate_test.dart`, because a model change that silently moves every existing
user's number is a model change that needs a reason on every screen.

### P14 simulates forward, and services on empty

`simulateDays` runs `computeAutonomy` — the same function the home screen uses —
once per day against that day's real conditions, subtracts consumption from what
is actually in the tanks, and **when something reaches zero it records the stop
you now have to make and refills to capacity**.

That last clause is the whole design. The handover the brief asks for
("Wed: Power takes over — solar 40% after dump") is not authored and not
detected by a heuristic: once grey is dumped, grey stops binding, and whatever
was second becomes first. `Plan.handoverIndex` finds it the same way
`ForecastStrip` finds its flip, and `simulate_test.dart` pins it with a
hand-computed scenario where every expected number is derived in the comment
above it.

`resourceCapacities` was extracted from `computeAutonomy` so the simulation
refills to the same numbers the model divides by. Two definitions of "how big is
the grey tank, really" is how a plan screen ends up disagreeing with the gauge
above it.

Uncertainty widens with horizon because two independent errors add in
quadrature: the resource's own rate uncertainty, and
`ModelParameters.forecastSigmaPerDay` (4 %/day) times the day index. Day seven
carries ~24 % more spread than day one, which is roughly the spread between
successive forecast runs for the same target day.

### The plan sentence is a template, and cannot name an uncached place

`planSentence` is assembled from the simulation's own actions. Where to do them
comes from a `stopFor` callback the caller supplies, backed by the local
`service_points` table — and that is the **only** source of a place name in the
function. With no lookup, or a lookup that misses, the sentence says what to do
and simply does not say where.

That is the acceptance criterion *"no generated sentence can name a service
point that is not in the local cache"* expressed structurally: there is no other
string to draw a name from. No LLM, no server, no template file — it has to be
correct at 400 m in a valley with no signal.

Actions are ordered dump-before-fill. That is the order of the hoses at an aire,
and the order the design's own sentence puts them in.

### One simulation, three consumers

`weekPlanProvider` is read by F4's day list, by the home screen's outlook strip,
and by the plan sentence. The strip was previously computed by its own loop over
the cache; computing it separately is exactly how a dashboard ends up drawing a
constraint flip on a day the plan screen does not agree with.
`test/forecast_test.dart` asserts the two agree, day by day.

## Consequences

**The backtest figure is a bound, not a measurement.** There is no month of
recorded shunt data in this repository and there will not be until the app has
been in a van for a month. `solar_backtest.dart` is the harness that will grade
it — `gradeYield` takes (forecast GHI, measured Wh) days and returns MAPE, bias
and worst day — exercised today against a synthetic month generated from a
stated physical truth. Over five seeds at 45°N with 400 W and a real derate of
0.74 against the assumed 0.80, it lands at **7–10 % MAPE with a +6–9 % optimistic
bias**. The bias is the derate gap, which is the useful result: forecast error
largely averages out over a month, and what is left is a parameter the app can
learn. Nothing outside `solar_test.dart` may quote that figure as field
accuracy.

**Panel tilt is the one unbuilt deliverable**, for the reasons above.

**Climatology has no per-cell data.** A user in Bergen and a user in Milan at the
same latitude get the same seasonal average. The screen says "seasonal average"
rather than "forecast", which is the honest version of that limitation, and the
rung above it is what fixes it whenever there is any connectivity at all.

**`hasForecastProvider` changed meaning.** It used to be "the cache is
non-empty"; it is now "the window is above the prior rung", so a van with a
position but no connectivity gets the outlook strip labelled as seasonal rather
than the "forecast unavailable" card. A van with no position at all is unchanged
and still gets the card.

**Pull-to-refresh now does something.** ADR 0009 shipped it saying "Synced. Solar
forecast still unavailable." — honest at the time. It now forces a fetch, and
only says that when there is genuinely nothing to ask about.

**There is still no shore-power or sensor input to the plan.** A van that has
never logged a level is simulated from full tanks, and F4 says so in as many
words rather than presenting an assumption as a measurement.
