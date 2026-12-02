import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/account_providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/features/home/presentation/home_shell.dart';

/// Stream B regression gates: router guards, deep-link encoding,
/// HomeIntent equality, dismiss cap. Pure logic (no DB, no pumps).
void main() {
  group('resumeTarget', () {
    test('first run lands cold', () {
      expect(Routes.resumeTarget(null, hasProfile: false), Routes.cold);
    });

    test('finished onboarding lands home', () {
      expect(
        Routes.resumeTarget(null, hasProfile: true),
        Routes.home,
      );
    });

    test('incomplete draft resumes its step', () {
      for (final s in Routes.onboarding) {
        expect(
          Routes.resumeTarget(s, hasProfile: true),
          s,
        );
      }
      for (final s in Routes.funnelResume) {
        expect(
          Routes.resumeTarget(s, hasProfile: true),
          s,
        );
      }
    });

    test('unknown step fails to paywall with profile, cold without', () {
      expect(
        Routes.resumeTarget('/deleted-step', hasProfile: true),
        Routes.paywall,
      );
      expect(
        Routes.resumeTarget('/deleted-step', hasProfile: false),
        Routes.cold,
      );
    });
  });

  group('onboarding order', () {
    test('previous null at front allows OS exit', () {
      expect(Routes.previous(Routes.rig), isNull);
      expect(Routes.previous(Routes.systems), Routes.rig);
      expect(Routes.previous(Routes.crew), Routes.systems);
    });

    test('next hands summary to the intro-map loader', () {
      expect(Routes.next(Routes.summary), Routes.introMap);
      expect(Routes.next(Routes.rig), Routes.systems);
    });

    test('isForwardStep allows back-edits and one step ahead', () {
      // Stored summary: back to rig/systems/crew/summary, forward one step is
      // the intro-map loader that builds the first real path.
      expect(Routes.isForwardStep(Routes.summary, Routes.rig), isTrue);
      expect(Routes.isForwardStep(Routes.summary, Routes.summary), isTrue);
      expect(Routes.isForwardStep(Routes.summary, Routes.introMap), isTrue);
      expect(Routes.isForwardStep(Routes.summary, Routes.reveal), isFalse);
      // Stored loader: forward to the number, back to the review.
      expect(Routes.isForwardStep(Routes.introMap, Routes.reveal), isTrue);
      expect(Routes.isForwardStep(Routes.introMap, Routes.summary), isTrue);
      // Stored summary: jumping to tune/paywall bounces.
      expect(Routes.isForwardStep(Routes.summary, Routes.tune), isFalse);
      expect(Routes.isForwardStep(Routes.summary, Routes.paywall), isFalse);
      // Stored reveal: tune is next, summary is back.
      expect(Routes.isForwardStep(Routes.reveal, Routes.tune), isTrue);
      expect(Routes.isForwardStep(Routes.reveal, Routes.summary), isTrue);
      // Null/unknown stored steps allow nothing (caller falls back).
      expect(Routes.isForwardStep(null, Routes.rig), isFalse);
      expect(
        Routes.isForwardStep('/deleted-step', Routes.rig),
        isFalse,
      );
    });
  });

  group('deep-link encoding', () {
    test('serviceDetailFor encodes slashes', () {
      const id = 'osm:node/123456';
      final path = Routes.serviceDetailFor(id);
      expect(path, '/stop/${Uri.encodeComponent(id)}');
      expect(path.contains('/stop/osm:node/'), isFalse);
      // Round-trips through decode.
      expect(
        Uri.decodeComponent(path.replaceFirst('/stop/', '')),
        id,
      );
    });

    test('serviceFor encodes slashes', () {
      const id = 'osm:node/123456';
      final path = Routes.serviceFor(id);
      expect(path, '/service/${Uri.encodeComponent(id)}');
    });
  });

  group('isKnownPath', () {
    test('exact routes known', () {
      for (final p in [
        Routes.cold,
        Routes.rig,
        Routes.systems,
        Routes.crew,
        Routes.location,
        Routes.summary,
        Routes.reveal,
        Routes.tune,
        Routes.explain,
        Routes.paywall,
        Routes.confirmed,
        Routes.home,
        Routes.log,
        Routes.trial,
        Routes.forecast,
        Routes.regions,
        Routes.diagnostics,
        Routes.account,
      ]) {
        expect(Routes.isKnownPath(p), isTrue, reason: p);
      }
    });

    test('parameterized prefixes known', () {
      expect(Routes.isKnownPath('/service/osm%3Anode%2F1'), isTrue);
      expect(Routes.isKnownPath('/stop/osm%3Anode%2F1'), isTrue);
      expect(Routes.isKnownPath('/resource/water'), isTrue);
    });

    test('unknown rejected', () {
      expect(Routes.isKnownPath('/nope'), isFalse);
      expect(Routes.isKnownPath('/stop'), isFalse);
    });
  });

  group('HomeIntent equality', () {
    test('const intents equal, distinct intents differ', () {
      expect(const HomeIntent(), const HomeIntent());
      expect(
        const HomeIntent(openLog: true),
        isNot(const HomeIntent()),
      );
      expect(
        const HomeIntent(openTrial: true),
        isNot(const HomeIntent(openLog: true)),
      );
      expect(
        const HomeIntent(serviceId: 'a'),
        const HomeIntent(serviceId: 'a'),
      );
      expect(
        const HomeIntent(serviceId: 'a'),
        isNot(const HomeIntent(serviceId: 'b')),
      );
    });

    test('hashCode consistent with ==', () {
      expect(
        const HomeIntent(openLog: true).hashCode,
        const HomeIntent(openLog: true).hashCode,
      );
    });
  });

  group('dismiss cap', () {
    test('max 2 per session', () {
      expect(kMaxPaywallDismissals, 2);
    });
  });
}
