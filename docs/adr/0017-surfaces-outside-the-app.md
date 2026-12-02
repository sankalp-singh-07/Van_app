# 17. Surfaces outside the app: one frozen snapshot, four renderers

Date: 2026-08-09

## Status

Accepted. Extends ADR 0016 (notifications). Constrains P21 (identity) and
P22 (backend), which are the prerequisites for the two surfaces deferred here.

## Context

P19 and P20 put the number in nine places the Flutter engine does not run:
a WidgetKit extension, a Live Activity, a Lock Screen accessory, a Glance
widget in the launcher's process, an ongoing Android notification, an App
Intent that answers with the app closed, a quick settings tile, a launcher
shortcut, and a watch complication.

Every one of them needs the same fact — how long you can stay, and what runs
out first — and not one of them can call `computeAutonomy`. Three questions
followed.

**Where the number is computed.** A widget could read the database and run the
model itself. WidgetKit would need a Swift port; Glance would need a Kotlin
one. Two ports of a model whose whole value is that it is right.

**How a surface knows the number is still true.** A widget renders whatever it
was last handed for as long as the OS decides, which can be hours. A Live
Activity outlives the app's ability to update it. A complication on a watch
that has been out of range since Tuesday shows Tuesday's number.

**Which surfaces are worth building at all.** P20 names five, one of them
explicitly as an evaluate-and-decide.

## Decision

**One frozen snapshot, pushed.** `SurfaceSnapshot` (in `vantera_domain`) is the
model's output rendered to strings — the hero, the constraint line, four gauge
fractions and their labels — plus a state and a timestamp. `SurfaceSync` pushes
it on every model change, debounced by two seconds, through `home_widget` into
the App Group on iOS and SharedPreferences on Android. Swift and Kotlin decode
it and lay it out. Neither computes anything, and
`packages/vantera_domain/test/surface_snapshot_test.dart` is where the four
states are actually tested.

The cost is that a widget cannot update while the app has never run. That is
correct: before the app has run there is no van and nothing to say.

**The timestamp is not optional.** There is no constructor for a snapshot
without `updatedAt`, `kSurfaceStaleAfter` travels in the payload so all three
languages agree on the threshold, and every renderer shows the age past it —
including the Lock Screen inline accessory, which drops the constraint line to
make room. Six hours, because the model moves on the scale of days and a
timestamp on a number that is still correct trains people to ignore
timestamps.

**Live Activity only inside twelve hours.** `shouldRunLiveActivity` is the
gate, it lives in Dart, and the Swift never second-guesses it — an activity the
app did not start is one nobody can end. Twelve hours is one sleep plus a
morning: long enough to still act on, short enough that a persistent island is
not ambient decoration.

**Every system surface is a URL.** Siri, App Actions, the tile, the launcher
shortcuts and a widget tap all resolve to `vantera:///log?action=…` or
`vantera:///home`, handled by the router that already existed. No surface gets
a bespoke channel. The one exception is "what's my autonomy", which is answered
natively from the App Group without launching the app — that is the entire
reason the snapshot is a serialised value rather than a live provider.

**An intent never writes a log entry.** `LogIntent` opens the sheet at the
amount step with the action chosen. A log is what the estimator learns from,
and committing a capacity the user never saw because Siri misheard "grey" as
"fresh" would teach the model a fill that did not happen, with no undo on the
Lock Screen.

**The Android ongoing notification is its own switch.** Not a mode of the
operational category: it is silent, it never buzzes, and someone who wants no
interruptions may still want the number pinned to the shade. It is off by
default and the global off in ADR 0016 takes it down with everything else.

**CarPlay and Android Auto are deferred.** A map of service points on a head
unit is genuinely compelling and is not a small thing: CarPlay's map template
cannot host `maplibre_gl`, so it means a second, native renderer for the same
tiles, a second search UI under a driving-safety review, and a CarPlay
entitlement from Apple that is granted per-app on request. The compelling
version is a project; the version that fits in P20 is a list of names and
distances, which is worse than the phone in the cradle. Revisit when the
service-point data has been in front of real users for a season and we know
which of the two they actually reach for.

**Watch quick-log is deferred; the complication is not.** The complication is
read-only, fed over `WCSession.updateApplicationContext` — latest-value-wins,
which is what a readout wants. Logging from the wrist means a write from a
second device into the log the estimator learns from, which needs an identity
(P21) and a reconciliation path (P22). A complication that reads but cannot
write is complete and honest. One that writes into a database it cannot
reconcile is not.

## Consequences

- The rendered state × size matrix cannot be asserted in `flutter test` —
  neither native widget compiles without Xcode and the Android SDK. The strings
  that hold the three languages together *are* asserted, by
  `test/surface_contract_test.dart`, because their failure mode is a widget
  that silently never refreshes. The rendering itself is a device checklist:
  `docs/qa/surface-matrix.md`.
- The iOS widget extension, the Live Activity and the watch app are three Xcode
  targets that have to be written into `project.pbxproj` on a Mac. The sources,
  entitlements and Info.plists are in the repo; `tool/ios_wire_targets.rb`
  writes the targets, and `docs/qa/ios-widget-setup.md` is the runbook.
- Glance is the first Compose dependency in the Android build. It is scoped to
  the widget; nothing in the app renders through it.
- The Android mini gauges are bars, not the design's 270° arcs. Glance has no
  vector primitives, so an arc means a Bitmap per resource per refresh on the
  launcher's thread. Marked `ponytail:` in `VanteraWidget.kt` with the upgrade
  path.
