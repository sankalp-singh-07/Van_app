import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/features/log/presentation/log_actions.dart';
import 'package:vantera/surface/surface_bridge.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P19/P20 · the strings that hold three languages together.
///
/// The widget's `kind`, the receiver's class name and the shared-store key are
/// all matched *by string* across Dart, Swift and Kotlin, by an OS that reports
/// a mismatch as "the widget never refreshes" — no exception, no log line, no
/// failing build. Nothing else in this repo can catch that, and neither the
/// Swift nor the Kotlin can be compiled on a machine without Xcode and an
/// Android SDK, so the contract is asserted against the source text.
///
/// This is deliberately not a substitute for rendering the native widgets. It
/// is the part that can be checked everywhere, on every push, in 40 ms. The
/// rendered state × size matrix is `docs/qa/surface-matrix.md`, run on a device.
void main() {
  String read(String path) {
    final file = File(path);
    expect(file.existsSync(), isTrue, reason: '$path is missing');
    return file.readAsStringSync();
  }

  group('the widget names', () {
    test('the iOS kind matches the string the app reloads', () {
      expect(
        read('ios/VanteraWidget/VanteraWidget.swift'),
        contains('let kind = "${SurfaceBridge.kIosWidgetKind}"'),
      );
    });

    test('the Android receiver matches the class the app reloads', () {
      // `com.vantera.app.VanteraWidgetReceiver` — package plus class.
      final parts = SurfaceBridge.kAndroidReceiver.split('.');
      final className = parts.last;
      final package = parts.sublist(0, parts.length - 1).join('.');

      final kotlin = read(
        'android/app/src/main/kotlin/com/vantera/app/VanteraWidget.kt',
      );
      expect(kotlin, contains('package $package'));
      expect(kotlin, contains('class $className : GlanceAppWidgetReceiver()'));

      // And the manifest has to declare it, or the launcher never binds it.
      expect(
        read('android/app/src/main/AndroidManifest.xml'),
        contains('android:name=".$className"'),
      );
    });
  });

  group('the shared store', () {
    test('both native sides read the key the app writes', () {
      expect(
        read('ios/VanteraShared/VanteraSnapshot.swift'),
        contains('"${SurfaceBridge.kSnapshotKey}"'),
      );
      expect(
        read('android/app/src/main/kotlin/com/vantera/app/VanteraWidget.kt'),
        contains('"${SurfaceBridge.kSnapshotKey}"'),
      );
    });

    test('the method channel name matches on both sides', () {
      expect(
        read('ios/Runner/SurfaceChannel.swift'),
        contains('"${SurfaceBridge.kSurfaceChannel}"'),
      );
    });

    test('the App Group is build-setting driven, never hardcoded', () {
      // A literal group id in the entitlements would mean the dev build reading
      // prod's container — a test van's number on a real home screen.
      for (final path in [
        'ios/Runner/Runner.entitlements',
        'ios/VanteraWidget/VanteraWidget.entitlements',
        'ios/VanteraWatch/VanteraWatch.entitlements',
      ]) {
        final text = read(path);
        expect(text, contains(r'$(APP_GROUP_ID)'));
        expect(text, isNot(contains('group.com.vantera')));
      }
    });
  });

  group('deep links', () {
    /// `vantera://log` parses with `log` as the *host* and an empty path, which
    /// matches no route and lands the user on the cold open. Every link emitted
    /// by a native surface has to use the triple slash.
    final doubleSlash = RegExp(r'vantera[a-z]*://(?!/)');

    /// Comments are where the hazard is *described*, so they are dropped
    /// before matching — otherwise documenting the trap trips the test that
    /// exists to catch it.
    String code(String source) => source
        .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '')
        .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
        .split('\n')
        .where((l) {
          final t = l.trimLeft();
          return !t.startsWith('//') &&
              !t.startsWith('*') &&
              !t.startsWith('<!--');
        })
        .join('\n');

    test('no native surface emits the two-slash spelling', () {
      for (final path in [
        'ios/VanteraWidget/VanteraWidget.swift',
        'ios/VanteraWidget/VanteraLiveActivity.swift',
        'ios/Runner/VanteraIntents.swift',
        'android/app/src/main/res/xml/shortcuts.xml',
      ]) {
        expect(
          doubleSlash.hasMatch(code(read(path))),
          isFalse,
          reason: '$path emits vantera://x, which routes nowhere',
        );
      }
    });

    test('the Kotlin surfaces build the scheme per flavor', () {
      // Hardcoding `vantera` there opens the prod app from a dev widget.
      for (final path in [
        'android/app/src/main/kotlin/com/vantera/app/VanteraWidget.kt',
        'android/app/src/main/kotlin/com/vantera/app/QuickLogTileService.kt',
      ]) {
        expect(read(path), contains('BuildConfig.DEEP_LINK_SCHEME'));
      }
    });

    test('the Swift surfaces build the scheme per flavor', () {
      // Hardcoding `vantera` here opens the prod app from a dev widget — the
      // same trap the Kotlin test above closes with BuildConfig.
      for (final path in [
        'ios/Runner/VanteraIntents.swift',
        'ios/VanteraWidget/VanteraWidget.swift',
        'ios/VanteraWidget/VanteraLiveActivity.swift',
      ]) {
        final source = code(read(path));
        expect(source, contains('Deeplink.url'));
        expect(
          source,
          isNot(contains('vantera://')),
          reason: '$path hardcodes the prod scheme',
        );
      }
      // The helper reads DeeplinkScheme, which both targets' Info.plists must
      // carry — the app and the widget extension resolve it separately.
      for (final path in [
        'ios/Runner/Info.plist',
        'ios/VanteraWidget/Info.plist',
      ]) {
        expect(read(path), contains(r'$(DEEPLINK_SCHEME)'));
      }
    });

    test('every `?action=` a surface names is one the app can honour', () {
      final surfaces = [
        read('android/app/src/main/res/xml/shortcuts.xml'),
        read('ios/Runner/VanteraIntents.swift'),
      ].join('\n');

      for (final match in RegExp('action=([A-Za-z]+)').allMatches(surfaces)) {
        final name = match.group(1)!;
        if (name == r'\(action') continue;
        expect(
          logActionFor(name),
          isNotNull,
          reason: 'a surface offers "$name", which the log sheet cannot open',
        );
      }
    });
  });

  group('the spoken answer', () {
    test('Siri says what the widget shows', () {
      // `AutonomyIntent` rebuilds the sentence in Swift because a spoken answer
      // is not a rendered one. The two must still agree on what they say.
      final swift = read('ios/Runner/VanteraIntents.swift');
      final empty = SurfaceSnapshot.empty(DateTime(2026, 8, 9));

      expect(swift, contains(empty.sentence));

      // The locked wording, which ADR 0024 changed on both sides at once: it
      // used to interpolate the live hero, so a lapsed install still read the
      // number out on request. Asserted as two halves rather than as the whole
      // string because Swift writes the apostrophe in "I'm" as a straight
      // quote and Dart does not.
      expect(swift, contains('Your subscription has ended'));
      expect(swift, contains('still on your phone'));

      // The half that matters: no spoken sentence may contain the number, and
      // the placeholder must not be read aloud either.
      expect(swift, isNot(contains(r'stopped updating at \(s.hero)')));
    });
  });
}
