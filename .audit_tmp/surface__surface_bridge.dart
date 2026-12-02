import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../flavor.dart' as app;

/// P19 · the only file in the app that talks to a surface outside it.
///
/// The same seam as `NotificationGateway`, for the same reason: everything
/// above deals in [SurfaceSnapshot], which is pure Dart and testable, and
/// everything below is a plugin or a platform channel that cannot run in a
/// widget test.
///
/// One payload, four readers. The WidgetKit extension, the Glance widget, the
/// Live Activity and the App Intents all decode the same JSON out of the same
/// shared store, so there is exactly one definition of what the number is and
/// no path by which the Lock Screen and the home screen can disagree.
class SurfaceBridge {
  SurfaceBridge({
    app.Flavor? flavor,
    @visibleForTesting MethodChannel? liveActivity,
    @visibleForTesting TargetPlatform? platform,
  }) : _flavor = flavor ?? app.appFlavor,
       _liveActivity = liveActivity ?? const MethodChannel(kSurfaceChannel),
       _platform = platform ?? defaultTargetPlatform;

  final app.Flavor _flavor;
  final MethodChannel _liveActivity;
  final TargetPlatform _platform;

  /// The key both native sides read. One key holding one JSON document rather
  /// than a field per value: a widget that reads six keys can read four of them
  /// from one push and two from the next, and render a number with somebody
  /// else's timestamp under it.
  static const kSnapshotKey = 'vantera.snapshot';

  /// Whether the user wants the Android ongoing notification. Stored here
  /// rather than on the profile row because it is a preference about a surface
  /// outside the app, it is per-device, and it is read by the same store the
  /// surfaces already read.
  static const kOngoingKey = 'vantera.ongoing';

  /// One channel for every native surface the app has to reach directly.
  /// Today: the Live Activity, and the Watch, which gets the same payload on
  /// the same call because it is the same fact.
  static const kSurfaceChannel = 'vantera/surface';

  /// Matches the widget's `kind` in `VanteraWidget.swift` and the Glance
  /// receiver's class name. A typo here is a widget that silently never
  /// refreshes, so both names are asserted against the native sources by
  /// `test/surface_contract_test.dart`.
  static const kIosWidgetKind = 'VanteraAutonomyWidget';
  static const kAndroidReceiver = 'com.vantera.app.VanteraWidgetReceiver';

  /// `group.com.vantera.app`, per flavor.
  ///
  /// Per flavor because the suffixed bundle ids are separate apps as far as iOS
  /// is concerned: a dev build writing into prod's container would put a test
  /// van's number on the home screen of the real one.
  String get appGroupId => switch (_flavor) {
    app.Flavor.dev => 'group.com.vantera.app.dev',
    app.Flavor.staging => 'group.com.vantera.app.staging',
    app.Flavor.prod => 'group.com.vantera.app',
  };

  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    await HomeWidget.setAppGroupId(appGroupId);
    _ready = true;
  }

  /// Hand [snapshot] to every surface.
  ///
  /// Write first, then ask for the redraw — a reload that races ahead of the
  /// write renders the previous number and then sits on it until the OS grants
  /// the next refresh, which can be an hour.
  Future<void> push(SurfaceSnapshot snapshot) async {
    await init();
    await HomeWidget.saveWidgetData<String>(
      kSnapshotKey,
      jsonEncode(snapshot.toJson()),
    );
    await HomeWidget.updateWidget(
      iOSName: kIosWidgetKind,
      qualifiedAndroidName: kAndroidReceiver,
    );
    await _syncLiveActivity(snapshot);
  }

  /// Read whatever a surface would currently render. The App Intents path
  /// answers "what's my autonomy" from this, so Siri can answer with the app
  /// closed and no database open.
  Future<SurfaceSnapshot?> read() async {
    await init();
    final raw = await HomeWidget.getWidgetData<String>(kSnapshotKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return SurfaceSnapshot.fromJson(
        (jsonDecode(raw) as Map).cast<String, Object?>(),
      );
    } on FormatException {
      // A payload written by an older build whose shape has since changed. The
      // next push overwrites it; rendering the empty state in the meantime is
      // better than a widget that crashes its host process.
      return null;
    }
  }

  Future<bool> ongoingEnabled() async {
    await init();
    return await HomeWidget.getWidgetData<bool>(
          kOngoingKey,
          defaultValue: false,
        ) ??
        false;
  }

  Future<void> setOngoingEnabled(bool on) async {
    await init();
    await HomeWidget.saveWidgetData<bool>(kOngoingKey, on);
  }

  /// Start, update or end the Live Activity to match [snapshot].
  ///
  /// iOS only, and silent on every failure: ActivityKit refuses for reasons
  /// that are none of the app's business — the user disabled Live Activities,
  /// the system is out of slots, the app is in the background without a push
  /// token. None of those are worth an error path, and none may take the app
  /// with them.
  Future<void> _syncLiveActivity(SurfaceSnapshot snapshot) async {
    if (_platform != TargetPlatform.iOS) return;
    try {
      await _liveActivity.invokeMethod<void>(
        shouldRunLiveActivity(snapshot) ? 'sync' : 'end',
        jsonEncode(snapshot.toJson()),
      );
    } on PlatformException {
      return;
    } on MissingPluginException {
      // The extension is not in this build. Expected on every Android device
      // and on an iOS build made before the widget target was added.
      return;
    }
  }
}
// x
