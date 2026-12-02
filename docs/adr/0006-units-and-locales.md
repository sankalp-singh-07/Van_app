# 6. Units, locales and the Measure type

Date: 2026-08-09

## Status

Accepted.

## Context

The unit toggle was two buttons, `'L'` and `'gal'`, and a `× 0.264` in
`VanState.vol`. Three things were wrong with it:

- **0.264 is the US gallon.** UK van-lifers — a large share of the audience for
  a van built on a Ducato — would have been shown numbers 20 % out, in a unit
  labelled with the same word.
- **The conversion lived at the call site.** Any code path that forgot to call
  `vol()` printed litres to a user who had asked for gallons, and nothing in the
  type system noticed.
- **Everything else was hand-rolled**: a `const _months` list, a regex
  thousands-grouper, and a `d MMMM`-shaped date built by string interpolation.
  All three are wrong outside `en`.

## Decision

### `Measure`: a number that knows its unit and its precision

Quantities crossing a boundary are a `Measure` — a value, a `Unit`, and a
`step`. Storage and arithmetic stay canonical (litres, kilograms, watt-hours,
Celsius, kilometres), and `VanState`'s fields say so in their names:
`freshLitres`, `greyLitres`, `bottleKg`, `batteryAh`, `solarW`. Nothing called
`fresh` crosses a boundary any more.

`Measure.to` is the only conversion in the codebase and it runs on the way to a
string. Converting inside the model would bake rounding error into the
arithmetic and make the unit toggle change the answer.

**The `step` field is the rounding policy.** It is the resolution of the source
value — 5 L for a tank picked off a 5 L slider, 0.1 L for a computed rate — and
it converts alongside the value. The formatter shows exactly as many decimals as
the converted step justifies. That is what makes "100 L" render as "26 gal" and
not "26.42 gal": the user never entered anything to 40 mL, so the app must not
imply they did. Rounding happens once, at the end, on the converted number.

### Three unit systems, not two

| | Volume | Mass | Temperature | Distance |
| --- | --- | --- | --- | --- |
| Metric | litre | kg | °C | km |
| US | US gallon | lb | °F | mile |
| UK | **imperial gallon** | **kg** | **°C** | mile |

The UK row is the reason this is an enum and not a boolean. Britain buys petrol
in litres, propane in kilograms, reads the forecast in Celsius, drives in miles,
and still talks about gallons — imperial ones, 20 % larger than American ones. A
metric/US toggle gets three of those five wrong.

Energy is watt-hours everywhere. Nobody sells a US amp.

The stored column keeps its old `'L'` / `'gal'` values readable:
`UnitSystem.parse` maps them, so no data migration was needed for a column whose
legacy values are unambiguous.

### `intl` owns dates and numbers

`fmtHours`, `daysText`, `comma`, `fmtDate` and `dayNames` are gone, replaced by
one `Formats` class carrying a locale and a unit system — the two facts that
decide every string in the app. `NumberFormat` groups thousands, `DateFormat`
names months and weekdays. `bootstrap` calls `findSystemLocale` and
`initializeDateFormatting` before the first frame.

A test walks `lib/` and `packages/` and fails on a hardcoded month name, a
hand-rolled thousands regex or a literal weekday list. The acceptance criterion
is enforced, not just documented.

### "Something else" is a real path

The rig picker's last entry used to be a dead end. It now shows a four-field
form — wheelbase, roof height, kerb weight, GVWR — validated by `Rig.validate`
against plausible ranges, plus the cross-field rule that GVWR must exceed kerb
weight. A 400 mm wheelbase or a zero payload would otherwise flow into the
model and come back out as a confident number.

A manually entered rig takes precedence over `rigIdx`, so tapping back into the
picker and out again does not lose it, and the caption changes from "confirmed
from factory data" to "your figures — check them against your V5C or title".

## Consequences

- `computeAutonomy` now takes a `Formats`. It builds display strings, so it
  needs the locale and system; the alternative was returning structured data and
  formatting in the UI, which would have moved the "show your work" strings away
  from the formulas that produce them.
- `vantera_domain` depends on `intl`. It is still pure Dart with no Flutter
  import, so `dart test` still runs it.
- Wheelbase and roof height are **not** `Measure`s. They are quoted off a
  factory spec sheet in millimetres in every market this app ships to, and are
  never measured by the user; converting them would be motion, not value.
- The `step` mechanism cannot express significant figures, only a fixed
  resolution. That is enough for tanks, rates and bottle weights, and if a
  quantity ever needs true sig-figs this is where it goes.
