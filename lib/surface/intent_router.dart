/// P20 · every system surface is a URL.
///
/// Siri Shortcuts, App Actions, the quick settings tile, the Android app
/// shortcuts and a tap on the home screen widget all mean the same thing:
/// "open the app here". The app already speaks `vantera://` and already has a
/// router, so none of them get a bespoke channel — they get a link, and the
/// only thing missing was somewhere for a widget tap to land, because
/// `home_widget` delivers those on its own channel rather than as a deep link.
///
/// The one surface that never reaches this file is "what's my autonomy" —
/// answered natively out of the App Group snapshot, with the app closed and no
/// database open. See `AutonomyIntent.swift`.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import '../app/router.dart';

class IntentRouter {
  IntentRouter();

  StreamSubscription<Uri?>? _sub;
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    // A tap that launched the app cold. `initiallyLaunchedFromHomeWidget`
    // returns it once; after that the stream carries taps on a running app.
    _go(await HomeWidget.initiallyLaunchedFromHomeWidget());
    _sub = HomeWidget.widgetClicked.listen(_go);
  }

  /// `vantera:///log?action=dumpGrey` → `/log?action=dumpGrey`.
  ///
  /// The host fallback is not defensive padding. A custom-scheme URL written
  /// the obvious way — `vantera://log` — parses with `log` as the *host* and an
  /// empty path, which matches no route at all and lands the user on the cold
  /// open. Every link this app emits uses the triple slash, and this reads the
  /// other spelling correctly anyway, because the surfaces that produce these
  /// are hand-written in Swift, Kotlin and XML where nothing checks.
  ///
  /// Fragment is preserved; unknown paths flow through to `_RouteNotFound`
  /// (which logs degraded/routeNotFound and falls back via resumeTarget)
  /// rather than being coerced here. Empty defaults to cold — the safe
  /// resumeTarget/cold default when no profile is readable from this layer.
  void _go(Uri? uri) {
    if (uri == null) return;
    final path = uri.path.isNotEmpty
        ? uri.path
        : uri.host.isNotEmpty
        ? '/${uri.host}'
        : Routes.cold;
    // Unknown paths intentionally flow through: `_RouteNotFound` logs
    // degraded/routeNotFound and falls back via resumeTarget.
    appRouter?.go(
      Uri(
        path: path,
        queryParameters: uri.queryParameters.isEmpty
            ? null
            : uri.queryParameters,
        fragment: uri.fragment.isEmpty ? null : uri.fragment,
      ).toString(),
    );
  }

  void dispose() => _sub?.cancel();
}

final intentRouterProvider = Provider<IntentRouter>((ref) {
  final r = IntentRouter();
  ref.onDispose(r.dispose);
  return r;
});
