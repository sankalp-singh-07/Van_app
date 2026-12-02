# P19/P20 · the device checklist

`test/surface_contract_test.dart` asserts the strings that hold Dart, Swift and
Kotlin together, and
`packages/vantera_domain/test/surface_snapshot_test.dart` asserts the four
states of the payload. Neither can render a native widget: WidgetKit needs
Xcode, Glance needs a launcher. This is the part that has to be walked on a
device, and it is short because everything decidable was pushed into the
payload.

## Setting each state

The states are the payload's, so they are reachable by driving the app rather
than by building a debug flavour:

| State | How |
|---|---|
| `empty` | Fresh install, stop before choosing a rig |
| `estimated` | Finish onboarding, log nothing |
| `measured` | Log fills until the estimator converges (~6 intervals) |
| `locked` | Let the trial expire, or dismiss the paywall (`E5`) |
| stale | Set the number, then move the device clock forward 7 h without opening the app |

## The matrix

Each cell: **the number is right, and if it is more than six hours old the age
is on screen.** That second half is the one that fails silently.

| Surface | empty | estimated | measured | locked | stale |
|---|---|---|---|---|---|
| iOS small | prompt, no zero | `est.` under hero | bare hero | dimmed + "frozen · age" | age under hero |
| iOS medium | prompt + explanatory line, no rings | rings, `est.` | rings | rings dimmed | timestamp already present |
| iOS Lock Screen circular | `—` | ring + `Nd` | ring + `Nd` | ring + `Nd` | ring + `Nd` |
| iOS Lock Screen inline | "Set up your van" | `hero · binding` | `hero · binding` | `hero · binding` | `hero · age` |
| Live Activity | never runs | only under 12 h | only under 12 h | never runs | age in trailing slot |
| Dynamic Island (compact/expanded/minimal) | never runs | tinted dot + hero | tinted dot + hero | never runs | age in expanded trailing |
| Android 2×2 | prompt | hero + `· est.` | hero | hero | age in header |
| Android 4×2 | prompt | hero + bars | hero + bars | hero + bars | age in header |
| Ongoing notification | not posted | hero + binding | hero + binding | hero + binding | — |
| Watch circular / corner | `—` | ring + `Nd` | ring + `Nd` | ring + `Nd` | ring + `Nd` |
| Watch rectangular | prompt | hero + binding | hero + binding | hero + binding | + age line |

Also check, once, on each platform:

- **Locked device.** The Lock Screen accessories and the Live Activity render
  without unlocking, and neither leaks anything the notification set does not.
- **Aeroplane mode, cold.** Kill the app, enable aeroplane mode, reboot. Every
  surface still shows its last number with its age. Nothing here is
  server-dependent and this is where that is proven.
- **Both notification switches off.** The ongoing notification is gone within
  the session (ADR 0016's global off takes it down too).

## Timing

| Criterion | How to measure |
|---|---|
| Widget updates within 60 s of a log entry | Log a fill with the widget visible on a second screen; `SurfaceSync` debounces 2 s, so the observed lag is the OS's reload latency |
| Refresh stays inside the OS budget over 24 h | iOS: Xcode → Devices → widget reload count in the extension's energy log. Android: `adb shell dumpsys jobscheduler \| grep -A5 vantera`. The app pushes only when `rendersSameAs` says the face changed, so a normal day should be single-digit reloads |

If the 24-hour count is high, the suspect is `SurfaceSnapshot.rendersSameAs` —
something in the payload is changing that nobody can see. The gauge fractions
are quantised to 1 % for exactly this reason; the next candidate is a label
that re-renders with a different rounding.

## Known ceilings

- Android mini gauges are **bars, not arcs**. Glance has no vector primitives.
  Marked `ponytail:` in `VanteraWidget.kt`; the upgrade is a pre-rendered
  Bitmap set. Do not file this as a bug against the design — file it against
  that comment.
- Watch is read-only. No quick log; see ADR 0017.
- CarPlay and Android Auto are not built. See ADR 0017.
