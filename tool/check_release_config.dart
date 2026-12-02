/// Fails the build when a release would ship configured to do nothing.
///
/// Every check here is for a value that is *silently* absent. A missing
/// `String.fromEnvironment` is the empty string, a missing manifest permission
/// is simply not requested, and a missing store key falls back to a fake — none
/// of them break the build, and all of them produce an app that installs,
/// launches, renders correctly and then does not work.
///
/// That combination is why these are worth a gate rather than a checklist:
/// they are invisible in development. `INTERNET` is inherited from the debug
/// manifest, the tile URL is supplied by whoever last ran the app by hand, and
/// the fake store returns success. The first build where any of it matters is
/// the one uploaded to a store.
///
/// Run with no arguments. Exits non-zero with the list of what is missing.
library;

import 'dart:io';

void main(List<String> args) {
  final problems = <String>[
    ..._androidManifest(),
    ..._iosPlist(),
    ..._appId(),
    ..._releaseSigning(),
    ..._buildDefines(),
    ..._l10n(),
  ];

  if (problems.isEmpty) {
    stdout.writeln('release configuration: ok');
    return;
  }

  stderr.writeln('Release configuration is incomplete:\n');
  for (final p in problems) {
    stderr.writeln('  · $p');
  }
  stderr.writeln(
    '\nEach of these produces a build that runs and does not work.\n'
    'See docs/qa/release-checklist.md.',
  );
  exit(1);
}

/// The permission that only matters in release.
///
/// Flutter's template puts `INTERNET` in `src/debug` and `src/profile` only, on
/// the assumption that the app declares it itself. An app that does not has a
/// working network in every build a developer runs and no network at all in the
/// one users install.
List<String> _androidManifest() {
  final f = File('android/app/src/main/AndroidManifest.xml');
  if (!f.existsSync()) return ['android manifest is missing'];
  final xml = f.readAsStringSync();

  return [
    if (!xml.contains('android.permission.INTERNET'))
      'AndroidManifest.xml does not declare INTERNET — every network call '
          'fails in release and only in release',
    if (!xml.contains('android.media.action.IMAGE_CAPTURE'))
      'AndroidManifest.xml has no IMAGE_CAPTURE <queries> entry — the camera '
          'intent resolves to nothing on Android 11+',
  ];
}

/// The keys whose absence is a process kill rather than a failure.
List<String> _iosPlist() {
  final f = File('ios/Runner/Info.plist');
  if (!f.existsSync()) return ['Info.plist is missing'];
  final plist = f.readAsStringSync();

  return [
    for (final key in const [
      'NSCameraUsageDescription',
      'NSPhotoLibraryUsageDescription',
      'NSLocationWhenInUseUsageDescription',
    ])
      if (!plist.contains(key))
        'Info.plist is missing $key — iOS terminates the process the moment '
            'the matching picker is presented, and review rejects the binary',
  ];
}

/// The one value that cannot be changed after the first upload.
List<String> _appId() {
  final f = File('android/app/build.gradle.kts');
  if (!f.existsSync()) return ['build.gradle.kts is missing'];
  // Comments are stripped first: this file *documents* the old value and why
  // it was wrong, and a check that matched the explanation of a bug would fire
  // forever on a file that no longer has it.
  final gradle = f
      .readAsLinesSync()
      .where((l) => !l.trimLeft().startsWith('//'))
      .join('\n');

  return [
    if (gradle.contains('com.example'))
      'the application id still contains com.example placeholder — publish '
          'would be rejected and can never be changed once published',
  ];
}

/// Release signing must fail loudly, never fall back silently.
///
/// A prod release signed with the debug key installs and runs but can never
/// update real installs — and nothing else in the build breaks, so without a
/// guard the first signal is a store rejection (or worse). build.gradle.kts
/// must therefore refuse a prodRelease without `android/key.properties`
/// instead of assigning it the debug key.
List<String> _releaseSigning() {
  final f = File('android/app/build.gradle.kts');
  if (!f.existsSync()) return ['build.gradle.kts is missing'];
  final gradle = f.readAsStringSync();

  return [
    if (!gradle.contains('key.properties'))
      'build.gradle.kts no longer reads android/key.properties — prod release '
          'signing is unwired and every release ships debug-signed',
    if (!gradle.contains('GradleException'))
      'build.gradle.kts has no fail-loud guard — a prod release without a '
          'keystore falls back to the debug key instead of failing the build',
    if (gradle.contains('getByName("debug")') && !gradle.contains('Prod'))
      'build.gradle.kts falls back to debug signing with no prod guard — a '
          'prod release without a keystore ships debug-signed',
    if (!gradle.contains('debug.keystore'))
      'build.gradle.kts has no debug-keystore rejection — a prod release '
          'pointed at the well-known debug key ships debug-signed',
  ];
}

/// Every locale the app claims to ship must actually be present in all four
/// places that decide whether a device sees it: the ARB catalogue, the Dart
/// it generates, the iOS bundle metadata and the Xcode project. A mismatch
/// in any one of them is English on TestFlight while every check stays green.
List<String> _l10n() {
  final problems = <String>[];

  // Canonical set — bump here when a new ARB is added, or CI will fail the
  // same way TestFlight would: English on a device that asked for the new
  // language, with no other signal.
  const expected = {
    'de',
    'en',
    'es',
    'fr',
    'it',
    'ja',
    'ko',
    'pt',
    'pt_BR',
    'zh',
  };

  // The source of truth — what the ARB catalogue actually contains.
  final arbLocales = Directory('lib/l10n')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.arb'))
      .map((f) => File(f.path).readAsStringSync())
      .map((c) => RegExp(r'"@@locale"\s*:\s*"([^"]+)"').firstMatch(c)?.group(1))
      .whereType<String>()
      .toSet();

  if (arbLocales.isEmpty) {
    return ['lib/l10n contains no ARB files — the catalogue is missing'];
  }

  for (final locale in expected) {
    if (!arbLocales.contains(locale)) {
      problems.add(
        'Missing ARB for expected locale $locale — expected lib/l10n/app_${locale.split('_').first}${locale.contains('_') ? '_${locale.split('_').last}' : ''}.arb to exist and declare @@locale "$locale"',
      );
    }
    final arbPath = locale == 'pt_BR'
        ? 'lib/l10n/app_pt_BR.arb'
        : 'lib/l10n/app_${locale.split('_').first}.arb';
    // pt uses app_pt.arb, pt_BR uses app_pt_BR.arb — both must exist
    if (locale == 'pt' && !File('lib/l10n/app_pt.arb').existsSync()) {
      problems.add('Missing file lib/l10n/app_pt.arb for locale pt');
    }
    if (locale == 'pt_BR' && !File('lib/l10n/app_pt_BR.arb').existsSync()) {
      problems.add('Missing file lib/l10n/app_pt_BR.arb for locale pt_BR');
    }
    if (locale != 'pt' && locale != 'pt_BR' && !File(arbPath).existsSync()) {
      problems.add('Missing file $arbPath for expected locale $locale');
    }
  }
  for (final locale in arbLocales) {
    if (!expected.contains(locale)) {
      problems.add(
        'Unexpected ARB locale $locale — add it to expected in tool/check_release_config.dart or remove the stray app_*.arb',
      );
    }
  }

  // Dart: supportedLocales and the imported per-locale files.
  final dart = File('lib/l10n/app_localizations.dart');
  if (!dart.existsSync()) {
    problems.add(
      'lib/l10n/app_localizations.dart is missing — generate it with flutter gen-l10n',
    );
  } else {
    final content = dart.readAsStringSync();
    for (final locale in arbLocales) {
      final dartLocale = locale.replaceAll('-', '_');
      // ARB uses pt_BR, Dart uses pt (file) and pt_BR (class) handled in lookup
      final fileNeedle = locale == 'pt_BR'
          ? 'app_localizations_pt.dart'
          : 'app_localizations_${dartLocale.split('_').first}.dart';
      if (!content.contains(fileNeedle)) {
        problems.add(
          'app_localizations.dart does not import $fileNeedle for ARB locale $locale',
        );
      }
    }
    final supported = RegExp(
      r"Locale\('([^']+)'",
    ).allMatches(content).map((m) => m.group(1)!).toSet();
    for (final locale in arbLocales) {
      final lang = locale.split('_').first.split('-').first;
      if (!supported.contains(lang) && !supported.contains(locale)) {
        problems.add(
          'supportedLocales in app_localizations.dart does not list $locale (or its language $lang)',
        );
      }
    }
    for (final file in Directory('lib/l10n').listSync().whereType<File>().where(
      (f) => f.path.contains('app_localizations_') && f.path.endsWith('.dart'),
    )) {
      if (!content.contains(file.uri.pathSegments.last)) {
        problems.add(
          'Generated file ${file.uri.pathSegments.last} is not imported by app_localizations.dart — it will be tree-shaken from the release',
        );
      }
    }
  }

  // iOS bundle: CFBundleLocalizations must list every locale, or the App Store
  // filters the app to English regardless of what Dart ships.
  final plist = File('ios/Runner/Info.plist');
  if (plist.existsSync()) {
    final xml = plist.readAsStringSync();
    for (final locale in arbLocales) {
      final plistForm = locale.replaceAll('_', '-');
      if (!xml.contains('<string>$plistForm</string>')) {
        problems.add(
          'ios/Runner/Info.plist CFBundleLocalizations does not list $plistForm for ARB locale $locale — TestFlight will show English for that device language',
        );
      }
    }
  }

  // Xcode project: knownRegions must agree with the plist, or Xcode strips
  // the localisation at archive time.
  final pbx = File('ios/Runner.xcodeproj/project.pbxproj');
  if (pbx.existsSync()) {
    final proj = pbx.readAsStringSync();
    for (final locale in arbLocales) {
      final pbxForm = locale.contains('_')
          ? '"${locale.replaceAll('_', '-')}"'
          : locale;
      final plain = locale.split('_').first;
      if (!proj.contains(pbxForm) && !proj.contains(plain)) {
        problems.add(
          'ios/Runner.xcodeproj/project.pbxproj knownRegions does not contain $pbxForm / $plain for ARB locale $locale — Xcode will strip it from the archive',
        );
      }
    }
  }

  // The Dart files themselves must exist — generate: true in pubspec only runs
  // on flutter build, but CI's git diff check needs them committed.
  for (final locale in arbLocales) {
    final lang = locale.split('_').first;
    final dartFile = locale == 'pt_BR'
        ? File('lib/l10n/app_localizations_pt.dart')
        : File('lib/l10n/app_localizations_$lang.dart');
    if (!dartFile.existsSync()) {
      problems.add(
        'Missing generated file ${dartFile.path} for ARB locale $locale — run flutter gen-l10n and commit the output',
      );
    }
  }

  // Android: resConfigs must not filter languages, or the AAB ships English-only.
  final gradle = File('android/app/build.gradle.kts');
  if (gradle.existsSync()) {
    final content = gradle.readAsStringSync();
    if (RegExp(r'resConfigs.*"(en|de|fr|ja)"').hasMatch(content)) {
      problems.add(
        'android/app/build.gradle.kts contains resConfigs that filters languages — remove it or the release AAB will strip localisations',
      );
    }
  }

  return problems;
}

/// Configuration that arrives by `--dart-define`, checked against what the
/// release job is expected to pass.
///
/// This runs without the defines, so it cannot read their values. What it can
/// check is that every one of them is still *wired* — that nothing has quietly
/// stopped reading the environment variable the release job supplies.
List<String> _buildDefines() {
  final wired = <String, String>{
    'VANTERA_TILE_URL': 'lib/features/map/map_style.dart',
    'VANTERA_BUNDLE_URL': 'lib/features/map/bundle_source.dart',
    'VANTERA_STYLE_URL': 'lib/features/map/region_download.dart',
    'VANTERA_API_URL': 'lib/sync/api_client.dart',
    'VANTERA_SENTRY_DSN': 'lib/diagnostics/sentry_sink.dart',
    'REVENUECAT_IOS_KEY': 'lib/app/account_providers.dart',
    'REVENUECAT_ANDROID_KEY': 'lib/app/account_providers.dart',
  };

  return [
    for (final entry in wired.entries)
      if (!File(entry.value).existsSync() ||
          !File(entry.value).readAsStringSync().contains(entry.key))
        '${entry.key} is no longer read by ${entry.value} — the release job '
            'passes it and nothing consumes it',
  ];
}
