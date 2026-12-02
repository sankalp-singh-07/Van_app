/// The app's clock, as a provider.
///
/// Riverpod caches a `Provider`'s value until one of its dependencies changes,
/// and `DateTime.now()` is not a dependency — so a provider that read the clock
/// directly answered with whatever time it happened to be first built at, for
/// as long as nothing else invalidated it. That is invisible in a test and
/// invisible in a five-minute session, and wrong in the way this app is
/// actually used: left open in a van for days.
///
/// Three things were reading a frozen clock. The 14-day chart did not roll over
/// at midnight. The soft lock did not engage when a subscription expired
/// mid-session. And the dwell prompt's quiet-hours check was evaluated against
/// the hour the screen was opened rather than the hour it was on.
///
/// [nowProvider] fixes all three by making the clock an ordinary dependency:
/// it ticks, so anything watching it rebuilds. Watchers that only care about
/// the date watch [todayProvider] instead and rebuild once a day, because
/// Riverpod drops a rebuild when the new value equals the old one.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart' show utcDay;

/// How often the clock advances.
///
/// A minute, because every consumer is answering a question measured in hours
/// or days — "has the trial ended", "is it past 21:00", "is it tomorrow" — and
/// a minute is already an order of magnitude finer than any of them. It is also
/// cheap: one timer for the process, and a rebuild that touches a handful of
/// pure providers.
const kClockTick = Duration(minutes: 1);

/// Whether the clock advances on its own.
///
/// Turned on by `bootstrap`, alongside the reporter and the locale — starting
/// the app's background clock is the app's job, in the same way. It is left off
/// everywhere else, which gives a widget test a *frozen* clock: deterministic,
/// which is what a test of a time-dependent screen actually wants, and free of
/// the periodic timer that would otherwise still be outstanding when the test
/// body ends.
///
/// A test that needs time to pass moves it explicitly with
/// [NowNotifier.setForTesting], which is both clearer and more precise than
/// waiting a real minute.
bool kClockTicks = false;

/// Now, in UTC, refreshed every [kClockTick] and on every app resume.
///
/// UTC because everything downstream of it — the log's `occurredAt`, the
/// entitlement's `expiresAt`, the day keys — is UTC. Screens that need local
/// time call `.toLocal()` at the point of display, which is the one place a
/// timezone belongs.
class NowNotifier extends Notifier<DateTime> {
  Timer? _timer;
  AppLifecycleListener? _lifecycle;

  @override
  DateTime build() {
    if (kClockTicks) {
      _timer = Timer.periodic(kClockTick, (_) => _sync());
      // A timer does not fire reliably while the process is suspended, so a
      // phone in a pocket overnight wakes up believing it is still yesterday.
      // The resume hook is what makes the first frame after unlock correct
      // rather than correct-a-minute-later.
      _lifecycle = AppLifecycleListener(onResume: _sync);
    }

    ref.onDispose(() {
      _timer?.cancel();
      _lifecycle?.dispose();
    });
    return DateTime.now().toUtc();
  }

  void _sync() => state = DateTime.now().toUtc();

  /// Move the clock by hand. Tests only — production has exactly one writer.
  @visibleForTesting
  void setForTesting(DateTime at) => state = at.toUtc();
}

final nowProvider = NotifierProvider<NowNotifier, DateTime>(NowNotifier.new);

/// UTC midnight of the current day.
///
/// Watch this rather than [nowProvider] when the question is about a *date*.
/// It changes once a day, so a chart or a day-keyed lookup rebuilds at midnight
/// and not sixty times an hour.
final todayProvider = Provider<DateTime>(
  (ref) => utcDay(ref.watch(nowProvider)),
);
// x
