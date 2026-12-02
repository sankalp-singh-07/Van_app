# 9. Dashboard data sources and degraded states

Date: 2026-08-09

## Status

Accepted.

## Context

P9 turns `F1` into the real product surface: every number sourced, every tap
real. Two of its deliverables depend on phases that do not exist.

- The forecast strip is specified to read "real data from P13/P14" — the weather
  feed. There is no weather feed, no network client for one, and nothing writes
  the `forecast_cache` table.
- "Nearest grey dump" is specified to read "real, from P15/P16" — the service
  finder. There is no service finder, and nothing writes `service_points`.

Both tables exist (they were defined in P2 so the migration harness covers them
from v1) and both are empty. Meanwhile the screen shipped with `Aire de
Périgueux · 40 min` as a string literal wired to a toast, and a forecast strip
whose "constraint flips on Thursday" was a hardcoded index rather than a model
output.

The question was whether to build P13–P16 inside P9, or to build the seam.

## Decision

### Build the seam and the degraded state, not the missing phases

`ServiceRepo` and `ForecastRepo` are real repositories over the real tables.
`rankByDetour` is a real domain function with real tests. The providers, the
filtering, the ranking and the empty states are all the shipping versions. What
does not exist is the thing that *fills* the tables, and that is P13–P16's job.

The consequence is that today every one of those queries correctly returns
nothing, and the UI renders its nothing-to-show state. When P15 starts writing
rows, no file in this ADR's scope changes.

This is the honest reading of P9's own acceptance criteria, which ask for exactly
this shape: *"an inline error card that states what is known — 'Solar forecast
unavailable. Using Tuesday's yield.'"* A degraded state is specified, so a
degraded state is what a missing feed must produce.

### A missing forecast is not zero sun

`conditionsProvider` returns the default `Conditions` when the cache is empty.
Its `peakSunHours` is null, which is what makes `computeAutonomy` fall back to
`ModelParameters.solarYieldFallbackWhPerWDay` rather than computing a day with no
sun in it. The nullability was designed for this in P4; this is the one place
the decision is made, and `hasForecastProvider` is the one place the UI asks.

### The strip derives its own flip

`ForecastStrip` takes a list of `(day, bindingKey)` and finds the first day whose
constraint differs from today's. It is not told where the flip is.

`forecastOutlookProvider` builds that list by running the full `computeAutonomy`
against each cached day's real conditions. Every dot is a model output. The
previous version drew a change of constraint on a Thursday whether or not the
model predicted one, which is the specific class of lie this phase exists to
remove.

### Rank by detour, not distance

A dump station 3 km back down the road you just drove costs 6 km; one 5 km ahead
on your route costs nothing you were not already going to drive. Van dwellers
rank by detour, so `rankByDetour` does.

With no destination — the normal case, because the app does not ask for one —
the detour collapses to there-and-back. That preserves ordering by distance
while keeping the *displayed cost* honest, and it starts ordering correctly the
moment a destination exists.

The bounding-box query lives in SQL (it is what the `service_point_bbox` index
can answer) and the great-circle filter lives in the domain, over the handful of
rows the box returns. Asking SQLite for a haversine would scan the table.

### The four State Rules are widgets, in the design system

`OfflinePill`, `InlineErrorCard`, and the dashed-versus-solid gauge with its
`confidenceLabel` live in `vantera_ui`, because the rules are a product promise
rather than a layout and four screens applying them by hand would drift.

`InlineErrorCard.known` is required and non-nullable. A card that only says what
broke is the failure mode the widget exists to make impossible to ship.

The dash is never the only signal. A dashed ring is invisible to a screen reader
and nearly invisible in direct sunlight, so confidence is also in the semantic
label, and `test/explain_test.dart` asserts it.

The fourth rule — instant from cache — deliberately has no widget. It is a
property of reading the database before the first frame, and a loading widget
would be the exact thing it forbids. It is asserted negatively instead:
`test/dashboard_test.dart` fails if a progress indicator appears anywhere on a
cold start.

### Four tabs, all real; no fifth tab that apologises

`TabBarNav` replaced `TabBar5`. `MAP` is a list ranked by detour rather than a
map — tiles are P16, and a map with no points on it is a grey rectangle that
reads as a broken app. `BUILD` is the van's systems, which doubles as P11's
"what if" affordance.

A navigation bar that lies about where it goes is worse than one with fewer
entries, so the `VAN` tab is gone rather than present-and-inert. `no tap
produces a "not built yet" toast` is asserted twice: by tapping every tab in a
widget test, and by a test that greps the source tree for the phrase.

### The what-if and the build editor are one screen

"What would a bigger grey tank buy me" and "I fitted a bigger grey tank" are the
same sliders and the same recomputation. Two screens would have to agree about
the model forever, and users would edit in the wrong one.

The sliders move a local draft; the number above them tracks the draft through
the same `computeAutonomy` the hero number uses; nothing reaches the profile
until the user saves. Read-only is therefore the default rather than a mode.

## Consequences

`forecast_cache` has no writer, so `ForecastRepo` reads every live row rather
than filtering to the van's geohash cell — there is one van and therefore one
cell. This is marked `ponytail:` in the source. P13 adds the cell filter when it
starts caching a route's worth of days.

There is no `sweepExpired`. The read path already filters expired rows, which is
what makes it correct; reclaiming the disk is housekeeping that P13 can add when
there is something to reclaim.

The "was this at Aire de Périgueux?" confirmation from P10 is **not built**.
Every entry already captures `lat`/`lon`, from which proximity to a service point
is derivable later — so a `service_point_id` column would duplicate data we
already store, and the confirmation UI cannot render at all until P15 provides
something to confirm against. It belongs with the phase that makes it reachable.
