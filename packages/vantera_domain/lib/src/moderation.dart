/// Trust and safety, as arithmetic.
///
/// P17 ships user-generated content, and the moment it does, four things stop
/// being product questions and become correctness questions: how often one
/// person may contribute, how much one person's opinion is worth, what a stop's
/// status is when contributors disagree, and what a note is allowed to contain.
/// All four are decided here, in pure Dart, because all four have to be
/// testable against an adversary rather than against a happy path — see
/// `packages/vantera_domain/test/moderation_test.dart`.
///
/// What is deliberately **not** here: image screening and identity. Neither can
/// be done honestly on the device that produced the content — a client that
/// decides its own photo is safe is a client an attacker rewrites. Those are
/// server-side, they do not exist yet, and ADR 0015 states the gate that holds
/// until they do: **nothing a user uploads is ever shown to another user.**
library;

import 'dart:math';

/// One person's statement about one stop.
class Vote {
  const Vote({
    required this.authorId,
    required this.verdict,
    required this.at,
    this.weight = 1,
  });

  final String authorId;

  /// A `ReportVerdict` name — 'working', 'blocked', 'closed', …
  final String verdict;

  final DateTime at;

  /// The author's reputation at the time they voted. See [reputationWeight].
  final double weight;
}

/// What the app believes about a stop, and how sure it is.
class Consensus {
  const Consensus({
    required this.verdict,
    required this.share,
    required this.disagreement,
    required this.asOf,
    required this.voters,
  });

  /// The leading verdict, or null when nobody has said anything.
  final String? verdict;

  /// The leading verdict's share of the total decayed weight, 0..1.
  final double share;

  /// Contributors do not agree, and the UI must say so rather than pick a
  /// side. "3 say working, 2 say blocked" is more useful than a confident
  /// wrong answer, and it is the honest rendering of the data we hold.
  final bool disagreement;

  /// The most recent vote's timestamp — what "last confirmed" reads off.
  final DateTime? asOf;

  /// Distinct authors counted. "3 vans this week" is a people count, not a
  /// vote count, so one enthusiast tapping Confirm six times still reads as
  /// one van.
  final int voters;
}

/// A verdict is settled only when it holds **strictly more** than this share.
///
/// Two thirds rather than a bare majority: at 51 % the "winner" is noise, and
/// showing it as settled is how a working tap gets marked closed by two people
/// who arrived during a maintenance window.
///
/// Strictly, because exactly two thirds is where a lone capped dissenter lands
/// by construction — [kMaxAuthorShare] pins them at a third — and a dissenting
/// voice the UI never mentions is a report the user paid to make and nobody
/// ever saw.
const kConsensusThreshold = 2 / 3;

/// No single author may contribute more than this share of the total weight.
///
/// **This is the line that stops one bad actor flipping a stop**, and it is a
/// cap on the *aggregate*, not on the vote: someone with a hundred sock puppets
/// still needs the puppets. A third is chosen so that one author can never on
/// their own exceed [kConsensusThreshold], whatever their reputation.
const kMaxAuthorShare = 1 / 3;

/// How long a vote takes to lose half its weight.
///
/// A confirmation is a statement about a moment. Three weeks later it is still
/// evidence, but it is not the same evidence, and a stop whose last visitor
/// came in April should not read as confidently open in September.
const kVoteHalfLife = Duration(days: 45);

/// Reputation, from a contributor's accepted and rejected history.
///
/// Bounded on both ends on purpose. The floor is above zero because silencing
/// someone entirely is a moderation decision, not an arithmetic one, and it
/// belongs to a human with an appeals path. The ceiling exists because no
/// contributor should be able to outvote a crowd — reputation buys tie-breaks,
/// not authority.
double reputationWeight({required int accepted, required int rejected}) {
  final total = accepted + rejected;
  if (total == 0) return 1;
  // Laplace-smoothed acceptance rate, so one rejection out of one does not
  // read as "always wrong".
  final rate = (accepted + 1) / (total + 2);
  return (rate * 2).clamp(0.25, 1.75);
}

/// What the stop's status is, given everything anyone has said about it.
///
/// Weights decay with [kVoteHalfLife] and are capped per author at
/// [kMaxAuthorShare]. Both are applied *before* the verdicts are compared,
/// which is the only ordering that makes the cap mean anything.
Consensus resolveReports(List<Vote> votes, {DateTime? now}) {
  if (votes.isEmpty) {
    return const Consensus(
      verdict: null,
      share: 0,
      disagreement: false,
      asOf: null,
      voters: 0,
    );
  }

  final at = now ?? DateTime.now();

  // Decayed weight per (author, verdict), and per author overall.
  final byAuthor = <String, double>{};
  final byAuthorVerdict = <String, Map<String, double>>{};
  DateTime? latest;

  for (final v in votes) {
    final ageDays = at.difference(v.at).inMinutes / (60 * 24);
    // A vote timestamped in the future is a clock skew, not evidence of
    // anything; it decays as if it were cast now rather than gaining weight.
    final decay = _halfLife(ageDays < 0 ? 0 : ageDays);
    final w = v.weight * decay;

    byAuthor.update(v.authorId, (x) => x + w, ifAbsent: () => w);
    byAuthorVerdict
        .putIfAbsent(v.authorId, () => {})
        .update(v.verdict, (x) => x + w, ifAbsent: () => w);
    if (latest == null || v.at.isAfter(latest)) latest = v.at;
  }

  final rawTotal = byAuthor.values.fold(0.0, (a, b) => a + b);
  if (rawTotal <= 0) {
    return Consensus(
      verdict: null,
      share: 0,
      disagreement: false,
      asOf: latest,
      voters: byAuthor.length,
    );
  }

  // Cap each author's contribution at [kMaxAuthorShare] of the total.
  //
  // "Share of the total" is circular — capping an author lowers the total,
  // which lowers the cap — so it is solved directly instead of iterated. If an
  // author is to end at share `s` of a total made of themselves plus `others`,
  // then `w = s/(1-s) * others`, and `w/(w+others) == s` falls straight out.
  //
  // Iterating instead is the trap: each pass lowers the ceiling, the ceiling
  // lowers the total, and a dominant author is ground down until every
  // contributor sits at the cap — which silently deletes the reputation and
  // recency weighting this function exists to apply.
  const factor = kMaxAuthorShare / (1 - kMaxAuthorShare);
  final capped = {
    for (final e in byAuthor.entries)
      e.key: min(e.value, (rawTotal - e.value) * factor),
  };

  // Redistribute each author's capped weight across the verdicts they voted
  // for, in the proportion they voted them.
  final byVerdict = <String, double>{};
  for (final entry in byAuthorVerdict.entries) {
    final authorRaw = byAuthor[entry.key]!;
    final scale = authorRaw == 0 ? 0.0 : capped[entry.key]! / authorRaw;
    for (final v in entry.value.entries) {
      byVerdict.update(
        v.key,
        (x) => x + v.value * scale,
        ifAbsent: () => v.value * scale,
      );
    }
  }

  final total = byVerdict.values.fold(0.0, (a, b) => a + b);
  final leader = byVerdict.entries.reduce(
    // Ties break on the verdict name so the same votes always render the same
    // status — a stop that alternates between "working" and "closed" on every
    // rebuild is a bug report.
    (a, b) =>
        b.value > a.value || (b.value == a.value && b.key.compareTo(a.key) < 0)
        ? b
        : a,
  );
  final share = total <= 0 ? 0.0 : leader.value / total;

  return Consensus(
    verdict: leader.key,
    share: share,
    // A single unanimous voice is not a disagreement, however small its share
    // of nothing. Disagreement requires somebody to disagree with.
    disagreement: byVerdict.length > 1 && share <= kConsensusThreshold + 1e-9,
    asOf: latest,
    voters: byAuthor.length,
  );
}

double _halfLife(double ageDays) =>
    pow(0.5, ageDays / (kVoteHalfLife.inMinutes / (60 * 24))).toDouble();

/// How many contributions one person may make, per window.
///
/// Generous, because the target is a flood and not an enthusiast: someone
/// working through a campsite genuinely does confirm eight stops in an
/// afternoon, and a limit that catches them is a limit that teaches users the
/// button is broken.
class RateLimit {
  const RateLimit({
    this.perHour = 30,
    this.perDay = 120,
    this.window = const Duration(hours: 1),
  });

  final int perHour;
  final int perDay;
  final Duration window;

  /// Whether one more contribution is allowed, given [recent] timestamps.
  ///
  /// [recent] may contain anything; only the last day is looked at, so callers
  /// can pass the whole local report history without pre-filtering it.
  bool allows(Iterable<DateTime> recent, {DateTime? now}) {
    final at = now ?? DateTime.now();
    var hour = 0;
    var day = 0;
    for (final t in recent) {
      final age = at.difference(t);
      if (age.isNegative || age > const Duration(days: 1)) continue;
      day++;
      if (age <= window) hour++;
    }
    return hour < perHour && day < perDay;
  }
}

/// Redact the things a free-text note must never carry off the device.
///
/// This is not spam filtering and it is not an attempt to understand the note.
/// It removes the two categories that turn a helpful comment into a data breach
/// — a contact detail somebody typed on a stranger's behalf, and a coordinate
/// that would smuggle a position into a payload the location primer promised
/// would never carry one.
///
/// Applied at the point the note is *written*, not the point it is displayed:
/// a redaction that only runs on render is a redaction that the sync payload
/// skipped.
///
/// ponytail: pattern-matching, so it catches the careless case and not the
/// determined one — "call oh seven nine..." sails through. The backstop is
/// server-side review before a note is shown to anyone, which is the same gate
/// photos wait behind (ADR 0015). Upgrade this only if review volume proves it
/// is worth it; do not upgrade it *instead of* the review.
String scrubNote(String note) => note
    .replaceAll(_email, '[removed]')
    .replaceAll(_intlPhone, '[removed]')
    .replaceAllMapped(_longPhone, (m) => m[1] ?? '[removed]')
    .replaceAll(_coordinate, '[removed]')
    .trim();

final _email = RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+');

/// `+33 6 12 34 56 78` — a country prefix plus seven or more digits. The `+` is
/// what makes seven digits enough to be sure.
final _intlPhone = RegExp(r'\+[\s.\-()]*\d(?:[\s.\-()]*\d){6,}');

/// A date, optionally with a time. Matched only so it can be *kept*: the digit
/// run in `2026-08-09 12:30` is ten and would otherwise read as a phone number,
/// leaving `[removed]:30` in the middle of somebody's opening hours.
const _dateTime = r'\d{4}-\d{2}-\d{2}(?:[T ]\d{1,2}:\d{2}(?::\d{2})?)?';

/// Nine or more digits with separators, and no `+`.
///
/// Nine rather than seven so an ISO date (`2026-08-09`, eight digits) survives
/// — dates are the single most common thing in these notes, and redacting
/// "closed until 2026-09-01" destroys the note to protect nothing.
///
/// Group 1 is the date-time escape hatch above; when it matched, the text is
/// put back unchanged.
final _longPhone = RegExp(
  '($_dateTime)|'
  r'\d(?:[\s.\-()]*\d){8,}',
);

/// A decimal coordinate pair, `44.85123, -0.57733`. Three decimal places is
/// ~100 m: below that it is a price or a tank size, above it is somewhere
/// somebody parked.
final _coordinate = RegExp(r'-?\d{1,3}\.\d{3,}\s*[,;]\s*-?\d{1,3}\.\d{3,}');
