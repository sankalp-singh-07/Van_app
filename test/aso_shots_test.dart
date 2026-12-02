@Tags(['aso'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/notify_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/geohash.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/notify/gateway.dart';
import 'package:vantera/repo/forecast_repo.dart';
import 'package:vantera/repo/log_repo.dart';
import 'package:vantera/repo/map_region_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

import 'subscribed.dart';

/// Marketing screen captures, written to `screenshots/raw/`.
///
/// Not a test — a renderer. It exists because App Store screenshots otherwise
/// need a device or a simulator, and neither is reachable from Windows; the
/// golden harness already rasterises the real app at 1179×2556 with the real
/// bundled fonts, so this reuses it and points the output somewhere marketing
/// can pick it up.
///
/// Run it deliberately, never in CI:
///
///     flutter test test/aso_shots_test.dart --tags aso --run-skipped \
///       --update-goldens --dart-define=VANTERA_API_URL=https://api.invalid
///
/// Differences from `golden_matrix_test.dart`, which are the whole point:
/// [subscribed], so screens render the product rather than the gate, and a
/// seeded log history, so gauges read "measured" rather than "estimated".
void main() {
  late AppDb db;

  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => db = AppDb.forTesting(NativeDatabase.memory()));
  // Plain close. It used to wedge -- every `outcome` test died of a
  // three-minute timeout inside here -- but the wedge was the outbox worker
  // writing through teardown, and `drain` now stops it and unmounts the tree
  // first. Bounding this close instead (catch TimeoutException, abandon the
  // handle) leaked one registered AppDb per test: after roughly fifty of
  // them the suite dies silently mid-strip, which cost three capture runs
  // their afternoons before the drift "created multiple times" warning gave
  // it away.
  tearDown(() => db.close());

  /// The plugins the app starts on have no implementation under the test
  /// binding, so each one throws `MissingPluginException` the moment the tree
  /// mounts and the timezone lookup takes the whole test down with it.
  ///
  /// It has always done this. What made it survivable was luck: the throw is
  /// asynchronous, and whether it surfaced *inside* the test or after it had
  /// completed was a race against how long the test ran — which is why this
  /// file has a "known" teardown failure in `screenshots/BRIEF.md` and why a
  /// filmstrip sometimes stopped at frame 105 of 120 and sometimes at frame 0.
  /// A capture harness may not be flaky about whether it captured, so the
  /// channels get answered rather than raced.
  ///
  /// `UTC` is a real answer to the one call that needs a value; everything
  /// else here is a side effect the harness has no use for — a home-screen
  /// widget it will never draw, an app group it will never share into.
  setUp(() {
    const answers = <String, Object?>{'getLocalTimezone': 'UTC'};
    for (final channel in const [
      'flutter_timezone',
      'home_widget',
      'home_widget/updates',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannel(channel),
            (call) async => answers[call.method],
          );
    }
  });

  // Périgueux, the same real latitude `forecast_test.dart` uses. Latitude is
  // what solar yield is made of, so a screenshot needs a real one.
  const lat = 45.1841;
  const lon = 0.7211;

  /// A week of live sun for the van's cell.
  ///
  /// Without it every forecast row reads "typical sun · no data" under a
  /// "Solar forecast unavailable · Retry" banner — a true state of the app, and
  /// the worst possible one to put in front of someone deciding whether to
  /// install it. The values vary day to day for the same reason: seven
  /// identical rows look like placeholder data because they are.
  ///
  /// [sc] is one entry of `content/scenarios.json` — see `tool/reels/
  /// scenarios.py`. Its `sun` and `temp` arrays replace the summer week, which
  /// is what lets a demo about a January van be filmed in January's light.
  /// **The dates do not move with them**: seven days from today, always,
  /// because a forecast dated three months out reads as a broken app rather
  /// than as a season. The scenario axis is conditions, not calendar.
  Future<void> seedWeather([Map<String, dynamic>? sc]) async {
    final sun =
        (sc?['sun'] as List?)?.cast<num>().map((v) => v.toDouble()).toList() ??
        const [5.8, 6.1, 4.4, 2.9, 5.2, 6.4, 6.0];
    final temp =
        (sc?['temp'] as List?)?.cast<num>().map((v) => v.toDouble()).toList() ??
        const [19.0, 21.0, 17.0, 14.0, 18.0, 22.0, 23.0];
    final today = utcDay(DateTime.now().toUtc());
    await ForecastRepo(db).save(forecastCell(lat, lon), [
      for (var i = 0; i < 7; i++)
        DayForecast(
          day: today.add(Duration(days: i)),
          peakSunHours: sun[i],
          ambientC: temp[i],
          minC: temp[i] - 8,
          ghiWhM2: sun[i] * 1000,
          rung: ForecastRung.live,
          fetchedAt: DateTime.now().toUtc(),
        ),
    ]);
  }

  /// Two downloaded regions, so the downloads screen is the offline *claim*
  /// rather than its empty state.
  ///
  /// Untouched, that screen renders "0 B · 0 regions · Nothing is downloaded
  /// yet" over two thirds of dead black — a true state of a fresh install, and
  /// the single worst image that could go in front of someone deciding whether
  /// to install it.
  Future<void> seedRegions() async {
    final repo = MapRegionRepo(db);
    const regions = <(String, BBox, int, int)>[
      (
        'Dordogne',
        (minLat: 44.7, minLon: 0.3, maxLat: 45.6, maxLon: 1.4),
        68 * 1024 * 1024,
        412,
      ),
      (
        'Picos de Europa',
        (minLat: 43.0, minLon: -5.2, maxLat: 43.4, maxLon: -4.4),
        41 * 1024 * 1024,
        237,
      ),
    ];
    for (final (name, box, bytes, points) in regions) {
      final id = await repo.begin(
        name: name,
        box: box,
        estimatedBytes: bytes,
        pointCount: points,
      );
      await repo.complete(id, actualBytes: bytes, pointCount: points);
    }
  }

  /// A year of regular use across all four resources — enough history that the
  /// model is measured rather than on the prior, which is the difference
  /// between a screenshot that sells and one that says "estimated".
  ///
  /// **The amounts vary, and that is the point.** A fixed 40 L every time
  /// produces a fourteen-day bar chart of identical bars, which reads as
  /// placeholder data to anyone looking at it for a second and a half — the
  /// exact opposite of the claim the chart is there to make.
  ///
  /// [sc] scales it to a scenario, and **the rate belongs to the crew while
  /// the interval belongs to the tank** — which is the opposite of the obvious
  /// arrangement and the only one that works.
  ///
  /// Scaling the *fill* with the tank is what suggests itself, and it makes
  /// the days number very nearly constant: the model reads a use rate off
  /// these rows, so a 60 L tank filled with 60% of a 100 L fill teaches it a
  /// 60% rate, and 0.6 tank ÷ 0.6 rate is the same answer to three decimal
  /// places. Measured against the first capture, a small-tank winter solo van
  /// came out at 5d 23h where the stock summer duo reads 6d 0h — one hour of
  /// spread across the whole axis product, from a bank whose entire premise is
  /// that the number moves.
  ///
  /// Two people get through what two people get through whatever they carry
  /// it in; a bigger tank does not slow them down, it means they stop less
  /// often. So the litres a day come from the crew, the days between service
  /// stops come from `tank ÷ rate`, and the tank axis buys days — which is the
  /// product's whole claim, and now the footage makes it.
  ///
  /// The duo-at-100 L baselines are exactly what this function produced before
  /// it took an argument, so the App Store stills do not move.
  Future<void> seed([Map<String, dynamic>? sc]) async {
    final repo = LogRepo(db);
    final freshL = ((sc?['fresh'] as num?)?.toDouble() ?? 100);
    final greyL = ((sc?['grey'] as num?)?.toDouble() ?? 45);
    final use = (sc?['use'] as num?)?.toDouble() ?? 1.0;

    // Litres a day, this crew. A duo's five days at 59 L and 39.5 L, which is
    // the baseline the fixed lists below were written as.
    final freshDay = 11.8 * use;
    final greyDay = 7.9 * use;
    final step = (freshL * 0.59 / freshDay).round().clamp(1, 21);

    // Kept as litres rather than as multipliers because that is what they
    // are — a duo's actual fills, varying, for the reason above. Divided by
    // their own mean to become the variation and multiplied back up by this
    // scenario's rate.
    const fresh = [58.0, 64.0, 51.0, 60.0, 72.0, 55.0, 63.0, 48.0];
    const grey = [38.0, 44.0, 31.0, 42.0, 36.0, 45.0, 29.0, 40.0];
    final start = DateTime.now().toUtc().subtract(Duration(days: step * 24));
    for (var i = 0; i < 24; i++) {
      final day = start.add(Duration(days: i * step));
      await repo.add(
        type: LogType.fillFresh,
        resource: ResourceKind.fresh,
        // Clamped at the tank, because a fill cannot exceed what it goes into.
        amount: (fresh[i % fresh.length] / 59 * freshDay * step)
            .clamp(1.0, freshL)
            .roundToDouble(),
        occurredAt: day,
      );
      await repo.add(
        type: LogType.dumpGrey,
        resource: ResourceKind.grey,
        // Dumped at the same stop as the fill, which is where the service
        // point is. What comes out is what the crew made since the last one.
        amount: (grey[i % grey.length] / 39.5 * greyDay * step)
            .clamp(1.0, greyL)
            .roundToDouble(),
        occurredAt: day.add(const Duration(hours: 6)),
      );
      if (i.isEven) {
        await repo.add(
          type: LogType.fillPropane,
          resource: ResourceKind.propane,
          amount: i % 4 == 0 ? 11 : 9,
          occurredAt: day.add(const Duration(hours: 9)),
        );
      }
      if (i % 3 == 0) {
        await repo.add(
          type: LogType.shorePower,
          resource: ResourceKind.power,
          amount: 100,
          occurredAt: day.add(const Duration(hours: 12)),
        );
      }
    }
  }

  /// Mounts the seeded app at [route], sized for [slot], and stops.
  ///
  /// Split out of [shoot] because [film] needs the same tree at the same size
  /// with the same seeds, and differs only in what it does to the clock
  /// afterwards: [shoot] settles the animations away, [film] records them.
  ///
  /// Returns the container so the `outcomes` group can read the very providers
  /// the mounted screen is drawing from. That is the whole point of reading it
  /// here rather than recomputing the model in the tool that writes the copy:
  /// a scenario demo says a number out loud and the screen shows one, and the
  /// only way those cannot disagree is for both to come from this object.
  Future<ProviderContainer> mount(
    WidgetTester tester,
    String route, {
    _Slot slot = _phone,
    Map<String, dynamic>? sc,
  }) async {
    tester.view.physicalSize = slot.size * slot.dpr;
    tester.view.devicePixelRatio = slot.dpr;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        maybeAppDbProvider.overrideWithValue(db),
        subscribed,
        // `NotificationScheduler.start` is a no-op without a database, which
        // is how every other widget test avoids it — and this harness has one
        // on purpose, so it runs, and reaches a notification plugin that was
        // never registered. Answering the channel is not enough: the failure
        // is a `LateError` inside the plugin's platform interface, thrown
        // before any channel is touched. The gateway is the seam, and it is
        // the same one `trial_permission_test.dart` uses.
        notificationGatewayProvider.overrideWithValue(_QuietGateway()),
        resumedProfileProvider.overrideWithValue((
          van: const VanState(rigIdx: 0),
          step: route,
        )),
      ],
    );
    addTearDown(container.dispose);

    // The location primer's answer. Without it the dashboard's nearest-stop row
    // is an empty state asking for a permission, and solar falls to the prior.
    //
    // Everything after `longitude` is the scenario, and it is applied *here*
    // rather than in the seeds because these are the fields the model computes
    // from: the days number on screen is arithmetic over this state and the
    // logbook, so a scenario that only moved the logbook would show the right
    // history under the wrong van. `copyWith`'s `??` means a null axis is an
    // unchanged default, which is what keeps the App Store shots identical.
    container
        .read(vanStateProvider.notifier)
        .update(
          (v) => v.copyWith(
            latitude: lat,
            longitude: lon,
            crew: sc?['crew'] as String?,
            freshLitres: (sc?['fresh'] as num?)?.toInt(),
            greyLitres: (sc?['grey'] as num?)?.toInt(),
            batteryAh: (sc?['battery'] as num?)?.toInt(),
            solarW: (sc?['solar'] as num?)?.toInt(),
            heaterBurnsPropane: sc?['propaneHeat'] as bool?,
          ),
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          debugShowCheckedModeBanner: false,
          routerConfig: createRouter(initialLocation: route),
          theme: ThemeData(brightness: Brightness.dark),
        ),
      ),
    );
    return container;
  }

  /// Surface push and notification reconcile both coalesce on a two-second
  /// timer; let them elapse before the tree is torn down.
  ///
  /// The unmount is not optional. Drift's stream teardown schedules a
  /// zero-duration timer on dispose, and a widget tree still mounted at
  /// tearDown holds live query-stream listeners that keep `db.close()`
  /// waiting forever — every scenario then dies on its three-minute timeout
  /// having done all of its work already. Unmount while the tester can still
  /// pump, which is what `dashboard_test`'s `teardownTree` has always done;
  /// this file skipped it and paid for it in hours.
  ///
  /// The outbox worker goes first, by hand. `OutboxBackoff.drain` rearms a
  /// thirty-second timer after every drain, so the fake clock never goes idle:
  /// the framework's `!timersPending` invariant fails at teardown and the
  /// capture dies after it has finished filming. Every capture path routes
  /// through here, so this is the one place that has to remember.
  Future<void> drain(WidgetTester tester, ProviderContainer container) async {
    // `dispose` is a pair of `cancel`s that do not mind being called twice;
    // the container's own `onDispose` fires too late to save the invariant.
    container.read(outboxWorkerProvider).dispose();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  Future<void> shoot(
    WidgetTester tester,
    String name,
    String route, {
    _Slot slot = _phone,
  }) async {
    final container = await mount(tester, route, slot: slot);
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 30),
    );

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/${slot.dir}/$name.png'),
    );

    await drain(tester, container);
  }

  /// A PNG sequence of the app *moving*, for the short-form content foundry.
  ///
  /// The stills in `shoot` are the App Store's format; this is the other one.
  /// Reels and TikToks are judged in their first second, and a still of a
  /// dashboard loses that second — so the footage has to be the number
  /// counting up, the gauges filling, the route sliding in. All of which the
  /// app already does; the only thing missing was a clock slow enough to see
  /// it.
  ///
  /// [shoot] calls `pumpAndSettle`, which runs every animation to completion
  /// and then photographs the aftermath. This pumps one video frame at a time
  /// and photographs each, so the entry animations land *inside* the capture
  /// rather than before it.
  ///
  /// 33 ms is 30 fps. Deliberately not 60: it doubles the file count and the
  /// render time to buy motion smoothness that a 1080×1920 phone-held-vertical
  /// crop throws away.
  ///
  /// [frames] is 150, which is five seconds. It was 60, and two seconds is
  /// shorter than a single beat of a reel — so the renderer had to loop the
  /// filmstrip, and the app footage visibly restarted three to five times
  /// inside one shot. `render.plan_shots` will not loop a clip any more; it
  /// cuts instead, and it can only cut to somewhere the filmstrip actually
  /// reaches. Five seconds is what makes the in-points worth randomising.
  /// Films the what-if slider being dragged, so the number is caught *moving*.
  ///
  /// Every other filmstrip is the app sitting still while something fades in.
  /// That proves the app exists; it does not prove it does anything. This one
  /// shows the only thing the product does that a viewer cannot get from a
  /// screenshot — a value changes and the days answer — which is exactly what
  /// `tuneSubtitle` claims out loud: "Move anything. The number follows."
  ///
  /// The gesture is driven a few pixels per pumped frame rather than with
  /// [WidgetTester.drag], because `drag` delivers the whole movement and
  /// settles it between two frames. Filming needs the intermediate positions,
  /// which is the entire point: the footage has to contain the number
  /// arriving at several values, not the before and the after.
  Future<void> filmDrag(
    WidgetTester tester,
    String name,
    String route, {
    int frames = 240,
    int start = 24,
    int stop = 130,
    bool reverse = false,
    Map<String, dynamic>? sc,
    String? dir,
  }) async {
    final container = await mount(tester, route, sc: sc);
    dir ??= name;

    final slider = find.byType(Slider);
    final draggable = slider.evaluate().isNotEmpty;
    TestGesture? gesture;

    for (var i = 0; i < frames; i++) {
      if (draggable) {
        if (i == start) {
          gesture = await tester.startGesture(tester.getCenter(slider.first));
        } else if (gesture != null && i > start && i < stop) {
          // Rightwards, then back, so the strip carries the number going both
          // ways and a random in-point never lands on a monotonous stretch.
          // [reverse] flips the direction so a second variant of the same
          // screen is not the same gesture every video.
          final dx =
              (i < (start + stop) ~/ 2 ? 4.0 : -4.0) * (reverse ? -1 : 1);
          await gesture.moveBy(Offset(dx, 0));
        } else if (gesture != null && i == stop) {
          await gesture.up();
          gesture = null;
        }
      }

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../content/frames/$dir/${i.toString().padLeft(4, '0')}.png',
        ),
      );
      await tester.pump(const Duration(milliseconds: 33));
    }

    if (gesture != null) await gesture.up();
    await drain(tester, container);
  }

  /// Films the screen being scrolled: the cheapest real motion the text-dense
  /// screens have. Driven a few pixels per pumped frame for the same reason
  /// [filmDrag] is — the footage has to contain the intermediate positions.
  Future<void> filmScroll(
    WidgetTester tester,
    String name,
    String route, {
    int frames = 240,
    int start = 30,
    int stop = 200,
    Map<String, dynamic>? sc,
    String? dir,
  }) async {
    final container = await mount(tester, route, sc: sc);
    dir ??= name;

    TestGesture? gesture;
    for (var i = 0; i < frames; i++) {
      if (i == start) {
        gesture = await tester.startGesture(
          tester.getCenter(find.byType(MaterialApp)),
        );
      } else if (gesture != null && i > start && i < stop) {
        // Down the page, then back up, so a random in-point lands on motion
        // in either direction.
        final dy = i < (start + stop) ~/ 2 ? -3.0 : 3.0;
        await gesture.moveBy(Offset(0, dy));
      } else if (gesture != null && i == stop) {
        await gesture.up();
        gesture = null;
      }

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../content/frames/$dir/${i.toString().padLeft(4, '0')}.png',
        ),
      );
      await tester.pump(const Duration(milliseconds: 33));
    }

    if (gesture != null) await gesture.up();
    await drain(tester, container);
  }

  Future<void> film(
    WidgetTester tester,
    String name,
    String route, {
    int frames = 240,
    Map<String, dynamic>? sc,
    String? dir,
  }) async {
    final container = await mount(tester, route, sc: sc);
    dir ??= name;

    for (var i = 0; i < frames; i++) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../content/frames/$dir/${i.toString().padLeft(4, '0')}.png',
        ),
      );
      await tester.pump(const Duration(milliseconds: 33));
    }

    await drain(tester, container);
  }

  const shots = <String, String>{
    'home': Routes.home,
    'forecast': Routes.forecast,
    'explain': Routes.explain,
    'tune': Routes.tune,
    'reveal': Routes.reveal,
    'regions': Routes.regions,
    'log': Routes.log,
    'resource_grey': '/resource/grey',
    'resource_power': '/resource/power',
  };

  for (final slot in const [_phone, _ipad]) {
    group(slot.dir, () {
      for (final shot in shots.entries) {
        testWidgets(shot.key, (tester) async {
          await seed();
          await seedWeather();
          await seedRegions();
          await shoot(tester, shot.key, shot.value, slot: slot);
        });
      }
    });
  }

  // Filmstrips for the content foundry. Run on their own — 30 fps of PNGs is
  // slow and the App Store set does not need them:
  //
  //     flutter test test/aso_shots_test.dart --tags aso --run-skipped \
  //       --update-goldens --plain-name reels \
  //       --dart-define=VANTERA_API_URL=https://api.invalid
  group('reels', () {
    for (final reel in const <String, String>{
      // The hero number arriving. `CountUpHours` tweens over 650 ms, so the
      // strip holds the whole run plus stillness to cut on. 240 frames is
      // eight seconds raw — five seconds of footage once `render.app_clips`
      // speeds it 1.6x, which is what keeps random in-points meaningful.
      'home': Routes.home,
      // The rest are here for variety rather than for one specific animation.
      // A bank of a thousand videos cutting to the same dashboard every time
      // is one video with a thousand voice-overs, and `reveal` on its own was
      // not enough: most of its two seconds is a near-empty screen mid-fade,
      // which reads as a rendering fault rather than as a product.
      'tune': Routes.tune,
      'reveal': Routes.reveal,
      'regions': Routes.regions,
      'systems': Routes.systems,
      'resource_grey': '/resource/grey',
      'resource_power': '/resource/power',
    }.entries) {
      testWidgets(reel.key, (tester) async {
        await seed();
        await seedWeather();
        await seedRegions();
        await film(tester, reel.key, reel.value);
      });
    }

    // The text-dense screens are filmed *scrolling* — a static wall of the
    // app's own type reads as a slide; the same wall moving reads as a
    // product being used.
    for (final reel in const <String, String>{
      'forecast': Routes.forecast,
      'explain': Routes.explain,
      'log': Routes.log,
    }.entries) {
      testWidgets(reel.key, (tester) async {
        await seed();
        await seedWeather();
        await seedRegions();
        await filmScroll(tester, reel.key, reel.value);
      });
    }

    // The interaction strips. `render.SCREEN_RANK` ranks these top, because
    // a caption that says the number follows what you change is worth far
    // more over footage of the number following something being changed.
    //
    // `systems` is here rather than the build tab — which is a tab and not a
    // route — and it earns its place twice over: it has sliders to drag, and
    // it is one of the three questions the offer beat promises. A video that
    // says "three questions, then your number" over footage of somebody
    // answering one of them is making the same claim in two channels.
    //
    // `tune_drag_b` is the same screen with the gesture in the back half and
    // the direction flipped, so the most-ranked footage in the bank is not
    // one identical gesture in every video.
    testWidgets('tune_drag', (tester) async {
      await seed();
      await seedWeather();
      await seedRegions();
      await filmDrag(tester, 'tune_drag', Routes.tune);
    });
    testWidgets('tune_drag_b', (tester) async {
      await seed();
      await seedWeather();
      await seedRegions();
      await filmDrag(
        tester,
        'tune_drag_b',
        Routes.tune,
        start: 110,
        stop: 216,
        reverse: true,
      );
    });
    testWidgets('systems_drag', (tester) async {
      await seed();
      await seedWeather();
      await seedRegions();
      await filmDrag(tester, 'systems_drag', Routes.systems);
    });
  });

  // What each scenario's van actually comes out at — the manifest the copy is
  // allowed to quote, and the only thing it is allowed to quote.
  //
  // A Tier 2 scenario demo says a number out loud: "two of you, sixty litres,
  // an hour and a half of sun — three days and twenty-three hours, and it's
  // the water." The screen behind it shows the app's own answer. Those two
  // numbers agreeing is the entire honesty of the format, and there are only
  // two ways to get it. One is to reimplement the model in the tool that
  // writes the copy, which is two implementations of one arithmetic and a
  // guarantee that they drift. The other is this: mount the real screen with
  // the real seeds, read `autonomyProvider` — the provider the hero number is
  // rendered from — and write down what it said.
  //
  //     flutter test test/aso_shots_test.dart --tags aso --run-skipped \
  //       --plain-name outcomes \
  //       --dart-define=VANTERA_API_URL=https://api.invalid
  //
  // Cheap next to filming: no goldens, no PNG sequence, one mount per
  // scenario. So the copy side can have all 162 answers in a few minutes
  // while the footage arrives over a weekend — and a demo whose scenario has
  // an outcome but no footage fails at render with `MissingCapture` rather
  // than cutting to the wrong van.
  //
  // Keyed by the configuration hash, for the reason the directory names are:
  // change an axis and the old answer stops resolving instead of quietly
  // describing a van nobody has.
  group('outcomes', () {
    final list = File('content/scenarios.json');
    if (!list.existsSync()) return;
    final out = File('content/scenario_outcomes.json');

    for (final sc
        in (jsonDecode(list.readAsStringSync()) as List)
            .cast<Map<String, dynamic>>()) {
      testWidgets(
        'outcome ${sc['id']}-${sc['hash']}',
        (tester) async {
          // `seedRegions` looks like dead weight here -- downloaded regions
          // exist to keep the downloads screen out of its empty state, and the
          // days number is arithmetic over the van, the logbook and the
          // forecast. It is not. Without it the dashboard's nearest-stop row
          // never resolves and the mount never returns, so every configuration
          // times out having written nothing. Measured, not reasoned about:
          // dropping it turned a fifty-second capture into a three-minute hang.
          await seed(sc);
          await seedWeather(sc);
          await seedRegions();
          final container = await mount(tester, Routes.home, sc: sc);

          // A BOUNDED settle, not `pumpAndSettle`. The dashboard has at least
          // one animation that never comes to rest — the gauge sweep loops —
          // so settling to quiescence is settling to the ten-minute default
          // timeout, one hundred and sixty two times. Everything this reads is
          // resolved within a frame or two of the first database round trip;
          // two and a half seconds of pumping is an order of magnitude of
          // headroom over that and cannot hang.
          for (var i = 0; i < 24; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }

          final a = container.read(autonomyProvider);
          // Read once, written as data. No English: what "the water" is called
          // in a sentence is the copy's business and it differs per telling;
          // what the model says is a key, an hour count and a confidence.
          final record = <String, dynamic>{
            'id': sc['id'],
            'axes': sc['axes'],
            'total_hours': a.totalHours,
            'days': a.daysOrUnbounded,
            'binding': a.binding.key,
            'close_call': a.isCloseCall,
            'contenders': [for (final r in a.contenders) r.key],
            'confidence': a.confidence.name,
            'unbounded': a.days == null,
          };

          // Read-modify-write per scenario, so an interrupted run keeps every
          // answer it already had — the same resumability the filming has, for
          // the same reason.
          // A file this run cannot parse is moved aside rather than trusted
          // or thrown on. It is a cache of answers, so losing it costs a
          // re-run; letting a decode error escape costs the whole capture,
          // because the read happens before the write and every remaining
          // configuration then fails on the same bad bytes. Moved rather
          // than deleted: nothing here is allowed to destroy a measurement
          // quietly.
          var all = <String, dynamic>{};
          if (out.existsSync()) {
            try {
              all = jsonDecode(out.readAsStringSync()) as Map<String, dynamic>;
            } on FormatException {
              out.renameSync('${out.path}.unreadable');
            }
          }
          all[sc['hash'] as String] = record;
          // Written through a temp file and renamed, because this file is
          // read while it is being written: `tool/reels/mixer.py volume`
          // computes the floor off it and a capture run takes hours.
          // `writeAsStringSync` truncates first, so a reader landing in the
          // gap gets half a JSON document — which surfaced as a decode error
          // with a character offset in it, pointing nowhere near here.
          // Rename is atomic.
          final tmp = File('${out.path}.tmp');
          tmp.writeAsStringSync(
            '${const JsonEncoder.withIndent(' ').convert(all)}\n',
          );
          tmp.renameSync(out.path);

          await drain(tester, container);
          // A scenario that wedges anyway has to fail in a minute rather than
          // eat the ten-minute default and take the run's afternoon with it.
          // Three minutes, against a mount that measures about fifty seconds
          // on this hardware. Ninety was inside the noise: a run of a hundred
          // and sixty two would lose a handful of configurations to the clock
          // rather than to anything real, and a capture harness that drops
          // rows at random is worse than a slow one.
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );
    }
  });

  // The same screens, filmed once per *configuration* rather than once.
  //
  // The `reels` group above is thirteen strips of one van: a duo, a 100 L
  // tank, 400 W of solar, a summer week. Every video in the bank therefore
  // cuts to the same dashboard, which is survivable while the bank is stories
  // about one person and fatal for the format that has to carry volume. A
  // scenario demo says "two of you, a 60 L tank, a week of January light —
  // watch the number" and is honest only if the number on screen is *that*
  // van's number, computed rather than captioned.
  //
  // `tool/reels/scenarios.py` writes the list; this films it; the directory
  // name carries the hash of the configuration, so editing an axis makes the
  // old footage *missing* rather than *stale* and `render.scenario_clips`
  // raises instead of quietly cutting to the nearest wrong van.
  //
  //     python tool/reels/scenarios.py --write --only sun=winter
  //     flutter test test/aso_shots_test.dart --tags aso --run-skipped \
  //       --update-goldens --plain-name scenarios \
  //       --dart-define=VANTERA_API_URL=https://api.invalid
  //
  // Its own group, not part of `reels`, because these are filmed in slices
  // and a slice must not re-walk the thirteen shared strips to get at itself.
  group('scenarios', () {
    // CWD is the package root; golden paths are relative to this file. Both
    // below, deliberately, and they are not the same prefix.
    final list = File('content/scenarios.json');
    if (!list.existsSync()) return;

    const routeOf = <String, String>{
      'home': Routes.home,
      'tune': Routes.tune,
      'tune_drag': Routes.tune,
      'reveal': Routes.reveal,
      'regions': Routes.regions,
      'systems': Routes.systems,
      'systems_drag': Routes.systems,
      'forecast': Routes.forecast,
      'explain': Routes.explain,
      'log': Routes.log,
      'resource_grey': '/resource/grey',
      'resource_power': '/resource/power',
    };
    const scrolled = {'forecast', 'explain', 'log'};

    for (final sc
        in (jsonDecode(list.readAsStringSync()) as List)
            .cast<Map<String, dynamic>>()) {
      final frames = (sc['frames'] as num).toInt();
      for (final screen in (sc['screens'] as List).cast<String>()) {
        final dir = '$screen@${sc['id']}-${sc['hash']}';
        testWidgets(dir, (tester) async {
          final route = routeOf[screen];
          if (route == null) {
            fail(
              'scenarios.json asks for screen "$screen"; '
              'routeOf has ${routeOf.keys.toList()}',
            );
          }
          // Resumable, because filming the product is measured in days and an
          // interrupted run must not start over. A short directory is a
          // half-filmed one and gets redone.
          final out = Directory('content/frames/$dir');
          if (out.existsSync() &&
              out.listSync().whereType<File>().length >= frames) {
            return;
          }

          await seed(sc);
          await seedWeather(sc);
          await seedRegions();

          if (screen.endsWith('_drag')) {
            await filmDrag(
              tester,
              screen,
              route,
              frames: frames,
              start: frames ~/ 10,
              stop: frames * 5 ~/ 6,
              sc: sc,
              dir: dir,
            );
          } else if (scrolled.contains(screen)) {
            await filmScroll(
              tester,
              screen,
              route,
              frames: frames,
              start: frames ~/ 8,
              stop: frames * 5 ~/ 6,
              sc: sc,
              dir: dir,
            );
          } else {
            await film(tester, screen, route, frames: frames, sc: sc, dir: dir);
          }
        });
      }
    }
  });
}

/// An App Store slot: the logical size to lay out at, the scale to rasterise
/// at, and where the files land.
///
/// The pixel sizes are not approximations — they are exactly what App Store
/// Connect accepts, so nothing downstream has to crop or resample:
/// 393 × 852 @3 = 1179 × 2556, and 1032 × 1376 @2 = 2064 × 2752, the 13-inch
/// iPad slot.
/// A [NotificationGateway] that touches no plugin. Nothing here schedules a
/// notification and nothing here would see one; the app just insists on being
/// ready to.
class _QuietGateway extends NotificationGateway {
  @override
  Future<void> init({void Function(String route)? onTapRoute}) async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> sync(List<VanNotification> wanted) async {}
}

typedef _Slot = ({Size size, double dpr, String dir});

const _phone = (size: Size(393, 852), dpr: 3.0, dir: 'raw');
const _ipad = (size: Size(1032, 1376), dpr: 2.0, dir: 'raw_ipad');
