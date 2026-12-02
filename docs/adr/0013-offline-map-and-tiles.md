# 13. MapLibre GL, vector tiles, and the offline region

Date: 2026-08-09

## Status

Accepted.

## Context

P15's requirement is a map that works where there is no signal — which is
exactly where van dwellers are. That single sentence rules out most of the
options before any comparison starts, because "works offline" for a map means
*storing tiles on the device*, and whether you are allowed to do that is a
licensing question before it is a technical one.

Four decisions had to be taken together: the renderer, the tile source, what a
"downloaded region" contains, and how much location the map is allowed to use.

## Decision

### MapLibre GL, not Google Maps

Google Maps' terms do not permit caching or pre-downloading map tiles for
offline use outside its own opaque, uncontrollable "offline areas" feature,
which an app cannot drive, size, or account for. Its offline behaviour is not
something we could promise a user, and P15's acceptance criterion is a **full
airplane-mode session** — pan, zoom, filter, select, hand off — which we have to
be able to test.

MapLibre GL is BSD-licensed, renders vector tiles on the GPU, and exposes an
offline pack API (`downloadOfflineRegion`) that reports real progress and real
byte counts. Those byte counts are what make the storage screen honest; a
renderer that cannot tell us what it stored cannot be accounted for.

Cost: a native platform view, a second rendering engine in the binary, and no
map at all in widget tests. The last one is handled by keeping every decision
about *which* points to show above the map widget — `ServiceMapView` takes a
list and draws it — so the ranking, the filters and the empty states are all
testable without a platform.

### The tile URL is build configuration, not a constant

Vector tiles are the one part of this feature that cannot be simultaneously
free, self-hosted and zero-effort. The choice has a licence and a bill attached,
and it differs between a developer's machine and production. So `map_style.dart`
reads `VANTERA_TILE_URL` from `--dart-define`, and:

- with a URL, the map renders and regions download tiles;
- **with none, `hasTiles` is false, the tab renders the ranked list, and the
  empty state says why.**

The second half is the important one. A map with no tile source renders as a
blank grey rectangle, and a blank grey rectangle reads as "this app is broken",
not as "this build has no tiles". The ranked list is not a degraded fallback —
it is the same data in the form that actually answers "what does this stop cost
me", and it is the form that survives with nothing downloaded at all.

The style itself is built in Dart rather than shipped as a JSON asset: it is
eight layers, the colours come from the design tokens so the map cannot drift
away from the rest of the app, and the tile URL has to be substituted at runtime
regardless. It requests **no glyph or sprite URL** — both are network fetches,
and a label that silently fails to render offline is worse than no label.

### One GeoJSON source, not 2,000 annotations

The acceptance bar is 60 fps with 2,000 visible markers. The obvious
implementation — one `SymbolOptions` per stop — puts every marker across the
method channel individually and tracks each as its own view; it falls over in
the low hundreds and no amount of tuning saves it.

Instead there is **one GeoJSON source and four style layers**. Points cross the
channel once; clustering, hit-testing and drawing happen inside the native
renderer, and a pan does not enter Dart at all. Adding a stop is one
`setGeoJsonSource` call rather than 2,000 annotation updates.

Consequence: marker appearance is expressed as MapLibre style expressions
(`service_layers.dart`) rather than as Flutter widgets. That is less familiar
and it is the price of the frame budget.

### A region is tiles *and* points *and* forecast, or it is nothing

`RegionDownloader` downloads all three under one progress bar and marks the
region complete only when every part has landed. A region whose tiles arrived
but whose service points did not is a beautiful empty map, and it is worse than
no download because the user believes they are covered.

The accounting row is written **before** the first byte, not after. A row with a
null `downloaded_at` is an interrupted download — visible on the storage screen
and deletable. Writing it on success instead leaks every cancelled download into
space nobody can account for.

Downloads are **foreground only, with the screen on**. They are large, they are
the user's data allowance, and a silent 400 MB background download is a support
ticket. Changing that needs its own ADR.

### The size estimate is exact where it can be and calibrated where it cannot

Tile *counts* are exact slippy-map arithmetic and are tested to the tile
(`tiles_test.dart`). Bytes per tile are not knowable in advance — vector tile
size varies by an order of magnitude between open ocean and central Paris — so
`TileSizeModel` carries one average per zoom band, and every completed download
records `actual_bytes` next to `estimated_bytes`.

The pair is the point. P15 promises the estimate is within 5 %, and the storage
screen shows the running error across every download the user has made. A
promise that checks itself is the only kind that stays true; the constants are
to be corrected from that evidence rather than re-guessed.

### Eviction proposes, it does not delete

`evictionCandidates` returns a least-recently-used list and deletes nothing. A
downloaded region may be the map for the trip the user is on right now, and
throwing it away because a cache watermark tripped is not a decision the app
gets to make. The region the van is currently inside is never proposed at all.

### Location: foreground, `whenInUse`, no background

The map shows where you are. It does not follow you around.
`myLocationTrackingMode` is `none`, there is no `always` permission anywhere in
this app, and no feature in P15 justifies one — so there is nothing new to
disclose in the store privacy declaration beyond what ADR 0010 already covers.

If a future feature needs background location, it needs its own ADR, its own
consent, and its own line in the store listing. It does not get to arrive as a
side effect of the map.

## Consequences

- `flutter test` cannot render the map. Every test in this phase therefore
  targets the layer below it: the ranking, the filters, the GeoJSON the source
  is fed, the download orchestration. The 60 fps claim is **not** verified by
  the unit suite and must be measured on device, alongside the P8 jank budget.
- Builds without `VANTERA_TILE_URL` are fully functional minus the map surface,
  which is what CI builds and what the default `flutter run` produces.
- The binary gains MapLibre's native renderer on both platforms.
