/// P29 · feature flags, experiments, and a kill switch for every risky
/// subsystem.
///
/// Three jobs, one mechanism, because they are the same mechanism with
/// different defaults:
///
/// - **Kill switches** default *on* and exist to be turned off remotely when a
///   subsystem is doing damage. Sensors, background location and sync are the
///   three that can drain a battery or lose data on hardware nobody tested.
/// - **Experiments** decide which paywall a given install sees, deterministically
///   from the install id — so the assignment survives a relaunch, needs no
///   server round trip, and is the same on every screen that asks.
/// - **QA overrides** are local, take precedence over everything, and are the
///   reason a tester can reproduce a variant without an account.
///
/// "Takes effect within one session" is the acceptance criterion, and it is met
/// by construction: [Flags] is read, never cached by callers, and
/// [Flags.applyRemote] replaces the map in place.
library;

import 'dart:convert';

/// Everything that can be switched.
enum Flag {
  /// Kill switches. On by default — a subsystem that has to be turned *on*
  /// remotely is a subsystem that is off for every user who cannot reach the
  /// network, which is this app's normal state.
  sensors(defaultOn: true, killSwitch: true),
  backgroundLocation(defaultOn: true, killSwitch: true),
  sync(defaultOn: true, killSwitch: true),
  notifications(defaultOn: true, killSwitch: true),
  surfaces(defaultOn: true, killSwitch: true),

  /// Collection itself. Off until the consent flow and the endpoint both
  /// exist — see ADR 0022.
  analytics(defaultOn: false),

  /// P23's paywall experiment. Not a boolean: see [variant].
  paywallExperiment(defaultOn: true);

  const Flag({required this.defaultOn, this.killSwitch = false});

  /// What this flag is when nothing has been said about it — offline, on first
  /// launch, and whenever the remote config cannot be reached.
  final bool defaultOn;

  /// Whether turning this off is an emergency action rather than a product
  /// decision. Used by the diagnostics screen and by `Event.killSwitchTripped`.
  final bool killSwitch;
}

/// The live flag state.
///
/// A plain object rather than a provider so that non-widget code — the outbox
/// worker, the notification scheduler, the surface push — can read it without
/// a `ref`. Those are exactly the subsystems the kill switches exist for.
class Flags {
  Flags({Map<Flag, bool>? overrides, this.installId = ''})
    : _local = {...?overrides};

  static Flags instance = Flags();

  /// Stable per install. The experiment assignment is derived from it, so the
  /// same install always lands in the same arm — including offline, including
  /// after a reinstall-from-backup, and without asking anybody.
  String installId;

  final Map<Flag, bool> _local;
  Map<Flag, bool> _remote = const {};

  bool isOn(Flag flag) => _local[flag] ?? _remote[flag] ?? flag.defaultOn;

  /// True when this flag's value did not come from its default.
  bool isOverridden(Flag flag) =>
      _local.containsKey(flag) || _remote.containsKey(flag);

  /// QA's override. Local, wins over remote, survives nothing — it is for a
  /// tester on a device, not for a rollout.
  void override(Flag flag, {required bool on}) => _local[flag] = on;

  void clearOverride(Flag flag) => _local.remove(flag);

  /// Apply a remote config document.
  ///
  /// Unknown keys are ignored rather than rejected: an older app version must
  /// keep working when the server starts sending a flag it has never heard of,
  /// and it will exist in the wild for years (see `workers/README.md`).
  ///
  /// A malformed document changes nothing. Half-applying a config is how a
  /// kill switch ends up in a state nobody chose.
  void applyRemote(String json) {
    final Map<String, Object?> decoded;
    try {
      decoded = jsonDecode(json) as Map<String, Object?>;
    } catch (_) {
      return;
    }

    final next = <Flag, bool>{};
    for (final flag in Flag.values) {
      final value = decoded[flag.name];
      if (value is bool) next[flag] = value;
    }
    _remote = next;
  }

  /// Which arm of the paywall experiment this install is in, 0..[arms).
  ///
  /// Deterministic from [installId], so it needs no network, no storage and no
  /// coordination — and every screen that asks gets the same answer without
  /// anybody having to remember to pass it around.
  ///
  /// A stable hash written out rather than `String.hashCode`, which Dart does
  /// not guarantee across runs or versions: an assignment that changed when
  /// the user updated the app would silently ruin every experiment that
  /// spanned a release.
  int variant({int arms = 2}) {
    if (!isOn(Flag.paywallExperiment) || installId.isEmpty) return 0;
    return _fnv1a(installId) % arms;
  }

  static int _fnv1a(String s) {
    var hash = 0x811c9dc5;
    for (final unit in s.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }
}
// x
