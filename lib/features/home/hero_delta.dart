import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../../app/account_providers.dart';
import '../../app/clock.dart';
import '../../app/notify_providers.dart' show rateShiftProvider;
import '../../app/providers.dart';
import '../../repo/notify_prefs_repo.dart';

/// How the number moved since the last day this install saw it.
typedef HeroDelta = ({int fromHours, int toHours, int daysApart});

/// **The day-two problem, stated as a provider.**
///
/// The product's differentiator matures on the estimator's schedule: four
/// intervals per resource before a rate is measured, which is weeks. The
/// keep-or-cancel decision is made long before that. So the question this
/// answers is what changes *in the meantime* — and the honest answer is the
/// weather, which moves the number every day and moved it silently.
///
/// **Captured once per session, not derived live.** The baseline has to be
/// rewritten to today, and a card watching the same row would recompute itself
/// to zero and vanish the instant it did. So the comparison is made once, at
/// the shell, against the stored value, and only then is the row updated.
///
/// Null is the common case and the correct one: no baseline yet, the baseline
/// is today's, it is too old to call "yesterday", or the change is too small to
/// be worth saying. A card that reports an hour of drift teaches people to
/// ignore the one that reports a day of it.
class HeroDeltaNotifier extends Notifier<HeroDelta?> {
  @override
  HeroDelta? build() => null;

  /// Read the baseline, decide, then re-baseline. Called once from the shell.
  ///
  /// Silent on every failure. This is a nicety on a dashboard that is already
  /// correct without it, and there is no version of "could not compare your
  /// number to yesterday's" worth showing anyone.
  Future<void> capture() async {
    final store = ref.read(notifyPrefsStoreProvider);
    if (store == null) return;

    final now = ref.read(nowProvider);
    final hours = ref.read(autonomyProvider).totalHours;

    try {
      final marks = await store.readMarks();
      state = _decide(marks, hours: hours, now: now);
      await store.recordHero(hours: hours, at: now);
    } on Object {
      // A dashboard that renders is worth more than a comparison that does not.
    }
  }

  HeroDelta? _decide(
    FirstRunMarks marks, {
    required int hours,
    required DateTime now,
  }) {
    final was = marks.lastHeroHours;
    final at = marks.lastHeroAt;
    if (was == null || at == null) return null;

    // Calendar days apart, in local time, because "yesterday" is a thing the
    // user experiences rather than a 24-hour window. Two opens on the same day
    // compare against the same morning and report nothing the second time.
    final apart = _midnight(now).difference(_midnight(at.toLocal())).inDays;
    if (apart < 1) return null;
    if (apart > kModelParameters.heroBaselineMaxAgeDays) return null;

    if ((hours - was).abs() < kModelParameters.materialHoursThreshold) {
      return null;
    }

    // The model shift card is already explaining this one, in more detail and
    // with the actual rates. Two cards about the same movement is one too many.
    if (ref.read(rateShiftProvider) != null) return null;

    return (fromHours: was, toHours: hours, daysApart: apart);
  }

  DateTime _midnight(DateTime t) => DateTime(t.year, t.month, t.day);
}

final heroDeltaProvider = NotifierProvider<HeroDeltaNotifier, HeroDelta?>(
  HeroDeltaNotifier.new,
);
