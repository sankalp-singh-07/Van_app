/// P14's prose. Every sentence the plan screen says, assembled from numbers the
/// simulation produced.
///
/// Separate from `simulate.dart` for one reason: the simulation must be
/// readable as arithmetic, and string assembly is the part most likely to grow.
/// Keeping them apart means a copy change cannot quietly become a model change.
///
/// **These are templates, and that is the design.** They have to be correct at
/// 400 m in a valley with no signal, which rules out generating them anywhere
/// but on the device — see `docs/adr/0012-weather-and-solar-forecast.md`.
library;

import 'forecast.dart';
import 'formatters.dart';
import 'service_finder.dart';
import 'simulate.dart';

/// "Wed — power takes over, solar at 41 % of today's."
///
/// Null when the constraint never changes over the window, which is the common
/// case and must render as nothing rather than as a sentence hedging about
/// stability.
String? handoverSentence(Plan plan, {Formats formats = defaultFormats}) {
  final i = plan.handoverIndex;
  if (i == null) return null;

  final when = _when(i, plan.days[i].day, formats);
  final reasons = handoverReasons(plan);
  final because = reasons.isEmpty ? '' : ', ${reasons.join(', ')}';
  return '${_capitalise(when)} — ${_short(plan.days[i].bindingKey)} '
      'takes over$because.';
}

/// Why the constraint handed over, in the user's words, from the numbers
/// rather than from a lookup table.
///
/// Solar first, because that is the term that actually moves day to day; the
/// stop is named second when the outgoing constraint was serviced on the way
/// here, which is the design's "after dump". Empty when nothing moved enough to
/// be worth naming — an unexplained flip is better than an invented reason.
///
/// Shared with the home screen's outlook strip, which takes exactly this as its
/// `because`.
List<String> handoverReasons(Plan plan) {
  final i = plan.handoverIndex;
  if (i == null) return const [];

  final day = plan.days[i];
  final was = plan.days.first;
  final reasons = <String>[];

  if (was.solarWh > 0) {
    final ratio = day.solarWh / was.solarWh;
    // Inside ±15 % the array did not meaningfully change and saying it did
    // would be noise dressed as an explanation.
    if (ratio < 0.85 || ratio > 1.15) {
      reasons.add('solar at ${(ratio * 100).round()} % of today’s');
    }
  }

  final serviced = plan.days
      .take(i)
      .expand((d) => d.actions)
      .any((a) => a.resourceKey == was.bindingKey);
  if (serviced) reasons.add('after the ${_short(was.bindingKey)} stop');

  return reasons;
}

/// "Dump grey Tuesday at Aire de Périgueux, fill fresh at the same stop."
///
/// The plan sentence is a template, never a generated one. It has to be correct
/// with no network, no model server and no room for a plausible hallucination —
/// see `docs/adr/0012-weather-and-solar-forecast.md`.
///
/// [stopFor] is the *only* way a place name can enter this string, and it is
/// backed by the local service-point table. With no lookup, or a lookup that
/// returns nothing, the sentence still says what to do and simply does not say
/// where — which is the honest failure. This is the structural version of the
/// acceptance criterion "no generated sentence can name a service point that is
/// not in the local cache": there is no other source of a name to draw on.
String? planSentence(
  Plan plan, {
  ServicePoint? Function(String resourceKey)? stopFor,
  Formats formats = defaultFormats,
}) {
  DayPlan? first;
  for (final d in plan.days) {
    if (d.actions.isNotEmpty) {
      first = d;
      break;
    }
  }
  if (first == null) return null;

  final when = _when(first.index, first.day, formats);
  final parts = <String>[];
  String? namedId;

  for (final a in first.actions) {
    final stop = stopFor?.call(a.resourceKey);
    final where = stop == null
        ? ''
        : stop.id == namedId
        ? ' at the same stop'
        : ' at ${stop.name}';
    if (stop != null) namedId = stop.id;
    parts.add(parts.isEmpty ? '${a.phrase} $when$where' : '${a.phrase}$where');
  }

  return '${_capitalise(parts.join(', '))}.';
}

/// "today", "tomorrow", "Wed".
String _when(int index, DateTime day, Formats formats) => switch (index) {
  0 => 'today',
  1 => 'tomorrow',
  _ => formats.weekday(day.toLocal()),
};

String _short(String key) => switch (key) {
  'water' => 'fresh water',
  'grey' => 'grey water',
  'power' => 'power',
  _ => 'propane',
};

String _capitalise(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Which of the three horizon sentences the reveal is entitled to say.
///
/// The reveal's hero is a duration — "3d 14h" — and a duration is a quantity,
/// not a plan. A weekday is what somebody repeats to the person in the
/// passenger seat. But one sentence cannot cover the range this model
/// produces, and the two edges are where a confident weekday becomes a lie.
enum HorizonBand {
  /// Runs dry today or tomorrow. Name a part of the day, never a weekday:
  /// "Saturday" on a Saturday morning is worse than saying nothing.
  today,

  /// Runs dry tomorrow. Same sentences, different opening word.
  tomorrow,

  /// The run-dry day falls inside real forecast. Name the weekday.
  dated,

  /// Past what the forecast actually covers. Name nothing — the duration on
  /// screen is already the honest answer.
  beyond,
}

/// Rough part of the day, for the [HorizonBand.imminent] sentence.
///
/// Deliberately coarse. Every resource carries an uncertainty band (see
/// `_band` in `autonomy.dart`), so "8 PM" claims a precision the model does not
/// have — and that band is the reason anything here is trusted at all. Spending
/// it to make one sentence punchier is a bad trade.
enum PartOfDay { morning, afternoon, evening, night }

/// When the van runs dry, and how precisely the app is allowed to say so.
///
/// The near band is decided by the **calendar**, not by an hours threshold.
/// An "under 36 hours" rule sounds equivalent and is not: 35 hours from 23:00
/// lands the morning of the day after tomorrow, which a part-of-day sentence
/// would announce as "tomorrow morning" and be wrong by a day. Asking which
/// date it falls on cannot produce that class of error at all.
///
/// [realForecastDays] is how many *leading* days of the window came from
/// something better than the flat prior — see [leadingRealForecastDays]. The
/// far test is not "is it within seven days": it is whether every day up to the
/// one being named is real forecast, because a weekday derived from climatology
/// is an invented number in the charter's sense. That is also why a rig with a
/// fortnight of water correctly gets [HorizonBand.beyond] rather than a
/// confidently wrong Tuesday.
({HorizonBand band, DateTime at, PartOfDay part}) autonomyHorizon({
  required int totalHours,
  required DateTime now,
  required int realForecastDays,
}) {
  final at = now.add(Duration(hours: totalHours));
  final part = switch (at.hour) {
    < 12 => PartOfDay.morning,
    < 17 => PartOfDay.afternoon,
    < 22 => PartOfDay.evening,
    _ => PartOfDay.night,
  };

  // Calendar days between today and the run-dry date, not elapsed 24 h blocks.
  final today = DateTime(now.year, now.month, now.day);
  final then = DateTime(at.year, at.month, at.day);
  final index = then.difference(today).inDays;

  return (
    band: switch (index) {
      <= 0 => HorizonBand.today,
      1 => HorizonBand.tomorrow,
      _ when index < realForecastDays => HorizonBand.dated,
      _ => HorizonBand.beyond,
    },
    at: at,
    part: part,
  );
}

/// How many days from the start of [days] are better than the flat prior.
///
/// Leading rather than total, and it stops at the first prior day: the question
/// this answers is "may the app name *this* date", and a real Friday behind a
/// guessed Wednesday does not make Friday knowable.
int leadingRealForecastDays(Iterable<DayForecast> days) {
  var n = 0;
  for (final d in days) {
    if (d.rung == ForecastRung.prior) break;
    n++;
  }
  return n;
}
