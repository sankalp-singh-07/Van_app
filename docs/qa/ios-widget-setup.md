# iOS: adding the widget, Live Activity and Watch targets

The Swift sources, entitlements and Info.plists for P19/P20 are in the repo,
and so is the target wiring: `tool/ios_wire_targets.rb` writes the Xcode
targets, build settings, embed phases and font resources that used to be a
half hour of clicking. What is left on the Mac is the two things only Apple
can do — the App Group registration and code signing — and one build.

## 0. What already exists

```
ios/VanteraShared/VanteraSnapshot.swift          decode + palette + age label + Deeplink
ios/VanteraShared/VanteraActivityAttributes.swift  the Live Activity's shape
ios/VanteraWidget/VanteraWidget.swift            small, medium, Lock Screen
ios/VanteraWidget/VanteraLiveActivity.swift      Live Activity + Dynamic Island
ios/VanteraWidget/VanteraWidgetBundle.swift      the extension's @main
ios/VanteraWidget/Info.plist + .entitlements
ios/VanteraWatch/VanteraWatchApp.swift           watch app + WCSession receiver
ios/VanteraWatch/VanteraComplication.swift       the complication's @main
ios/VanteraWatch/WatchStore.swift                the App Group both watch targets share
ios/VanteraWatch/Info.plist, Complication-Info.plist, .entitlements
ios/Runner/SurfaceChannel.swift                  app side of the Live Activity
ios/Runner/WatchBridge.swift                     app side of WCSession
ios/Runner/VanteraIntents.swift                  Siri / Spotlight / Shortcuts
ios/Runner/Runner.entitlements
tool/ios_wire_targets.rb                         writes all of it into Runner.xcodeproj
```

Every deep link a surface emits goes through `Deeplink.url`, which reads the
flavor's scheme out of the target's Info.plist — the Swift twin of
`BuildConfig.DEEP_LINK_SCHEME`, and `test/surface_contract_test.dart` holds
both sides to it.

## 1. Register the App Groups

On developer.apple.com → Identifiers → App Groups, create three:

```
group.com.vantera.app
group.com.vantera.app.dev
group.com.vantera.app.staging
```

Three because the suffixed bundle ids are separate apps as far as iOS is
concerned. A dev build writing into prod's container would put a test van's
number on the real home screen — which is exactly the failure
`SurfaceBridge.appGroupId` exists to prevent, and it only works if the
containers actually exist.

## 2. Run the wiring script

```sh
gem install xcodeproj                      # once, if the require fails
DEVELOPMENT_TEAM=ABCDE12345 ruby tool/ios_wire_targets.rb
```

(Leave `DEVELOPMENT_TEAM` off to pick the signing team in Xcode instead.)
The script refuses to run twice, so a botched project is recovered with
`git checkout ios/Runner.xcodeproj` and a re-run. It creates:

- **Runner** additions: `SurfaceChannel`, `WatchBridge`, `VanteraIntents` and
  the two `VanteraShared` files in Compile Sources; `Runner.entitlements`;
  `APP_GROUP_ID` per configuration. The shared files are members of both the
  app and the extension on purpose — ActivityKit matches the attributes type
  by *name* across the two processes, so both targets have to compile it.
- **VanteraWidget** (iOS 16.0): the widget bundle plus the three fonts from
  `packages/vantera_ui/assets/fonts/` as resources — without them the hero
  number renders in a non-tabular system font and the digits jitter. The Live
  Activity is availability-guarded to 16.1/16.2 in code, so the widget still
  ships to 16.0.
- **VanteraWatch** (watchOS 9.0): the watch app, bundle id
  `<flavor app id>.watchkitapp`, companion id set per flavor.
- **VanteraWatchComplication**: the accessory families, reusing `SurfaceEntry`,
  `Ring` and `InlineView` from `VanteraWidget.swift` rather than re-drawing
  them. It shares the flavor's App Group with the watch app — the complication
  is its own process, and the group is how the snapshot crosses that last hop.
  (App Groups still do not cross *devices*; phone → watch is `WCSession`, see
  `WatchBridge` and ADR 0017.)

All three new targets take `Flutter/{Debug,Release}.xcconfig` as base
configuration so their `CFBundleShortVersionString`/`CFBundleVersion` track
the app's `FLUTTER_BUILD_NAME`/`FLUTTER_BUILD_NUMBER` automatically.

The watch complication is **read-only**. Quick-log from the wrist is deferred
to after P21/P22; the reasoning is in ADR 0017.

## 3. Verify

```sh
flutter test test/surface_contract_test.dart
flutter build ios --flavor dev --debug
```

Then on a device, walk `docs/qa/surface-matrix.md`.

## Known ceilings

- The watch app has no icon asset catalog yet; a debug build runs, but App
  Store validation will want one. Regenerate via `tool/gen_icons.py` when the
  name stops being a placeholder.
- Watch surfaces fall back to the system monospaced font — the JetBrains Mono
  resources are only bundled into the phone widget, matching the fallback
  built into `V.mono`.

## The failure modes, and what they look like

| Symptom | Cause |
|---|---|
| Widget stuck on "Set up your van" forever | App Group not registered on developer.apple.com, or missing from one of the two targets. Both sides must resolve to the *same* string. |
| Widget shows a number but never updates | `kind` in `VanteraWidget.swift` no longer matches `SurfaceBridge.kIosWidgetKind`. The contract test catches this. |
| Live Activity never appears | `NSSupportsLiveActivities` missing from `Runner/Info.plist`, or the attributes file is not a member of both targets. |
| Hero digits jitter as the number changes | The fonts are not in the widget target's Copy Bundle Resources. |
| Widget tap opens the wrong flavor's app | A surface bypassed `Deeplink.url` with a literal scheme. The contract test catches this too. |
| Siri answers "Vantera isn't set up" with the app installed and used | `VanteraIntents.swift` not in the Runner target, or `AppGroupId` missing from `Runner/Info.plist`. |
| Complication blank on the watch | The watch app has never been launched once (`isWatchAppInstalled` gates the send), or the watch targets lost their shared App Group. |
