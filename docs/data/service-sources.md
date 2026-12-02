# Service point data: sources, licences, coverage

P16's data set is the second moat. This file is the compliance record for it —
what we ingest, under what terms, how often, and where the coverage is honestly
thin. It is a working document; the ETL that implements it is
`tool/ingest_services.dart` and the normalisation is
`packages/vantera_domain/lib/src/osm.dart`.

## Sources

### OpenStreetMap — the whole of the launch data set

| | |
|---|---|
| Endpoint | Overpass API (`overpass-api.de`, falling back to `overpass.kumi.systems`) |
| Licence | **ODbL 1.0** |
| Attribution | `© OpenStreetMap contributors` |
| Carried as | `service_points.source = 'osm'`, `service_points.licence = 'ODbL-1.0'` |
| Refresh | Monthly per region, plus an out-of-cycle run when a launch market is added |
| Planet path | OSM data files, not the live API — see `docs/data/worldwide-service-pipeline.md` |

Planet-scale ingestion never touches Overpass: Geofabrik `.osm.pbf`
(planet or regional splits) or BBBike city extracts, tag-filtered to
VANTERA scope (`osmium tags-filter` at planet scale,
`tool/pbf_extract/extract.js` for small extracts), then normalised by the
same `ingest_services.dart --from` + `recordFromElement` as the Overpass
path. One normalisation, two input shapes — they cannot drift apart.

**Obligations, and how each is met.**

- *Attribution.* ODbL requires the credit to reach the **user**, not just the
  repository. The line rides on every row (`licence`) and on the bundle manifest
  (`attribution`), and it is rendered in two places: the map's attribution
  control, and the service detail screen. It survives a row being shown three
  weeks after the bundle it arrived in was deleted, which is why it is a column
  and not a build-time constant.
- *Share-alike.* ODbL's share-alike bites on a **Derivative Database**. Our
  bundle is one: it is OSM data, normalised. The bundles the ETL produces are
  therefore publishable under ODbL, and the build writes them to a path we are
  willing to publish from. What share-alike does **not** reach is user
  contributions stored separately (`service_reports`) — those are a Collective
  Database alongside it, kept in their own table for exactly this reason. Do
  not merge community confirmations back into `service_points` rows sourced
  from OSM without revisiting this paragraph.
- *Rate limits and courtesy.* One request per region per run, a real
  `User-Agent`, a 4-minute client timeout, and mirrors tried in order. The ETL
  is not run from CI on a schedule against the public API.

**What is deliberately not ingested.**

- Anything scraped from a commercial aires app or database. Those are protected
  compilations and the licence is not compatible, whatever the data "looks like".
- `amenity=fuel` without `fuel:lpg=yes`. An ordinary fuel station is not a
  propane stop, and offering one is a wasted detour ending at a locked pump.
- Any tap tagged `drinking_water=no`. This is the single most consequential
  filter in the normaliser and it has its own test.

### Community contributions

Stored in `service_reports`, never merged into the OSM-sourced row. Not
published, not redistributed, and — until the moderation service exists — never
shown to any user but their author. See
`docs/adr/0015-community-contributions-and-moderation.md`.

## Coverage

Coverage is a function of OSM mapping density, which is wildly uneven, and
pretending otherwise in the UI is how a user concludes the app is broken rather
than that the data is thin.

| Market | Status | Notes |
|---|---|---|
| France | Launch | Densest aires coverage in Europe; `sanitary_dump_station` is well adopted. |
| Germany, Netherlands, Belgium | Launch | Good Stellplatz coverage. |
| Spain, Portugal | Launch | Good on the coasts, thin inland. |
| Italy | Launch | Uneven; the north is well mapped, the south is not. |
| UK, Ireland | Launch | Sparse — few formal aires exist to map. Expect the empty state to be common. |
| Scandinavia | Not launched | Mapped, but seasonal access is not, and a closed winter stop is worse than no stop. |
| Outside Europe | Sampled, not launched | Real OSM data proven in staging (Bremen 254, DC 247, Tokyo 1659 stops — see `docs/data/worldwide-service-pipeline.md`), but no coverage claim is made. DC has no mapped dump stations; Tokyo is fountains plus a thin scatter. |

The honest empty state is a shipped feature, not a fallback: where a downloaded
region contains no stops for the selected resource, the map says so and names
the region, rather than showing a plausible-looking blank map.

## Refresh cadence

- **Monthly**, per region, run manually.
- Records upsert on a **stable id** (`osm:node/123456`), so a refresh updates
  in place. A run that minted new ids would duplicate the entire data set every
  month; `osm_test.dart` asserts id stability.
- A row that disappears from a refresh is **not** deleted — it is left alone.
  An element vanishing from OSM usually means a retag, not a demolition, and
  deleting on absence would empty the map the first time an Overpass query
  timed out mid-response.

## Running it

```sh
# Live, against Overpass.
dart run tool/ingest_services.dart \
  --region "Nouvelle-Aquitaine" --bbox 44.0,-1.5,46.0,1.5 \
  --out build/services/nouvelle-aquitaine.ndjson

# Offline, from a saved response — this is what CI does.
dart run tool/ingest_services.dart \
  --region test --bbox 44,-1,45,0 \
  --from test/fixtures/overpass_sample.json --out -

# Planet-scale, from a data file — same normaliser, no Overpass involved.
# (Full procedure in docs/data/worldwide-service-pipeline.md.)
node tool/pbf_extract/extract.js \
  --in build/extracts/bremen-latest.osm.pbf --out build/extracts/bremen.elements.json
dart run tool/ingest_services.dart \
  --region bremen --bbox 52.9,8.0,53.7,9.1 \
  --from build/extracts/bremen.elements.json --out build/services/52.9,8.0,53.7,9.1.ndjson
```

The bundle is newline-delimited JSON: manifest first, then one record per line,
so the app can stream a 40,000-stop region into SQLite without holding it in
memory. The format is versioned (`format: 1`); a reader that does not recognise
the version refuses the file rather than guessing at it.
