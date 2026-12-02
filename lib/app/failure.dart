/// P27 · the error taxonomy, mapped onto the design's State Rules.
///
/// The rules say what an error is allowed to look like: offline is quiet,
/// degradation is stated, what is known is always shown, and there is never a
/// red banner or a blocking dialog. That is a promise about *presentation*, and
/// a promise about presentation is kept or broken at the point where a caught
/// exception becomes a widget.
///
/// So classification happens once, here, and returns the raw material for the
/// two sentences the UI needs — what is unavailable, and what is being used
/// instead. A screen that has a [Failure] cannot render it wrongly:
/// `InlineErrorCard` requires both halves, and there is no constructor that
/// takes only the first. The sentences themselves live in the ARB — see
/// `failureWhat` in `l10n_bridges.dart` — because classification has no
/// `BuildContext` and must not bake English into a value that outlives the
/// locale.
library;

import 'dart:async';
import 'dart:io';

/// How a failure is allowed to appear.
enum FailureTone {
  /// State Rule 1. A pill, no more. The app works offline by design, so saying
  /// so must cost the user no attention.
  quiet,

  /// State Rule 3. An inline card that names what is stale and what is being
  /// used instead. Never a dialog, never red, never blocking.
  inline,

  /// Nothing on screen at all. The user cannot act on it and nothing they can
  /// see is affected — it goes to the crash reporter and the diagnostics
  /// screen and nowhere else.
  silent,
}

/// A classified failure, ready to render.
///
/// [known] is not nullable, in this class and in `InlineErrorCard`, for the
/// same reason: a message that only says what broke is the failure mode the
/// State Rules exist to make impossible. The user does not care that the solar
/// endpoint timed out; they care that the number above it is still usable, and
/// why.
typedef Failure = ({
  FailureKind kind,
  FailureTone tone,

  /// What the user was looking at, already localised by the call site —
  /// "Solar forecast", "The map". Becomes the `{feature}` placeholder of the
  /// per-kind sentence `failureWhat` renders.
  String feature,

  /// What the app is using instead, already localised by the call site.
  /// "Using Tuesday's yield."
  String known,

  /// Whether offering the user a retry would do anything.
  bool retryable,
});

enum FailureKind {
  /// No route to the network. The normal state of a van in a field.
  offline,

  /// The server answered, badly or slowly.
  serverError,

  /// A permission the user granted was revoked while the app was running.
  permissionRevoked,

  /// The disk is full. Writes fail; reads still work.
  storageFull,

  /// The device clock moved. See [clockSkewThreshold] — this one produces
  /// *wrong numbers* rather than missing ones, which makes it the most
  /// dangerous entry in this list.
  clockSkew,

  /// The database could not be opened or read.
  databaseCorrupt,

  /// A schema migration failed part-way.
  migrationFailed,

  /// Background work the OS killed before it finished.
  backgroundKilled,

  /// Auth expired/revoked at the provider (sign-in required again).
  authExpired,

  /// Purchase/store unavailable or failed (not offline, not server).
  billingUnavailable,

  /// Anything else. Reported, never shown.
  unknown,
}

/// How far the clock has to move before the app stops trusting it.
///
/// Autonomy is elapsed-time arithmetic over the log: if the clock jumps
/// forward a day, every rate in the model doubles or halves and the app shows a
/// confident wrong number, which is worse than showing nothing. Two hours is
/// wider than any legitimate timezone or DST change (those move the *offset*,
/// not the UTC instant) and narrower than any jump that would matter.
const clockSkewThreshold = Duration(hours: 2);

/// Has the clock moved backwards under us?
///
/// [newestWrite] is the most recent `createdAt` in the database. A row written
/// in the future is only possible if the clock has since gone back — or went
/// forward, was written against, and came back — and either way every elapsed
/// time the model computes from here is wrong.
///
/// The forward-only jump is deliberately not detected. Without a monotonic
/// clock persisted across process death it is indistinguishable from the app
/// having been closed for a week, which is a completely normal thing for this
/// app to have been doing. It is also the harmless direction: `observeFrom`
/// already drops observations dated after `now`, so a forward jump loses
/// evidence rather than inventing it.
Duration? detectClockSkew({
  required DateTime now,
  required DateTime? newestWrite,
}) {
  if (newestWrite == null) return null;
  final ahead = newestWrite.difference(now);
  return ahead > clockSkewThreshold ? ahead : null;
}

/// Classify anything that was thrown, for a given feature.
///
/// [feature] is what the user was looking at — "Solar forecast", "The map" —
/// and becomes the first half of the message when `failureWhat` renders it.
/// [known] is what the caller can still show; it is required because the
/// caller is the only one who knows. Both arrive already localised; nothing
/// English is added here.
Failure classify(
  Object error, {
  required String feature,
  required String known,
}) {
  final kind = _kindOf(error);
  return (
    kind: kind,
    tone: _toneOf(kind),
    feature: feature,
    known: known,
    retryable: switch (kind) {
      FailureKind.offline || FailureKind.serverError => true,
      _ => false,
    },
  );
}

FailureKind _kindOf(Object error) {
  switch (error) {
    case SocketException():
      return FailureKind.offline;
    case TimeoutException():
      // No route or no answer in time: quiet and retryable like offline.
      return FailureKind.offline;
    case HttpException():
      return FailureKind.serverError;
    case FileSystemException(:final osError) when _isDiskFull(osError):
      return FailureKind.storageFull;
    case ClockSkew():
      return FailureKind.clockSkew;
    case PermissionRevoked():
      return FailureKind.permissionRevoked;
    case MigrationFailed():
      return FailureKind.migrationFailed;
    case DatabaseCorrupt():
      return FailureKind.databaseCorrupt;
    case AuthExpired():
      return FailureKind.authExpired;
    case BillingUnavailable():
      return FailureKind.billingUnavailable;
    default:
      // Explicit auth/billing kinds by name so store/auth SDK errors do not
      // collapse to unknown even when thrown as generic exceptions.
      final t = error.runtimeType.toString().toLowerCase();
      if (t.contains('auth') || t.contains('unauthoriz') || t.contains('401')) {
        return FailureKind.authExpired;
      }
      if (t.contains('bill') ||
          t.contains('purchase') ||
          t.contains('store') ||
          t.contains('revenuecat')) {
        return FailureKind.billingUnavailable;
      }
      return FailureKind.unknown;
  }
}

FailureTone _toneOf(FailureKind kind) => switch (kind) {
  FailureKind.offline => FailureTone.quiet,
  FailureKind.unknown || FailureKind.backgroundKilled => FailureTone.silent,
  _ => FailureTone.inline,
};

/// ENOSPC on POSIX, ERROR_DISK_FULL on Windows. Checked by number rather than
/// by message text, which is localised on both.
bool _isDiskFull(OSError? e) =>
    e != null && (e.errorCode == 28 || e.errorCode == 112);

/// The device clock moved by more than [clockSkewThreshold] between two
/// observations that should have been monotonic.
class ClockSkew implements Exception {
  const ClockSkew(this.by);

  final Duration by;

  @override
  String toString() => 'ClockSkew(by: $by)';
}

/// A permission granted at onboarding was revoked while the app was running.
class PermissionRevoked implements Exception {
  const PermissionRevoked(this.what);

  final String what;

  @override
  String toString() => 'PermissionRevoked($what)';
}

/// The database file exists but is not readable as a database.
class DatabaseCorrupt implements Exception {
  const DatabaseCorrupt(this.detail);

  final String detail;

  @override
  String toString() => 'DatabaseCorrupt($detail)';
}

/// A schema migration threw. The database is now at an unknown version.
class MigrationFailed implements Exception {
  const MigrationFailed(this.from, this.to, this.cause);

  final int from;
  final int to;
  final Object cause;

  @override
  String toString() => 'MigrationFailed($from -> $to: $cause)';
}

/// Auth expired at the provider; the user must sign in again.
class AuthExpired implements Exception {
  const AuthExpired([this.detail = '']);

  final String detail;

  @override
  String toString() => 'AuthExpired($detail)';
}

/// Purchase/store unavailable or failed (distinct from offline/server).
class BillingUnavailable implements Exception {
  const BillingUnavailable([this.detail = '']);

  final String detail;

  @override
  String toString() => 'BillingUnavailable($detail)';
}
