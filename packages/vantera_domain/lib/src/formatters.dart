/// Everything that turns a number into text.
///
/// One class, carrying a locale and a unit system, because those two facts
/// decide every formatting question in the app and threading them separately
/// through call sites is how "26 gal" ends up next to "1,234" in a locale that
/// writes "1.234".
///
/// There is no hand-rolled month list, no regex thousands-grouper and no
/// hardcoded date pattern here; `intl` owns all three. A grep for a month name
/// in this repo should return nothing.
library;

import 'package:intl/intl.dart';

import 'measure.dart';

class Formats {
  const Formats({this.locale = 'en', this.system = UnitSystem.metric});

  final String locale;
  final UnitSystem system;

  Formats withSystem(UnitSystem s) => Formats(locale: locale, system: s);

  /// Grouped integer: "12,000" in en, "12.000" in de.
  String integer(num n) =>
      NumberFormat.decimalPattern(locale).format(n.round());

  String decimal(num n, int places) => NumberFormat.decimalPatternDigits(
    locale: locale,
    decimalDigits: places,
  ).format(n);

  /// A quantity in the user's system, rounded to the precision it actually
  /// has. Converts exactly once — [Measure.to] is the only conversion, and the
  /// rounding happens here, on the converted value, never twice.
  String measure(Measure m, {UnitSystem? system, bool withSymbol = true}) {
    final out = m.inSystem(system ?? this.system);
    final text = decimal(out.value, out.decimals);
    return withSymbol ? '$text ${out.unit.symbol}' : text;
  }

  /// "3d 18h" — the app's one number, everywhere.
  String duration(int hours) =>
      '${integer(hours ~/ 24)}d ${integer(hours % 24)}h';

  /// The gauge label. Null means the resource cannot run out.
  String days(double? d) =>
      d == null || d >= 14 ? '14d+' : duration((d * 24).floor());

  /// A height barrier, from centimetres. Metres for metric; feet-and-inches
  /// with the metres alongside for everyone else. The inches are **floored**,
  /// never rounded: this is the number that decides whether a roof fits, and
  /// a clearance shown taller than it really is costs someone theirs.
  String height(int cm) {
    final metres = '${decimal(cm / 100, 1)} m';
    if (system == UnitSystem.metric) return metres;
    final totalInches = (cm / 2.54).floor();
    return '${totalInches ~/ 12}′${totalInches % 12}″ ($metres)';
  }

  /// "9 August" in en, "9. August" in de, "8月9日" in ja.
  String date(DateTime d) => DateFormat.MMMMd(locale).format(d);

  /// "Sat" — the forecast strip's column heading.
  String weekday(DateTime d) => DateFormat.E(locale).format(d);

  /// How old a cached thing is: "just now", "4 h ago", "2 days ago".
  ///
  /// P13's degradation ladder is only honest if the age is on screen, so this
  /// is the one string that must never be omitted from a cached forecast.
  /// Coarse on purpose — "5 h ago" and "5 h 12 min ago" answer the same
  /// question, and the second one implies a precision the forecast does not
  /// have.
  ///
  /// Hardcodes English — `vantera_domain` cannot import `L`. UI that has a
  /// `BuildContext` must use `localizedAge` in `lib/l10n/l10n_bridges.dart`
  /// instead. Kept for domain tests and widget Siri intents that have no
  /// locale. // ponytail: bridge in l10n_bridges.dart, keep domain pure
  String age(Duration d) {
    if (d.inMinutes < 60) return 'just now';
    if (d.inHours < 24) return '${integer(d.inHours)} h ago';
    final days = d.inDays;
    return '${integer(days)} ${days == 1 ? 'day' : 'days'} ago';
  }
}

/// The default formatter, for code with no user context to hand. Anything
/// user-facing should pass the real locale and system instead.
const defaultFormats = Formats();
