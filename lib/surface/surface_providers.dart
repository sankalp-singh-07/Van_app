/// P19/P20 · keeping the outside-the-app number in step with the model.
///
/// The chain mirrors P18's: model → snapshot → bridge → OS. The middle link is
/// a provider so a test can assert what a widget *would* render without a
/// platform channel anywhere near it.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../app/account_providers.dart';
import '../app/data_providers.dart';
import '../app/notify_providers.dart';
import '../app/providers.dart';
// Imported for `GatewayOngoing`: an extension is only in scope where its own
// library is imported, and the provider alone does not bring it.
import '../notify/gateway.dart';
import 'surface_bridge.dart';

final surfaceBridgeProvider = Provider<SurfaceBridge>((ref) => SurfaceBridge());

/// What every surface outside the app would render right now.
///
/// [SurfaceSnapshot.empty] until onboarding produces a model — the log count is
/// not the test, because a van with a rig and no logs still has a real
/// estimated number and that is the whole P4 argument. The test is whether a
/// rig has been chosen at all, which is the same thing `VanState`'s defaults
/// mean by `rigIdx == -1`: plausible numbers nobody has confirmed.
final surfaceSnapshotProvider = Provider<SurfaceSnapshot>((ref) {
  final now = DateTime.now();
  final van = ref.watch(vanStateProvider);
  if (van.rigIdx < 0 && van.manualRig == null) {
    return SurfaceSnapshot.empty(now);
  }
  return SurfaceSnapshot.of(
    ref.watch(autonomyProvider),
    formats: ref.watch(formatsProvider),
    locked: ref.watch(lockedProvider),
    now: now,
  );
});

/// Whether the Android ongoing notification is switched on. Off until the
/// bridge says otherwise, which is also the answer in every widget test.
final ongoingNotificationProvider =
    AsyncNotifierProvider<OngoingNotificationNotifier, bool>(
      OngoingNotificationNotifier.new,
    );

class OngoingNotificationNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.watch(maybeAppDbProvider) == null
      ? Future.value(false)
      : ref.read(surfaceBridgeProvider).ongoingEnabled();

  Future<void> set(bool on) async {
    state = AsyncData(on);
    await ref.read(surfaceBridgeProvider).setOngoingEnabled(on);
    // Applied in the same call rather than on the next model change: a switch
    // whose effect waits for the tanks to move is a switch that looks broken.
    // Forced, because the number has not changed — only what is allowed to
    // display it has.
    await ref.read(surfaceSyncProvider).pushNow(force: true);
  }
}

/// Pushes the snapshot whenever the model changes it.
///
/// Started once from `HomeShell`, alongside the notification scheduler and for
/// the same reason — this is the first moment the app is past onboarding and
/// genuinely in use.
class SurfaceSync {
  SurfaceSync(this._ref);

  final Ref _ref;

  ProviderSubscription<SurfaceSnapshot>? _sub;
  bool _started = false;

  /// The last thing actually handed to the OS. A log write rebuilds the level
  /// table, the estimator and the plan within a frame or two of each other and
  /// most of those rebuilds land on the same rendered number; pushing each one
  /// would spend the widget refresh budget on redrawing an identical face.
  SurfaceSnapshot? _pushed;

  /// Same window as the notification scheduler's, so one log entry produces one
  /// push. Well inside P19's 60-second acceptance criterion.
  Timer? _debounce;
  static const _settle = Duration(seconds: 2);

  Future<void> start() async {
    if (_started || _ref.read(maybeAppDbProvider) == null) return;
    _started = true;

    _sub = _ref.listen<SurfaceSnapshot>(
      surfaceSnapshotProvider,
      (_, _) => _schedule(),
    );
    // The first push is immediate rather than debounced. The debounce exists to
    // coalesce the burst of rebuilds one log write causes; there is no burst on
    // startup, and making a widget that is showing yesterday's number wait two
    // more seconds for today's is the wrong trade.
    await pushNow();
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(_settle, () => unawaited(pushNow()));
  }

  /// Push, unless the surfaces already show this.
  ///
  /// The same no-database guard as [start], and not only so widget tests stay
  /// off the plugin: with no database there is no van, no preferences and no
  /// number, so there is nothing a home screen could usefully be handed.
  Future<void> pushNow({bool force = false}) async {
    if (_ref.read(maybeAppDbProvider) == null) return;
    final next = _ref.read(surfaceSnapshotProvider);
    final ongoing =
        _ref.read(ongoingNotificationProvider).asData?.value ?? false;

    // Staleness is a reason to push even when nothing else changed: the number
    // has not moved but the age under it has crossed the threshold at which a
    // surface is required to show it.
    final unchanged =
        _pushed != null &&
        next.rendersSameAs(_pushed!) &&
        _pushed!.isStale(DateTime.now()) == next.isStale(DateTime.now());
    if (unchanged && !force) return;

    await _ref.read(surfaceBridgeProvider).push(next);
    _pushed = next;

    final gateway = _ref.read(notificationGatewayProvider);
    if (ongoing && next.state != SurfaceState.empty) {
      await gateway.showOngoing(next);
    } else {
      await gateway.hideOngoing();
    }
  }

  void dispose() {
    _debounce?.cancel();
    _sub?.close();
  }
}

final surfaceSyncProvider = Provider<SurfaceSync>((ref) {
  // Keep alive for the app lifetime: HomeShell starts this once and the
  // snapshot listener must survive tab switches. Without keepAlive the
  // provider was disposed when no widget watched it and the listener died.
  ref.keepAlive();
  final s = SurfaceSync(ref);
  ref.onDispose(s.dispose);
  return s;
});
