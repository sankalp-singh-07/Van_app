import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P19 · what every surface outside the app is allowed to say.
///
/// These are the acceptance criteria, not a unit test of a data class: "never
/// shows a stale number without a timestamp" and "renders correctly with no
/// data, while estimated, while offline, and while locked" are both properties
/// of this value, because the four renderers were deliberately built to have
/// no opinions of their own.
void main() {
  final now = DateTime(2026, 8, 9, 14);

  Autonomy autonomyFor(VanState van) => computeAutonomy(van);

  const van = VanState(rigIdx: 0);

  group('the four states', () {
    test('empty never renders a number', () {
      final s = SurfaceSnapshot.empty(now);

      expect(s.state, SurfaceState.empty);
      expect(s.hours, isNull);
      // A confident "0d 00h" on a home screen reads as "you have no autonomy".
      expect(s.hero, isNot(contains('0')));
      expect(s.gauges, isEmpty);
      expect(s.sentence, isNot(contains('—')));
    });

    test('estimated is the state before anything is logged', () {
      final s = SurfaceSnapshot.of(
        autonomyFor(van),
        formats: defaultFormats,
        now: now,
      );

      expect(s.state, SurfaceState.estimated);
      expect(s.hours, greaterThan(0));
      expect(s.gauges, hasLength(4));
      // Four rings, four distinct resources, each with a label of its own.
      expect(s.gauges.map((g) => g.key).toSet(), hasLength(4));
      for (final g in s.gauges) {
        expect(g.fraction, inInclusiveRange(0, 1));
        expect(g.label, isNotEmpty);
      }
    });

    test('locked wins over confidence, and withholds the number', () {
      final s = SurfaceSnapshot.of(
        autonomyFor(van),
        formats: defaultFormats,
        now: now,
        locked: true,
      );

      expect(s.state, SurfaceState.locked);

      // Inverted by ADR 0024. The soft lock froze the number and kept
      // displaying it, which shipped the one thing the subscription is for to
      // the home screen and to Siri, free and for good.
      expect(s.hero, kWithheldHero);
      expect(s.hours, isNull);
      expect(s.gauges, isEmpty);

      // `hours` is null rather than merely unrendered because the readers are
      // Swift and Kotlin: a native renderer that can still read the number can
      // still print it, and a gate only the Dart side honours is not a gate.
      expect(s.toJson()['hours'], isNull);

      // Says nothing the number could be worked back out of, and does say the
      // thing the person reading it is actually worried about.
      expect(s.sentence, isNot(contains(defaultFormats.duration(48))));
      expect(s.sentence, contains('still on your phone'));
    });

    test('the binding resource survives the lock, the timing does not', () {
      // The native renderers pick an icon from `bindingKey`, and "it was water"
      // gives away nothing about how long is left. `bindingLine` does, so it
      // goes.
      final s = SurfaceSnapshot.of(
        autonomyFor(van),
        formats: defaultFormats,
        now: now,
        locked: true,
      );

      expect(s.bindingKey, isNotEmpty);
      expect(s.bindingLine, isEmpty);
    });
  });

  group('staleness — the offline state', () {
    final s = SurfaceSnapshot.of(
      autonomyFor(van),
      formats: defaultFormats,
      now: now,
    );

    test('fresh inside the window', () {
      expect(s.isStale(now.add(const Duration(hours: 5))), isFalse);
    });

    test('stale past it, which is what makes a renderer show the age', () {
      expect(s.isStale(now.add(const Duration(hours: 7))), isTrue);
      expect(s.isStale(now.add(const Duration(days: 3))), isTrue);
    });

    test('the threshold travels in the payload, so all three agree', () {
      expect(s.toJson()['staleAfter'], kSurfaceStaleAfter.inMilliseconds);
    });
  });

  group('the payload the native surfaces decode', () {
    test('round-trips every state', () {
      for (final s in [
        SurfaceSnapshot.empty(now),
        SurfaceSnapshot.of(autonomyFor(van), formats: defaultFormats, now: now),
        SurfaceSnapshot.of(
          autonomyFor(van),
          formats: defaultFormats,
          now: now,
          locked: true,
        ),
      ]) {
        final back = SurfaceSnapshot.fromJson(s.toJson());

        expect(back.state, s.state);
        expect(back.hero, s.hero);
        expect(back.hours, s.hours);
        expect(back.bindingKey, s.bindingKey);
        expect(back.bindingLine, s.bindingLine);
        expect(back.gauges, hasLength(s.gauges.length));
        // Millisecond precision, because that is what the wire carries.
        expect(
          back.updatedAt.millisecondsSinceEpoch,
          s.updatedAt.millisecondsSinceEpoch,
        );
      }
    });

    test('every payload carries a timestamp', () {
      // The rule the whole design rests on. There is no constructor that omits
      // it, and this fails if one is ever added.
      for (final s in [
        SurfaceSnapshot.empty(now),
        SurfaceSnapshot.of(autonomyFor(van), formats: defaultFormats, now: now),
      ]) {
        expect(s.toJson()['updatedAt'], isA<int>());
      }
    });

    test('the hero string is formatted by Formats, not by the renderer', () {
      final s = SurfaceSnapshot.of(
        autonomyFor(van),
        formats: const Formats(locale: 'de'),
        now: now,
      );
      // Nothing native ever sees a raw double; a German locale grouping its
      // thousands differently to the dashboard is the bug this prevents.
      expect(s.hero, equals(const Formats(locale: 'de').duration(s.hours!)));
    });
  });

  group('rendersSameAs — what stops the refresh budget being burned', () {
    final a = SurfaceSnapshot.of(
      autonomyFor(van),
      formats: defaultFormats,
      now: now,
    );

    test('a recompute to the same number is not a redraw', () {
      final b = SurfaceSnapshot.of(
        autonomyFor(van),
        formats: defaultFormats,
        now: now.add(const Duration(minutes: 3)),
      );
      expect(a.rendersSameAs(b), isTrue);
    });

    test('a different number is', () {
      final b = SurfaceSnapshot.of(
        autonomyFor(const VanState(rigIdx: 0, freshLitres: 20)),
        formats: defaultFormats,
        now: now,
      );
      expect(a.rendersSameAs(b), isFalse);
    });

    test('so is a change of state at the same number', () {
      final locked = SurfaceSnapshot.of(
        autonomyFor(van),
        formats: defaultFormats,
        now: now,
        locked: true,
      );
      expect(a.rendersSameAs(locked), isFalse);
    });
  });

  group('the Live Activity threshold', () {
    test('runs only inside the window, and never while empty or locked', () {
      final fresh = SurfaceSnapshot.of(
        autonomyFor(van),
        formats: defaultFormats,
        now: now,
      );
      // A van with days left is not an "active low-resource state".
      expect(shouldRunLiveActivity(fresh), isFalse);
      expect(shouldRunLiveActivity(SurfaceSnapshot.empty(now)), isFalse);

      final soon = SurfaceSnapshot.of(
        autonomyFor(const VanState(rigIdx: 0, freshLitres: 4, greyLitres: 4)),
        formats: defaultFormats,
        now: now,
      );
      expect(soon.hours, lessThanOrEqualTo(kLiveActivityWithin.inHours));
      expect(shouldRunLiveActivity(soon), isTrue);

      final lockedAndLow = SurfaceSnapshot.of(
        autonomyFor(const VanState(rigIdx: 0, freshLitres: 4, greyLitres: 4)),
        formats: defaultFormats,
        now: now,
        locked: true,
      );
      // A frozen number is not an unfolding event, however small it is.
      expect(shouldRunLiveActivity(lockedAndLow), isFalse);
    });
  });

  group('copy', () {
    test('the binding line names the resource, never a severity', () {
      final s = SurfaceSnapshot.of(
        autonomyFor(van),
        formats: defaultFormats,
        now: now,
      );

      expect(s.bindingLine, contains(RegExp('water|grey|power|propane')));
      for (final banned in ['low', 'critical', 'warning', 'urgent', '!']) {
        expect(
          s.sentence.toLowerCase(),
          isNot(contains(banned)),
          reason: 'no manufactured urgency: "$banned"',
        );
      }
    });
  });
}
