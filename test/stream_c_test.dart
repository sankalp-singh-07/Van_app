/// Stream C acceptance: core-features fixes, asserted rather than assumed.
///
/// Unit where the fix is pure logic, widget where it is a control state.
/// Nothing here reaches the network; the weather sync test installs a
/// throwing fetch the same way `forecast_test.dart` installs its counting one.
library;

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/weather_api.dart';
import 'package:vantera/features/forecast/weather_sync.dart';
import 'package:vantera/features/log/presentation/log_actions.dart';
import 'package:vantera/features/log/presentation/log_amount.dart';
import 'package:vantera/features/map/directions.dart';
import 'package:vantera/features/map/presentation/map_tab.dart';
import 'package:vantera/features/map/presentation/service_list.dart';
import 'package:vantera/features/service/photo.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/l10n/app_localizations_en.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import 'subscribed.dart';

void main() {
  group('exact amount parsing', () {
    test('accepts decimals, commas and thousands separators', () {
      expect(parseExactAmountText('12.5'), 12.5);
      expect(parseExactAmountText('12,5'), 12.5);
      expect(parseExactAmountText('1 000'), 1000);
      expect(parseExactAmountText("1'000"), 1000);
      expect(parseExactAmountText(' 42 '), 42);
      expect(parseExactAmountText('0'), 0);
    });

    test('rejects non-numbers without guessing', () {
      expect(parseExactAmountText(''), isNull);
      expect(parseExactAmountText('12ab'), isNull);
      expect(parseExactAmountText('1.2.3'), isNull);
      expect(parseExactAmountText('--4'), isNull);
      expect(parseExactAmountText('1,2,3'), isNull);
    });
  });

  group('freshness age', () {
    final l = LEn();

    test('a future duration clamps to just now', () {
      // Clock skew or a backdated write: "in 3 days" on a freshness line
      // is nonsense, so the dead-end is now, not a negative age.
      expect(agoLabel(l, const Duration(days: -1)), l.agoJustNow);
      expect(agoLabel(l, const Duration(seconds: -5)), l.agoJustNow);
    });

    test('past durations still read normally', () {
      expect(agoLabel(l, Duration.zero), l.agoJustNow);
      expect(agoLabel(l, const Duration(hours: 3)), l.agoHours(3));
      expect(agoLabel(l, const Duration(days: 2)), l.agoDays(2));
    });
  });

  group('move gate latitude correction', () {
    test('widens toward the poles where degrees shorten', () {
      expect(moveGateLonThreshold(0), closeTo(0.05, 1e-9));
      expect(moveGateLonThreshold(60), closeTo(0.1, 1e-9));
    });

    test('stays bounded at extreme latitudes', () {
      // The cosine clamp: never wider than 0.25°.
      expect(moveGateLonThreshold(89), lessThanOrEqualTo(0.25));
      expect(moveGateLonThreshold(89), greaterThan(0.05));
    });
  });

  group('list distances', () {
    test('sub-unit distances keep a decimal instead of rounding to zero', () {
      const metric = Formats();
      expect(formatDistance(12.4, metric), '12 km');
      expect(formatDistance(0.4, metric), '0.4 km');
      expect(
        formatDistance(0.4, const Formats(system: UnitSystem.imperial)),
        '0.2 mi',
      );
    });
  });

  group('directions handoff', () {
    const point = ServicePoint(
      id: 'osm:node/1',
      name: 'Aire',
      kind: 'water',
      lat: 45.0,
      lon: 1.0,
    );

    test('a dismissed chooser is a cancel, not a failure', () async {
      Future<bool> cancel(
        Uri _, {
        LaunchMode mode = LaunchMode.platformDefault,
      }) async {
        throw PlatformException(code: 'USER_CANCELLED');
      }

      expect(
        await openDirections(point, launch: cancel),
        DirectionsResult.cancelled,
      );
    });

    test('nothing taking it is unavailable', () async {
      Future<bool> nope(
        Uri _, {
        LaunchMode mode = LaunchMode.platformDefault,
      }) async => false;

      expect(
        await openDirections(point, launch: nope),
        DirectionsResult.unavailable,
      );
    });

    test('a handler opening it is opened', () async {
      Future<bool> yes(
        Uri _, {
        LaunchMode mode = LaunchMode.platformDefault,
      }) async => true;

      expect(await openDirections(point, launch: yes), DirectionsResult.opened);
    });
  });

  group('photo housekeeping', () {
    test('discardPhoto deletes the file and evicts the probe', () async {
      final dir = await Directory.systemTemp.createTemp('vantera_photo');
      try {
        final file = File('${dir.path}${Platform.pathSeparator}x.jpg')
          ..writeAsBytesSync(const [1, 2, 3]);
        photoExistsCache[file.path] = Future.value(true);

        await discardPhoto(file.path);

        expect(file.existsSync(), isFalse);
        expect(photoExistsCache.containsKey(file.path), isFalse);
      } finally {
        await dir.delete(recursive: true);
      }
    });
  });

  group('forced forecast refresh', () {
    late AppDb db;
    late ProviderContainer container;

    setUp(() {
      db = AppDb.forTesting(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          maybeAppDbProvider.overrideWithValue(db),
          subscribed,
          weatherApiProvider.overrideWithValue(
            OpenMeteo(
              fetch: (_) async =>
                  throw const WeatherUnavailable('provider down'),
            ),
          ),
        ],
      );
      container
          .read(vanStateProvider.notifier)
          .update((v) => v.copyWith(latitude: 45.0, longitude: 1.0));
    });

    tearDown(() {
      container.dispose();
      return db.close();
    });

    test('force surfaces the failure so pull-to-refresh can toast', () {
      // Before the fix this swallowed everything and the forecast screen's
      // `forecastRefreshFailed` toast could never fire.
      expect(
        container.read(weatherSyncProvider).refresh(force: true),
        throwsA(isA<WeatherUnavailable>()),
      );
    });

    test('background refresh stays silent', () async {
      await container.read(weatherSyncProvider).refresh();
    });
  });

  group('zero-capacity log step', () {
    testWidgets('disables commit and offers the tank setup', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            theme: ThemeData(brightness: Brightness.dark),
            home: Scaffold(
              body: AmountStep(
                action: kLogActions.first,
                capacity: 0,
                mode: EntryMode.delta,
                value: 5,
                formats: const Formats(),
                onMode: (_) {},
                onValue: (_) {},
                onCommit: () {},
                occurredAt: null,
                onWhen: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Set tank size'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is AccentButton && !w.enabled),
        findsOneWidget,
      );
    });
  });
}
