// P26 · the performance budgets, in one place.
//
// They are here, in a plain Dart file with no imports, because three different
// things assert them and none of them can import the others: the integration
// driver runs on the host under `flutter drive`, `check_budgets.dart` runs
// under `dart run` against build artifacts, and the CI workflow quotes the
// numbers in its own step names. A budget that exists in three copies is a
// budget that is enforced at three different values within a year.
//
// Every number is measured on the CI reference device — an API 26 x86_64
// emulator on a `pixel_2` profile, deliberately the slowest thing CI runs.
// A budget that only passes on a fast machine says nothing about the
// 2019-class Android the product is aimed at.
library;

/// A 60 fps frame is 16.67 ms of build *and* 16.67 ms of raster. Either going
/// over is a stutter the user sees.
const frameBudgetMs = 16.667;

/// Per-timeline frame budgets, keyed by the `reportKey` the device-side test
/// hands to `watchPerformance`.
///
/// Asserted on the 90th percentile, not the maximum: the first frame after a
/// route push includes shader warm-up and one-off allocation that no amount of
/// tuning removes, and a max-based budget becomes a flaky test that gets
/// disabled within a month.
const frameBudgets = <String, ({double buildP90Ms, double rasterP90Ms})>{
  // P8 · the one animation the product is built around.
  'reveal_timeline': (buildP90Ms: frameBudgetMs, rasterP90Ms: frameBudgetMs),

  // The home screen is four gauges, a hero number and a strip. It has no
  // excuse for a dropped frame.
  'home_scroll': (buildP90Ms: frameBudgetMs, rasterP90Ms: frameBudgetMs),

  // The log list is the only unbounded list in the product. Raster gets a
  // little more room because a long list re-rasterises real tiles on a fling;
  // build does not, because build time is ours.
  'log_scroll': (buildP90Ms: frameBudgetMs, rasterP90Ms: 20.0),
};

/// Cold start to the first rasterised frame, from `flutter run
/// --trace-startup --profile`, which writes `build/start_up_info.json`.
///
/// This is measured by the SDK rather than by a test because a test cannot
/// observe its own process starting. 2500 ms on the reference emulator is
/// roughly 900 ms on a real mid-range phone — the point at which a user starts
/// wondering whether the tap registered.
const coldStartMs = 2500;

/// Peak Dart heap during the arc, in megabytes. Guards the map: tile and image
/// caches are where a Flutter app quietly doubles its footprint and starts
/// getting killed in the background, taking the user's place in the flow
/// with it.
const heapCeilingMb = 220;

/// Release artifact ceilings, in megabytes.
///
/// A van dweller installs this on a metered connection, often on a phone with
/// no space left. The number is the per-device download: the arm64 split APK
/// Play serves, not the universal APK that carries all three ABIs.
const apkCeilingMb = 45;
const ipaCeilingMb = 60;

/// P26's headline metric: battery drain per day with background BLE and
/// location active, as a percentage of a full charge.
///
/// This is the number that decides whether the app stays installed. It cannot
/// be asserted in CI — it needs 24 hours and real hardware — so it is measured
/// by hand against `docs/qa/battery-measurement.md` and recorded there. The
/// constant lives here so the procedure and the budget cannot drift apart.
const batteryPercentPerDay = 4.0;
