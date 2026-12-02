# 14. Service point data, licensing, and ranking by detour cost

Date: 2026-08-09

## Status

Accepted.

## Context

The data set is the second moat, and P16 makes two claims about it that no
competitor makes: that it is licence-clean and attributed, and that it is sorted
by **detour cost, not distance**. Both claims have to survive contact with an
adversary — a lawyer in the first case, a user with a 40-minute wasted drive in
the second.

## Decision

### OpenStreetMap via Overpass, ingested by a Dart tool, under ODbL

`tool/ingest_services.dart` queries Overpass, normalises the tags, and writes a
versioned NDJSON bundle. `docs/data/service-sources.md` is the compliance record
and the coverage statement; it is not decoration, it is the document that says
what we are allowed to do with each source.

Three consequences are load-bearing:

- **Attribution rides on the row, not the build.** `service_points.licence` and
  `service_points.source` are columns, and the detail screen prints them. ODbL
  requires the credit to reach the *user*, and a row can be shown three weeks
  after the bundle it arrived in was deleted.
- **Community contributions are stored separately** in `service_reports` and
  are never merged into an OSM-sourced row. ODbL's share-alike bites on a
  Derivative Database; keeping contributions alongside rather than inside keeps
  them a Collective Database. This is a schema decision made for a licensing
  reason and it must not be "tidied up" later.
- **A refresh never deletes.** Rows upsert on a stable id (`osm:node/123456`)
  and rows the new bundle does not mention are left alone. An element vanishing
  from a query usually means a retag or a timed-out response, not a demolition,
  and deleting on absence empties the map the first time Overpass has a bad day.
  `service_query_test.dart` asserts it, with an empty bundle standing in for the
  timeout.

The normalisation lives in `vantera_domain/src/osm.dart` — pure Dart, shared by
the ETL tool and (eventually) any server, tested by `osm_test.dart` against real
tagging patterns. The encoder and decoder of the bundle format live in the same
file on purpose: when they live in two packages the format drifts, and the
failure mode is a field that silently stops arriving.

### Unknown is not absent

`height_barrier_cm` is null when nobody measured it, and that is **not** the
same as "no barrier". A filter that treats unknown as "fits" sends a 3 m van
under a 2.1 m gantry; one that treats it as "does not fit" hides most of Europe,
because most of Europe has never been measured.

So: unknown is admitted by the filter *and* labelled in the UI — the detail
screen always shows a "Height barrier" row, reading "Not known" rather than
staying silent, because silence reads as "no barrier". `maxheight=default` and
`maxheight=none` parse to null, not to a number.

The same rule governs `fee`: only `fee=no` means free. An absent fee tag means
nobody said, and a "free" filter that includes unknowns sends people to a €12
aire.

And `drinking_water=no` is honoured absolutely. A tap explicitly tagged
non-potable is never offered as fresh water. It is the single most consequential
mapping in the normaliser and it has its own test.

### Ranking is added minutes, and it says which kind of minutes

`rankByDetour` computes detour geometrically: via the stop, minus the leg you
were driving anyway, clamped at zero. With no destination it collapses to
there-and-back, which is still not distance — it is twice distance — and still
orders correctly.

`Osrm.addedMinutes` then re-ranks the leaders on **real routed durations**. The
geometry pre-ranks so that only the top ~24 candidates are routed: the table
service is O(n²) in the engine and the user is choosing between the top handful
whatever the list length.

Two properties matter more than the ranking itself:

- **A routed number and an estimated number are different promises**, and the UI
  distinguishes them. `RankedService.routedMinutes` is nullable rather than
  defaulted, the list shows `~` on estimates, and the card says "estimated".
  One is a promise about roads; the other is a promise about crow flight.
- **A candidate the engine could not reach keeps its estimate** and sorts after
  every routed stop, rather than being dropped. Dropping unreachable candidates
  turns a routing hiccup into "there is nothing near you", which is the worst
  available lie.

`detour_ranking_test.dart` is the acceptance criterion as a runnable check: 50
synthetic routes with a ground-truth added-minutes figure that neither ranking
can see, scored on regret. Detour ranking must beat distance ranking on the
mean by a margin that is not noise — if it ever stops doing so, the ranking has
stopped earning its complexity and the test should say so loudly.

OSRM's public demo server is the development default and is explicitly not for
production; launch points at a self-hosted instance. Recorded here because the
choice has a licence and a cost attached.

### Queries are answered by an index and finished in Dart

The bounding box is what `service_point_bbox` can answer; the great-circle
distance and the filters run in Dart over what the box returned. Asking SQLite
for haversine would scan the table, so `service_query_test.dart` reads the query
plan and fails if anyone ever does.

The read path deliberately bypasses drift's generated row mapper for an
eleven-column projection. That is not micro-optimisation: mapping 10,000 full
`ServicePointRow`s measured 297 ms against 111 ms for the projection, and P16's
budget is 100 ms.

## Consequences

- The ETL is run manually, monthly, per region. It is not on a CI schedule
  against a public API.
- Coverage is uneven and the app says so. The honest empty state is a shipped
  feature, not a fallback.
- Routed ranking requires a network. Offline, every number is an estimate and
  is labelled as one — which is the normal case, not the exception.
