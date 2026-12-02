/// Where the phone becomes the sensor.
///
/// One position fix when the app comes to the foreground. That is the whole
/// mechanism, and the smallness is the point:
///
///  * It is the same `silentPosition` call the quick-log sheet already makes,
///    so it adds no permission, no plugin, and no prompt.
///  * It runs only while the app is in the foreground, which is what
///    `whenInUse` means. There is no background location here — see the
///    non-goals in P12 and `docs/adr/0010-passive-observation.md`.
///  * Its battery cost is one low-accuracy fix per app open, which is a fix the
///    OS has usually already cached. Nothing polls, nothing streams, nothing
///    wakes the device.
///
/// A user who opens the app in the morning at one end of a drive and in the
/// evening at the other gets a correctly-classified travel day out of two
/// fixes. A user who does not open it at all gets a missing day, which the
/// estimator reads as "no context" and prices at the flat prior.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../onboarding/location.dart';

class MotionSampler {
  MotionSampler(this._ref);

  final Ref _ref;
  AppLifecycleListener? _lifecycle;

  /// Last folded fix. Bounds resume-spam: every foreground event used to
  /// write a row, so rapid app-switching filled the table with duplicates.
  DateTime? _lastAt;
  double? _lastLat;
  double? _lastLon;

  /// Minimum age of [_lastAt] that still skips a nearby fix.
  static const minInterval = Duration(minutes: 5);

  /// Minimum move that counts as a new observation inside [minInterval].
  static const minDisplacementKm = 0.2;

  /// Start sampling. Idempotent, and a no-op when there is no database.
  void start() {
    _lifecycle ??= AppLifecycleListener(onResume: () => unawaited(sample()));
    unawaited(sample());
  }

  void dispose() {
    _lifecycle?.dispose();
    _lifecycle = null;
  }

  /// Take one fix and fold it into today.
  ///
  /// Every failure is silence. Location denied, services off, no fix, switch
  /// turned off — all of them mean no observation, which is a fully supported
  /// state that the whole model already degrades to. Nothing here ever tells
  /// the user anything, and nothing here ever throws.
  Future<void> sample() async {
    if (!_ref.read(vanStateProvider).passiveObservation) return;
    if (_ref.read(maybeAppDbProvider) == null) return;

    final at = await silentPosition(_ref.read(geolocatorProvider));
    if (at.latitude == null || at.longitude == null) return;

    // Skip a fix that teaches nothing: recent AND unmoved. Either a stale
    // sample or a real move still observes — a parked van opening the app
    // tomorrow must still anchor the day.
    final now = DateTime.now().toUtc();
    final lastAt = _lastAt;
    if (lastAt != null &&
        now.difference(lastAt) < minInterval &&
        haversineKm(
              _lastLat!,
              _lastLon!,
              at.latitude!,
              at.longitude!,
            ) <
            minDisplacementKm) {
      return;
    }

    await _ref
        .read(motionRepoProvider)
        .observe(
          PositionSample(
            at: now,
            latitude: at.latitude!,
            longitude: at.longitude!,
          ),
        );
    _lastAt = now;
    _lastLat = at.latitude;
    _lastLon = at.longitude;
  }
}

final motionSamplerProvider = Provider<MotionSampler>((ref) {
  final sampler = MotionSampler(ref);
  ref.onDispose(sampler.dispose);
  return sampler;
});
