/// P18 · what the app is allowed to say when it is not open.
///
/// A notification is the app interrupting someone who is asleep in the vehicle
/// it is talking about. So the rules here are stricter than anywhere else in
/// the codebase, and they are rules rather than review guidance because copy
/// review does not survive contact with a growth target:
///
///  * **Every line is derived.** [VanNotification.derivedFrom] names the model
///    output the sentence was assembled from, and `notification_test.dart`
///    asserts that every planned notification has one. There is no path in this
///    file that produces a sentence from anything but a number the simulation
///    computed.
///  * **Nothing is scheduled that could not be computed in a valley.**
///    [VanNotification.serverDependent] exists so a future push can be marked
///    honestly; everything this file emits is `false`, and that is asserted.
///  * **Two categories, separately controllable.** [NotifyCategory.operational]
///    is "your grey tank fills tomorrow". [NotifyCategory.lifecycle] is "your
///    trial ends on the 15th". A user who wants the first and not the second is
///    making a reasonable request and [NotifySettings] honours it. Both off is
///    the global off, and it is honoured by construction — [applyPolicy] has
///    nothing left to return.
///  * **No manufactured urgency.** There is no "last chance", no countdown, no
///    badge. The trial notifications say what happens and when, and say that
///    nothing happens until then.
///
/// Pure and clockless: [now] is always a parameter, which is what makes the
/// quiet-hours and frequency-cap rules testable rather than aspirational.
library;

/// The two things the app is allowed to interrupt someone about.
///
/// Deliberately not one enum value per notification. The user's decision is
/// "do I want to be told about my van" and "do I want to be told about my
/// subscription"; a settings screen with six switches is a settings screen
/// nobody reads.
enum NotifyCategory { operational, lifecycle }

/// Nothing is delivered between 21:00 and 08:00 local. A van dweller is asleep
/// in the van, roughly a metre from the phone.
///
/// The same window `dwellPromptProvider` uses for its in-app ask, and it is
/// defined here so that the two cannot drift apart.
const kQuietFromHour = 21;
const kQuietUntilHour = 8;

/// Operational notifications per rolling seven days.
///
/// Five is one every day and a half at worst. The design's set has four
/// distinct operational messages and most weeks will produce one or none;
/// the cap exists for the week where the weather turns, the grey tank fills
/// and the propane runs out at once, which would otherwise be four in a day.
///
/// Lifecycle is not capped, because there are exactly two of them in the
/// product's whole lifetime and dropping "your trial ends today" to stay under
/// a cap would be the dishonest failure mode.
const kOperationalWeeklyCap = 5;

/// One thing the app wants to say, and the evidence it is entitled to say it.
class VanNotification {
  const VanNotification({
    required this.key,
    required this.category,
    required this.at,
    required this.title,
    required this.body,
    required this.derivedFrom,
    this.route,
    this.expiresAt,
    this.serverDependent = false,
  });

  /// Stable identity, and the dedupe key. Two runs of the planner over the same
  /// model must produce the same key for the same fact, or a user who opens the
  /// app twice gets told twice.
  final String key;

  final NotifyCategory category;

  /// Local wall-clock time to deliver at. [applyPolicy] may move it out of
  /// quiet hours; nothing else may move it.
  final DateTime at;

  final String title;
  final String body;

  /// Which model output this sentence was assembled from. Not shown to the
  /// user — this is the provenance the acceptance test greps for, and the
  /// thing that makes "never invent a number" checkable instead of cultural.
  final String derivedFrom;

  /// Router path to open on tap — the app's own, because a notification that
  /// lands the user on the dashboard when it was about the forecast has wasted
  /// the one tap it was given. Null means "just open the app".
  final String? route;

  /// After this the sentence stops being true and must not be delivered late.
  /// A "your limit is 1 day away" pushed out of quiet hours into tomorrow
  /// morning is a lie by eight hours, so it is dropped instead.
  final DateTime? expiresAt;

  /// True only for a notification that genuinely cannot be computed on device.
  /// Nothing in this file sets it; it exists so that when P22's backend can
  /// push, the difference is stated in the type rather than discovered.
  final bool serverDependent;

  VanNotification at_(DateTime when) => VanNotification(
    key: key,
    category: category,
    at: when,
    title: title,
    body: body,
    derivedFrom: derivedFrom,
    route: route,
    expiresAt: expiresAt,
    serverDependent: serverDependent,
  );

  /// Stable 31-bit id for the platform scheduler, which keys on an int.
  ///
  /// [key.hashCode] is not stable across runs on the VM; this is, which is what
  /// makes "reschedule the same fact and it replaces rather than duplicates"
  /// work across a relaunch.
  int get platformId {
    var h = 0;
    for (final c in key.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return h;
  }
}

/// The two switches, and nothing else.
class NotifySettings {
  const NotifySettings({this.operational = true, this.lifecycle = true});

  final bool operational;
  final bool lifecycle;

  /// Both off. Not a third switch — a third switch is a third thing that can
  /// disagree with the other two.
  bool get silent => !operational && !lifecycle;

  bool allows(NotifyCategory c) =>
      c == NotifyCategory.operational ? operational : lifecycle;
}

/// **The gate.** Everything the app is about to schedule passes through here.
///
/// [alreadyScheduled] is the set of keys the ledger has already seen, so a fact
/// is announced once and only once. [recentOperational] is the fire time of
/// every operational notification in the trailing window, which is what the cap
/// counts — including ones scheduled in an earlier session, because a cap that
/// resets on relaunch is not a cap.
///
/// Order matters: category filter, then dedupe, then quiet hours, then
/// staleness, then the cap. Capping before the quiet-hours shift would spend
/// budget on notifications that are about to be dropped for being stale.
/// [locked] withholds every [NotifyCategory.operational] notification.
///
/// A locked install must not keep pushing "your grey tank fills on Thursday":
/// that sentence is the paid product, delivered to the lock screen, for free
/// and forever. Filtered here rather than at the planners because there are
/// four of them and a rule enforced in three places is a leak in the fourth —
/// this is the one gate every candidate already passes through.
///
/// [NotifyCategory.lifecycle] is deliberately *not* filtered. Those are the
/// subscription's own messages — the trial reminder, the receipt, the notice
/// that it lapsed — and suppressing them because the subscription lapsed is
/// both circular and precisely the disclosure the stores require.
List<VanNotification> applyPolicy(
  List<VanNotification> candidates, {
  NotifySettings settings = const NotifySettings(),
  Set<String> alreadyScheduled = const {},
  List<DateTime> recentOperational = const [],
  bool locked = false,
  required DateTime now,
}) {
  final shifted = <VanNotification>[];
  for (final n in candidates) {
    if (!settings.allows(n.category)) continue;
    if (locked && n.category == NotifyCategory.operational) continue;
    if (alreadyScheduled.contains(n.key)) continue;

    final when = nextAudibleTime(n.at.isBefore(now) ? now : n.at);
    // Shifted past the point where the sentence is still true. Dropping it is
    // the honest outcome; delivering it late is how an app ends up telling you
    // at 08:00 about a tank that filled at 23:00.
    if (n.expiresAt != null && when.isAfter(n.expiresAt!)) continue;
    shifted.add(n.at_(when));
  }
  shifted.sort((a, b) => a.at.compareTo(b.at));

  final spent = [...recentOperational];
  final out = <VanNotification>[];
  for (final n in shifted) {
    if (n.category == NotifyCategory.operational) {
      final since = n.at.subtract(const Duration(days: 7));
      final inWindow = spent
          .where((t) => t.isAfter(since) && !t.isAfter(n.at))
          .length;
      if (inWindow >= kOperationalWeeklyCap) continue;
      spent.add(n.at);
    }
    out.add(n);
  }
  return out;
}

/// [at], or the next 08:00 if [at] falls inside quiet hours.
DateTime nextAudibleTime(DateTime at) {
  if (at.hour >= kQuietUntilHour && at.hour < kQuietFromHour) return at;
  // Before 08:00 is this morning; 21:00 or later is tomorrow morning.
  final base = at.hour < kQuietUntilHour ? at : at.add(const Duration(days: 1));
  return DateTime(base.year, base.month, base.day, kQuietUntilHour);
}

bool inQuietHours(DateTime at) =>
    at.hour < kQuietUntilHour || at.hour >= kQuietFromHour;
