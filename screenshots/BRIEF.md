# VANTERA — App Store screenshot brief

Everything Claude Design needs to build the store set. No device, no simulator:
the screen images in `raw/` are the real app, rasterised on this Windows box by
`test/aso_shots_test.dart`.

## Regenerating the source screens

```bash
flutter test test/aso_shots_test.dart --tags aso --run-skipped --update-goldens \
  --dart-define=VANTERA_API_URL=https://api.invalid
```

Writes `screenshots/raw/*.png` at **1179 × 2556** (393 × 852 pt @3×). Ignore the
two "failing" tests — the assertion fires in teardown, after the PNG is written
(a pending `home_widget` platform-channel timer). Every file lands.

Unlike the golden matrix, these render `subscribed`, with a seeded location, a
seeded week of live sun and 120 days of fills and dumps — so the gauges say
*measured*, not *estimated*, and no screen shows an empty state.

## Canvas

| Slot | Pixels | Notes |
| --- | --- | --- |
| iPhone 6.9" | **1320 × 2868** | build at this size; it is the one App Store Connect requires |
| iPhone 6.5" | 1242 × 2688 | optional, downscale from the above |

Portrait only. Up to 10 per slot; ship 5.

## Palette

Straight off `packages/vantera_ui/lib/src/tokens.dart`:

| Role | Hex |
| --- | --- |
| **Canvas background** | `#E4FF54` — the brand accent, acid lime |
| **Headline text** | `#0B0D0E` — near-black, the app's own background |
| Device frame | black |
| Accent for callouts | `#0B0D0E` on lime, or lime on black |

The app UI is near-black. Putting it on lime is the highest-contrast pairing
available and the phone reads as a black slab floating on brand colour — which
is what has to survive at thumbnail size. **Do not** use a dark canvas: the
screens would disappear into it.

Resource hues, if a callout needs one: water `#4CC9E8`, grey `#8A7FA8`, power
`#E4FF54`, propane `#FF9E4A`.

## Typography

Inter Black / SF Pro Display Black. Uniform across all five — same font, same
sizes, same weight, same baseline.

- **Line 1** — the verb. Biggest thing on the canvas, uppercase, centred.
- **Line 2** — the rest. Clearly smaller, still heavy, uppercase, centred.

Text lives in the top ~22% and stays inside the centre 70% of the width.

## Layout

Device sits high, overlapping the headline block, and **bleeds off the bottom
edge** — the phone is deliberately cropped. Centred horizontally. Photorealistic
iPhone frame, consistent across all five.

**The screens have no status bar** — widget-test rasters carry no system chrome.
Draw one: 9:41, full signal, full battery, white glyphs on the near-black UI.

## The five

Ordered. Screenshot 1 carries the most weight.

### 1 — KNOW / HOW LONG YOU CAN STAY OUT
`raw/home.png`

The dashboard: `5d 14h` in lime, four resource gauges, the MODEL MATURED card.
This is the single reason anyone installs the app, so it goes first.

*Breakout:* the four-gauge row (H₂O · GRY · PWR · LPG), scaled up and pushed
past both edges of the frame with a drop shadow. It is the one panel that says
"four things are being tracked" without any reading.

*Known blemish:* the "Nearest grey dump — no stops cached" row sits low on the
screen; crop below the gauges or let the frame's bottom bleed swallow it. The
`OFFLINE · 68 TO SYNC` pill is fine — offline is the pitch, not a fault.

### 2 — SEE / WHAT RUNS OUT FIRST
`raw/reveal.png`

The reveal: the arc gauge, `3d 18h`, and **"Grey water runs out first. Not
power. Most people get this wrong."** That line is the product's whole thesis
and the sharpest differentiator against every solar-and-battery app.

*Breakout:* none. The screen is already one clean idea; anything added competes.

### 3 — PLAN / THE WHOLE WEEK AHEAD
`raw/forecast.png`

Seven days, each with real sun-hours and temperature, the day the constraint
flips, and "Dump grey today."

*Breakout:* the THE PLAN card at the top, enlarged past both frame edges.

### 4 — TUNE / THE BUILD BEFORE YOU BUY
`raw/tune.png`

Sliders for grey water, battery and solar with the number responding live —
"Move anything. The number follows."

*Breakout:* the `OFF-GRID FOR 5d 14h` card. *Secondary:* one small curved arrow
from a slider to the number, showing cause and effect. Nothing else.

### 5 — LOG / A FILL IN ONE TAP
`raw/log.png`

The quick-log sheet over the dimmed dashboard: four colour-coded 56pt targets.

*Breakout:* the "Filled fresh water" row, enlarged and popped out.

## Also available in `raw/`

`explain.png` (the arithmetic, shown), `regions.png` (offline downloads),
`resource_grey.png`, `resource_power.png`. Swap any of these in if one of the
five underperforms.

**Not capturable this way:** the map tab. `maplibre_gl` is a platform view and
renders nothing in a widget test. If a map screenshot is wanted, take it from
`design/VANTERA Screen Board.dc.html` (screen G1) or on a real device.

## Rules for the set

- Same font, sizes, background and device rendering on all five — they are read
  side by side, and drift reads as amateur.
- Flat lime background. No gradients, no glows, no radial light.
- Breakout panels keep their on-screen orientation — enlarged and pushed past
  both frame edges with a drop shadow, never rotated or angled.
- Every element must come from the app or explain the headline. Nothing
  decorative.
