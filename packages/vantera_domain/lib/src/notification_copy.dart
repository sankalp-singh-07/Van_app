/// P18's prose. Every sentence a notification says, assembled from numbers the
/// P14 simulation and the P5 estimator produced.
///
/// Separate from `notifications.dart` for the same reason `plan_language.dart`
/// is separate from `simulate.dart`: the policy — categories, quiet hours, the
/// weekly cap — has to be readable as rules, and string assembly is the part
/// most likely to grow. Keeping them apart means a copy change cannot quietly
/// become a policy change.
library;

import 'formatters.dart';
import 'measure.dart';
import 'notifications.dart';
import 'simulate.dart';

/// Where to go and how far, for the second line of an operational alert.
/// Supplied by the caller from the local service-point table — this package
/// cannot see it, and inventing a place name is the one failure the design
/// board calls out by name.
typedef NearestStop = ({String name, double km, int? minutes});

/// How full a grey tank has to be before it is worth saying so on its own.
///
/// 85 %, which on a 45 L cassette is about a day and a half of two people. Any
/// lower and the message arrives while there is still nothing to do about it,
/// which is how a useful notification becomes one that gets swiped away.
const _greyFullFraction = 0.85;

/// 09:00 local on [day]'s date. The lifecycle notifications' slot: past the
/// quiet window, before most people are driving.
DateTime _morningOf(DateTime day) => DateTime(day.year, day.month, day.day, 9);

String _capitalise(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// **The operational set.** Design board H2, assembled from the P14 simulation.
///
/// [capacities] is `resourceCapacities(van)` — the same map the simulation ran
/// against, so "88 %" and the gauge agree by construction.
List<VanNotification> operationalAlerts({
  required Plan plan,
  required Map<String, double> capacities,
  NearestStop? Function(String resourceKey)? stopFor,
  Formats formats = defaultFormats,
  required DateTime now,
}) {
  if (plan.isEmpty) return const [];

  final today = plan.days.first;
  final out = <VanNotification>[];
  final dayKey = _dayKey(now);

  // 1 — the binding constraint is inside two days. The design's "Water is your
  // limit now. 1 day, 6 hours." The number is the same `days` the hero renders.
  if (today.days < 2) {
    final key = today.bindingKey;
    out.add(
      VanNotification(
        key: 'limit:$key:$dayKey',
        category: NotifyCategory.operational,
        at: now,
        // A "1 day 6 hours" claim is wrong by lunchtime tomorrow.
        expiresAt: now.add(const Duration(hours: 12)),
        title:
            '${_capitalise(_short(key))} is your limit now. '
            '${formats.duration((today.days * 24).floor())}.',
        body: _whereOrWhatIsLeft(
          key,
          stop: stopFor?.call(key),
          remaining: today.headroom[key] ?? 0,
          formats: formats,
        ),
        derivedFrom:
            'plan day 0 · binding=$key · days=${today.days.toStringAsFixed(2)}',
        route: '/log',
      ),
    );
  }

  // 2 — grey is nearly full even though something else binds. A full grey tank
  // stops the van regardless of what the model says runs out first, and it is
  // the one resource whose *fullness* rather than emptiness is the constraint.
  final greyCap = capacities['grey'] ?? 0;
  if (today.bindingKey != 'grey' && greyCap > 0) {
    final full = 1 - ((today.headroom['grey'] ?? greyCap) / greyCap);
    if (full >= _greyFullFraction) {
      final stop = stopFor?.call('grey');
      out.add(
        VanNotification(
          key: 'grey-full:$dayKey',
          category: NotifyCategory.operational,
          at: now,
          expiresAt: now.add(const Duration(days: 1)),
          title: 'Grey tank at ${(full * 100).round()} %.',
          body: stop == null
              ? '${formats.measure(Measure.litres(greyCap * (1 - full)))} of '
                    'space left.'
              : _stopLine('a dump point', stop, formats),
          derivedFrom:
              'plan day 0 · grey headroom '
              '${(today.headroom['grey'] ?? greyCap).toStringAsFixed(1)} of '
              '${greyCap.toStringAsFixed(1)} L',
          route: '/log',
        ),
      );
    }
  }

  // 3 — the constraint hands over later in the window. The design's "Three
  // cloudy days ahead. / Power becomes your limit on Thursday instead of
  // water." Both halves fall out of `simulateDays`; nothing here is authored.
  final flip = plan.handoverIndex;
  if (flip != null) {
    final day = plan.days[flip];
    final dull = _dullDays(plan);
    out.add(
      VanNotification(
        key: 'handover:${_dayKey(day.day)}',
        category: NotifyCategory.operational,
        // The morning before it happens: soon enough to act, late enough that
        // the forecast it rests on is worth acting on.
        at:
            _morningOf(
              plan.days[flip - 1].day.toLocal(),
            ).isAfter(now.add(const Duration(minutes: 5)))
            ? _morningOf(plan.days[flip - 1].day.toLocal())
            : now,
        expiresAt: day.day.toLocal().add(const Duration(hours: 12)),
        title: dull >= 2
            ? '${_capitalise(_count(dull))} cloudy days ahead.'
            : 'Your constraint changes ${_when(flip, day.day, formats)}.',
        // Two clauses, both measured. The days figure is that day's own model
        // output, so the notification answers "and then what" rather than
        // leaving it. The solar clause is the same ratio `handoverReasons`
        // computes for the outlook strip; it is omitted when the array did not
        // meaningfully move, because an unexplained flip beats an invented
        // cause.
        body:
            '${_capitalise(_short(day.bindingKey))} becomes your limit '
            '${_when(flip, day.day, formats)} instead of '
            '${_short(plan.days.first.bindingKey)} — '
            '${formats.days(day.days)} from then'
            '${_solarClause(plan, day)}.',
        derivedFrom:
            'plan handover at index $flip · '
            '${plan.days.first.bindingKey}→${day.bindingKey} · '
            'solar ${day.solarWh.round()} of ${plan.days.first.solarWh.round()} Wh',
        route: '/forecast',
      ),
    );
  }

  return out;
}

// The lifecycle set (design board E2, D5/D7) is deliberately gone. Telling
// someone their trial or subscription is about to end is a churn prompt however
// politely it is worded — the store already sends its own renewal mail, and the
// app has nothing to add. `NotifyCategory.lifecycle` is kept only so old ledger
// rows still parse; nothing produces one.

/// ", solar at 41 % of today's", or nothing.
String _solarClause(Plan plan, DayPlan day) {
  final today = plan.days.first.solarWh;
  if (today <= 0) return '';
  final ratio = day.solarWh / today;
  // Same ±15 % band `handoverReasons` uses, and for the same reason.
  if (ratio >= 0.85 && ratio <= 1.15) return '';
  return ', solar at ${(ratio * 100).round()} % of today’s';
}

/// How many days in the window make materially less solar than today. The
/// "three cloudy days ahead" claim, and it is a count of model outputs rather
/// than a weather adjective.
int _dullDays(Plan plan) {
  final today = plan.days.first.solarWh;
  if (today <= 0) return 0;
  return plan.days.skip(1).where((d) => d.solarWh < today * 0.7).length;
}

/// The second line of an operational alert: where to go, or — with nothing
/// cached — what is actually left. Never both, and never neither.
String _whereOrWhatIsLeft(
  String key, {
  required NearestStop? stop,
  required double remaining,
  required Formats formats,
}) {
  if (stop != null) return _stopLine(_nearestLabel(key), stop, formats);
  final left = formats.measure(canonicalMeasure(key, remaining));
  return key == 'grey' ? '$left of space left.' : '$left left at today’s rate.';
}

String _stopLine(String what, NearestStop stop, Formats formats) {
  final distance = formats.measure(Measure.kilometres(stop.km));
  final when = stop.minutes == null
      ? ''
      : ', ${formats.integer(stop.minutes!)} min away';
  return '${_capitalise(what)} at ${stop.name} — $distance$when.';
}

String _nearestLabel(String key) => switch (key) {
  'water' => 'nearest tap',
  'grey' => 'nearest dump point',
  'propane' => 'nearest refill',
  _ => 'nearest hookup',
};

String _count(int n) => switch (n) {
  2 => 'two',
  3 => 'three',
  4 => 'four',
  5 => 'five',
  6 => 'six',
  _ => '$n',
};

String _dayKey(DateTime d) {
  final u = d.toUtc();
  return '${u.year}-${u.month.toString().padLeft(2, '0')}-'
      '${u.day.toString().padLeft(2, '0')}';
}

/// "today", "tomorrow", "Wed" — the same three words `plan_language.dart` uses,
/// because a notification and the screen it opens must not name the same day
/// differently.
String _when(int index, DateTime day, Formats formats) => switch (index) {
  0 => 'today',
  1 => 'tomorrow',
  _ => 'on ${formats.weekday(day.toLocal())}',
};

String _short(String key) => switch (key) {
  'water' => 'fresh water',
  'grey' => 'grey water',
  'power' => 'power',
  _ => 'propane',
};

// There is deliberately no trial-ending or renewal notification. The app never
// tells anyone their trial is about to end or that a subscription is about to
// renew: both stores already send that mail themselves, and anything we add on
// top is a churn prompt however politely it is worded.
