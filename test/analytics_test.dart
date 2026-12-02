import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/analytics/analytics.dart';
import 'package:vantera/analytics/events.dart';
import 'package:vantera/app/flags.dart';

/// P29 acceptance, as three tests:
///
/// - "Consent denied → zero network analytics calls, asserted by a network
///   counter test."
/// - "A privacy review can trace every collected field to a stated purpose."
/// - "Every flag can be flipped in production and takes effect within one
///   session."
void main() {
  group('consent genuinely gates collection', () {
    test('denied collects nothing', () {
      final sink = InMemoryAnalyticsSink();
      Analytics(sink: sink, consent: Consent.denied)
        ..track(Event.coldOpen)
        ..track(Event.paywallShown, params: {'variant': 'a'})
        ..track(Event.converted, params: {'plan': 'annual'});

      expect(sink.events, isEmpty);
    });

    test('unknown collects nothing either', () {
      // Opt-in, not opt-out. A user who has not answered has not agreed, and
      // the difference between those two is the whole of GDPR consent.
      final sink = InMemoryAnalyticsSink();
      Analytics(sink: sink).track(Event.coldOpen);
      expect(sink.events, isEmpty);
    });

    test('nothing is buffered for later', () {
      // The failure mode this is really about: collect into a buffer now,
      // flush when consent arrives. That is not consent, it is a delay.
      final sink = InMemoryAnalyticsSink();
      final analytics = Analytics(sink: sink, consent: Consent.denied)
        ..track(Event.coldOpen)
        ..track(Event.revealShown, params: {'skipped': false});

      analytics.consent = Consent.granted;
      expect(
        sink.events,
        isEmpty,
        reason: 'events collected before consent were flushed after it',
      );

      analytics.track(Event.coldOpen);
      expect(sink.events, hasLength(1));
    });

    test('a denied session makes no network calls at all', () async {
      // The network counter. Every socket this process opens is counted; a
      // sink that reached for one would show up here even if it never called
      // `send`.
      var opened = 0;
      final counted = HttpOverrides.current;
      HttpOverrides.global = _CountingHttpOverrides(() => opened++);
      addTearDown(() => HttpOverrides.global = counted);

      final analytics = Analytics(
        sink: _NetworkingSink(),
        consent: Consent.denied,
      );
      for (final event in Event.values) {
        analytics.track(event);
      }

      expect(opened, 0, reason: 'a denied session opened $opened connections');
    });
  });

  group('the schema is traceable', () {
    test('every event states the question it answers', () {
      for (final event in Event.values) {
        expect(
          event.question.length,
          greaterThan(20),
          reason: '${event.name} has no real question behind it',
        );
        expect(event.question, endsWith('?'), reason: event.name);
      }
    });

    test('no event carries a raw number that identifies a van', () {
      // Privacy by construction: a continuous value is an identifier. "73
      // hours on a Sprinter with 140 litres" is one van in the dataset.
      const banned = {
        'autonomyHours',
        'litres',
        'lat',
        'lon',
        'latitude',
        'longitude',
        'email',
        'installId',
        'ownerId',
      };
      for (final event in Event.values) {
        expect(
          event.params.intersection(banned),
          isEmpty,
          reason: '${event.name} collects an identifying field',
        );
      }
    });

    test('buckets are coarse enough to hide a specific van', () {
      expect(bucketHours(73), '2-4d');
      expect(bucketHours(2), '<1d');
      expect(bucketHours(400), '7d+');
      expect(bucketDays(0), '0');
      expect(bucketDays(21), '15-30');
    });

    test('a string parameter is scrubbed on the way out', () {
      final sink = InMemoryAnalyticsSink();
      Analytics(
        sink: sink,
        consent: Consent.granted,
      ).track(Event.degraded, params: {'kind': 'forecast failed at 44.123456'});
      expect(sink.events.single.params['kind'], isNot(contains('44.123456')));
    });

    test('a funnel step is counted once per install', () {
      final sink = InMemoryAnalyticsSink();
      final analytics = Analytics(sink: sink, consent: Consent.granted);
      for (var i = 0; i < 10; i++) {
        analytics.trackOnce(Event.firstLog, params: {'resource': 'water'});
      }
      expect(sink.events, hasLength(1));
    });

    test('a keyed once-marker counts each kind separately', () {
      // `degraded` is the event that needs this. An install with no tile
      // source *and* no forecast has seen two distinct degradations, and
      // collapsing them would answer the question the event exists for —
      // which one — with silence.
      final sink = InMemoryAnalyticsSink();
      final analytics = Analytics(sink: sink, consent: Consent.granted);
      for (var i = 0; i < 5; i++) {
        analytics
          ..trackOnce(
            Event.degraded,
            key: 'noTileSource',
            params: {'kind': 'noTileSource'},
          )
          ..trackOnce(
            Event.degraded,
            key: 'forecastPrior',
            params: {'kind': 'forecastPrior'},
          );
      }

      expect(sink.events, hasLength(2));
      expect(
        sink.events.map((e) => e.params['kind']),
        containsAll(['noTileSource', 'forecastPrior']),
      );
    });

    test('a keyed marker does not collide with an unkeyed one', () {
      final sink = InMemoryAnalyticsSink();
      final analytics = Analytics(sink: sink, consent: Consent.granted)
        ..trackOnce(Event.explainShown)
        ..trackOnce(Event.explainShown, key: 'explainShown');

      // The unkeyed marker is the event name, so a key that happens to equal
      // it must not be treated as the same mark.
      expect(sink.events, hasLength(2));
      analytics.trackOnce(Event.explainShown);
      expect(sink.events, hasLength(2));
    });

    test('a log count is bucketed on the same ladder as elapsed days', () {
      // One ladder, two names. If these ever disagree, one of them was tuned
      // and the other was not.
      for (final n in [0, 1, 3, 7, 14, 30, 500]) {
        expect(bucketCount(n), bucketDays(n), reason: '$n');
      }
    });
  });

  group('the kill switch reports itself', () {
    late Analytics previous;
    late InMemoryAnalyticsSink sink;

    setUp(() {
      previous = Analytics.instance;
      sink = InMemoryAnalyticsSink();
      Analytics.instance = Analytics(sink: sink, consent: Consent.granted);
    });

    tearDown(() => Analytics.instance = previous);

    List<Object?> tripped() => sink.events
        .where((e) => e.event == Event.killSwitchTripped)
        .map((e) => e.params['flag'])
        .toList();

    test('a remote off fires once, on the edge', () {
      final flags = Flags()..applyRemote('{"sync": false}');
      expect(tripped(), ['sync']);

      // Re-applying the same document is not a second incident.
      flags.applyRemote('{"sync": false}');
      expect(tripped(), ['sync']);

      // Back on, then off again, is genuinely a second trip.
      flags
        ..applyRemote('{"sync": true}')
        ..applyRemote('{"sync": false}');
      expect(tripped(), ['sync', 'sync']);
    });

    test('turning a non-kill-switch off is not an incident', () {
      // `paywallExperiment` off is a product decision, not a subsystem being
      // disabled because it is doing damage.
      Flags().applyRemote('{"paywallExperiment": false}');
      expect(tripped(), isEmpty);
    });

    test('a remote off masked by a QA override has not taken effect', () {
      // The event answers two questions at once — was it sent, *and did it
      // take effect*. A local override wins, so nothing was disabled.
      Flags()
        ..override(Flag.sensors, on: true)
        ..applyRemote('{"sensors": false}');
      expect(tripped(), isEmpty);
    });

    test('a malformed document trips nothing', () {
      Flags().applyRemote('not json at all');
      expect(tripped(), isEmpty);
    });

    test('without consent a tripped kill switch collects nothing', () {
      // The gate is `Analytics.track`, and this is the proof that the new call
      // site sits behind it rather than beside it.
      Analytics.instance = Analytics(sink: sink);
      Flags().applyRemote('{"sync": false, "sensors": false}');
      expect(sink.events, isEmpty);
    });
  });

  group('flags', () {
    test('a kill switch is on until something turns it off', () {
      // On by default, because a subsystem that must be switched on remotely
      // is off for every user with no network — which is this app's normal
      // state.
      final flags = Flags();
      for (final flag in Flag.values.where((f) => f.killSwitch)) {
        expect(flags.isOn(flag), isTrue, reason: flag.name);
      }
    });

    test('remote config takes effect immediately', () {
      final flags = Flags();
      expect(flags.isOn(Flag.sync), isTrue);

      flags.applyRemote('{"sync": false}');
      expect(flags.isOn(Flag.sync), isFalse);
      expect(flags.isOverridden(Flag.sync), isTrue);

      // And back, within the same session.
      flags.applyRemote('{"sync": true}');
      expect(flags.isOn(Flag.sync), isTrue);
    });

    test('a QA override beats remote config', () {
      final flags = Flags()..applyRemote('{"sensors": false}');
      expect(flags.isOn(Flag.sensors), isFalse);

      flags.override(Flag.sensors, on: true);
      expect(flags.isOn(Flag.sensors), isTrue);

      flags.clearOverride(Flag.sensors);
      expect(flags.isOn(Flag.sensors), isFalse);
    });

    test('a malformed config changes nothing', () {
      // Half-applying a config is how a kill switch ends up in a state nobody
      // chose.
      final flags = Flags()..applyRemote('{"sync": false}');
      flags.applyRemote('not json at all');
      expect(flags.isOn(Flag.sync), isFalse);
    });

    test('an unknown flag is ignored, not rejected', () {
      // Old app versions live in the wild for years and must keep working
      // when the server starts sending a flag they have never heard of.
      final flags = Flags()
        ..applyRemote('{"sync": false, "somethingFromTheFuture": true}');
      expect(flags.isOn(Flag.sync), isFalse);
    });

    test('the experiment assignment is stable and balanced', () {
      // Stable: the same install always lands in the same arm, including
      // across app updates — an assignment that moved would ruin every
      // experiment spanning a release.
      final flags = Flags(installId: 'install-abc');
      expect(flags.variant(), Flags(installId: 'install-abc').variant());

      final counts = [0, 0];
      for (var i = 0; i < 2000; i++) {
        counts[Flags(installId: 'install-$i').variant()]++;
      }
      // Not exactly even, but nowhere near degenerate.
      expect(counts[0], greaterThan(800));
      expect(counts[1], greaterThan(800));
    });

    test('turning the experiment off puts everyone in the control arm', () {
      final flags = Flags(installId: 'install-abc')
        ..applyRemote('{"paywallExperiment": false}');
      expect(flags.variant(), 0);
    });
  });
}

/// A sink that would reach for the network if it were ever called.
class _NetworkingSink implements AnalyticsSink {
  @override
  void send(AnalyticsEvent event) =>
      HttpClient().getUrl(Uri.parse('https://api.test/v1/analytics'));
}

class _CountingHttpOverrides extends HttpOverrides {
  _CountingHttpOverrides(this.onOpen);

  final void Function() onOpen;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    onOpen();
    return super.createHttpClient(context);
  }
}
