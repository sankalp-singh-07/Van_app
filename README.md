# VANTERA

An offline-first autonomy tracker for van dwellers. It answers one question —
**how long can you stay out?** — and shows the answer as a single number
(`3d 18h`), derived from your fresh water, grey water, battery and propane
against how fast you actually use them.

The product thesis is that the binding constraint is rarely the one people
expect. Most van builds are sold on solar and battery; most trips actually end
because the grey tank is full. The app exists to say which one binds *for you*,
and to keep saying it as you log real fills and dumps.

> **The name is a placeholder.** "Vantera" and the application id
> `com.vantera.app` are stand-ins and will be renamed before any store
> listing. The rename touches `android/app/build.gradle.kts`, the
> `MainActivity.kt` package and path, and six `PRODUCT_BUNDLE_IDENTIFIER`
> entries in `ios/Runner.xcodeproj/project.pbxproj`.

## Status

Early. The screens are real and the autonomy arithmetic is real; most things
downstream of onboarding are still prototype. `prompts.md` is the build
program — P1 through P34 across nine phases — and tracks exactly what is real
versus what is theatre.

## Requirements

- Flutter **3.44.8** (pinned in `.fvmrc`; `fvm use` if you have FVM)
- JDK 17 for Android builds
- Xcode for iOS builds (the iOS flavor configuration cannot be built on Windows —
  CI verifies it on a macOS runner)

## Running

The app has three flavors. They use different application ids, so all three
install side by side on one device.

```bash
flutter run --flavor dev      -t lib/main_dev.dart       # Vantera Dev
flutter run --flavor staging  -t lib/main_staging.dart   # Vantera Staging
flutter run --flavor prod     -t lib/main_prod.dart      # Vantera
```

There is no unflavored build — `flutter run` on its own fails on Android by
design, so nothing ships without an explicit environment.

| Flavor  | Application id           | Display name    | Icon        |
| ------- | ------------------------ | --------------- | ----------- |
| dev     | `com.vantera.app.dev`     | Vantera Dev     | lime band   |
| staging | `com.vantera.app.staging` | Vantera Staging | orange band |
| prod    | `com.vantera.app`         | Vantera         | unbadged    |

## Building

```bash
flutter build apk --debug --flavor dev
flutter build ios --debug --no-codesign --flavor dev   # macOS only
```

Release signing reads `android/key.properties` (gitignored). When it is
absent the build falls back to the debug key so a fresh clone still builds:

```properties
storeFile=/absolute/path/to/upload-keystore.jks
storePassword=…
keyAlias=upload
keyPassword=…
```

### Icons

Every launcher, notification, splash and iOS app icon is generated from the
mark's geometry (source SVGs in `design/logo/`):

```bash
python tool/gen_icons.py   # requires Pillow
```

Re-run it after the rename — it rewrites all three flavors on both platforms.

## Testing

```bash
# The dart-define is not optional. `appFlavor` defaults to prod and tests do
# not run `bootstrap`, so `syncApiProvider` asserts without a backend URL —
# the value is never dialled, it only has to be non-empty.
flutter test --dart-define=VANTERA_API_URL=https://api.invalid
(cd packages/vantera_domain && dart test)       # domain, no Flutter SDK
flutter analyze --fatal-infos                   # must be clean
dart run tool/check_sizes.dart                  # structural limits
dart format --set-exit-if-changed --output=none lib test
```

On Windows a killed run can leave `flutter_tester` holding
`build/native_assets/windows/sqlite3mc.dll`, and the next `flutter test` fails
to delete it before it starts a single test. Kill the strays and retry.

`test/flow_test.dart` walks the entire arc — cold open → reveal → tune →
paywall → home → log — by tapping visible labels. Since ADR 0024 the paywall
is a wall rather than a suggestion, so the walk only reaches home by buying;
its sibling case takes the other branch and asserts the gate. It is deliberately written against
user-visible text rather than widget structure, so it survives refactors and
fails on behaviour changes. If a refactor requires editing it, the refactor
changed behaviour.

## Architecture

Feature-first, with the domain and design system extracted as packages.

```
packages/
  vantera_domain/    pure Dart, zero Flutter imports — VanState, computeAutonomy,
                     formatters. Runs under `dart test` with no Flutter SDK.
  vantera_ui/        design system: tokens (C), typography, the widget
                     vocabulary, and the bundled Inter / JetBrains Mono weights.
lib/
  main.dart          MaterialApp.router + bootstrap(); dark theme
  main_{dev,staging,prod}.dart   flavor entry points
  flavor.dart        Flavor enum — the seam a backend config drops into
  app/               router (go_router), providers (Riverpod), toast
  data/              Drift schema, migrations, HTTP clients
  repo/              the only things that touch the database
  notify/            the single seam onto the OS notification scheduler
  features/<name>/presentation/   one widget per screen
tool/check_sizes.dart  CI gate: no file >400 lines, no class >150
design/              design-canvas exports; the Screen Board is the spec
docs/adr/            architecture decision records
prompts.md           the build program (P1–P34)
```

Three rules hold this together:

1. **`vantera_domain` never imports Flutter.** The autonomy arithmetic is the
   product; it is testable without a UI toolkit, and CI proves it by running
   `dart test` there directly.
2. **Screens read state from providers, never from each other.** No screen owns
   another screen's data.
3. **Every screen is addressable.** `Routes` lists them; deep links
   (`vantera://log`, `vantera://service/<id>`) land on real screens.

Design exports in `design/` are the source of truth for visual work — the
Screen Board codes (`B1`–`H3`) are referenced throughout `prompts.md`.

### Deep links

Each flavor gets its own scheme so three installs don't collide:

| Flavor  | Scheme              |
| ------- | ------------------- |
| dev     | `vanteradev://`     |
| staging | `vanterastaging://` |
| prod    | `vantera://`        |

```bash
adb shell am start -a android.intent.action.VIEW -d "vanteradev://log"
```

## CI

`.github/workflows/ci.yml` runs on every PR: format + analyze, tests, an
Android debug build per flavor, and an iOS debug build per flavor on macOS.
Commit messages are linted against Conventional Commits.

**Manual step, not in version control:** branch protection on `main` requiring
`analyze`, `test`, `build-android` and `build-ios` to pass. Set it under
Settings → Branches → Add rule. Nothing in the repo can enforce this for you.
