import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:intl/intl_standalone.dart'
    if (dart.library.js_interop) 'package:intl/intl_browser.dart';
import 'package:vantera_ui/vantera_ui.dart';

import 'analytics/analytics.dart';
import 'analytics/events.dart';
import 'app/account_providers.dart';
import 'app/clock.dart';
import 'app/data_providers.dart';
import 'app/flags.dart';
import 'app/providers.dart';
import 'app/recovery.dart';
import 'app/router.dart';
import 'data/app_db.dart';
import 'diagnostics/reporter.dart';
import 'features/service/photo.dart';
import 'flavor.dart';
import 'l10n/app_localizations.dart';
import 'repo/forecast_repo.dart';
import 'repo/identity_repo.dart';
import 'repo/profile_repo.dart';

void main() => bootstrap(Flavor.prod);

/// Shared entry point for every flavor. `main_dev.dart`, `main_staging.dart`
/// and `main_prod.dart` differ only in the [Flavor] they pass.
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  appFlavor = flavor;

  // P27 · first, before anything else can throw. An in-memory sink so the
  // diagnostics screen and the support bundle have something to show; nothing
  // leaves the device until a backend is configured (ADR 0021), and every
  // report is scrubbed on the way in either way.
  Reporter.instance = Reporter(sink: crashSinkFor(flavor));
  Reporter.instance.install();
  Reporter.instance.leaveBreadcrumb('bootstrap ${flavor.name}');

  // The brand is settled (VANTERA — see brand.dart), so the old name gate is
  // gone. The store keys still have to be real: a prod build wired to
  // FakeBilling grants subscriptions for free.
  assertStoreConfigured();

  // The app's background clock starts here rather than starting itself, so a
  // widget test gets a deterministic frozen one. See `clock.dart`.
  kClockTicks = true;

  // Month names, weekday names and number grouping all come from intl, which
  // ships only `en` symbols until this runs.
  Intl.systemLocale = await findSystemLocale();
  await initializeDateFormatting();

  // Opening the database is the one thing that must happen before the first
  // frame — everything downstream reads from it, never from the network.
  //
  // **Guarded, because a throw here is a white screen on every launch,
  // forever.** `openAppDb` recovers from a key the keystore no longer has, but
  // everything else — a migration that failed part-way, a corrupt page, a full
  // disk during `createAll` — used to propagate into a `bootstrap` with no
  // `try` anywhere, before `runApp`. There is no crash report for that either,
  // because the reporter's sink has nowhere to send from a process that never
  // starts.
  final AppDb db;
  try {
    db = await openAppDb();
  } on Object catch (error, stack) {
    Reporter.instance.report(error, stack: stack, fatal: true);
    runApp(RecoveryApp(error: error));
    return;
  }
  Reporter.instance.leaveBreadcrumb('database open');

  // One row, read before the first frame, so a user who was killed at step 3
  // relaunches *onto* step 3 rather than seeing the cold open and then being
  // yanked forward. Doing this asynchronously after `runApp` would trade a
  // 1 ms read for a visible flash.
  final resumed = await ProfileRepo(db).readDraft();

  // Who this install is. Before the first frame and before anything can write
  // a row, because every row is owned by this identity — and it is created
  // offline, with no account and no network, which is the promise the cold
  // open makes.
  final identity = await IdentityRepo(db).ensure();

  // P29 · the experiment assignment is derived from the install id, so it is
  // decided here, offline, before any screen asks — and is the same answer on
  // every screen that does.
  Flags.instance.installId = identity.anonymousId;
  Analytics.instance.track(Event.coldOpen);

  // Housekeeping, not correctness: the forecast read path already filters
  // past days and rows too stale to use, so this only reclaims the disk they
  // were sitting on. Unawaited because nothing on the first frame depends on
  // it, and a delete taking 3 ms is not worth a frame.
  unawaited(ForecastRepo(db).sweep());
  // Photos are files, not rows, so nothing else reclaims them.
  unawaited(sweepOrphanedPhotos(db));

  runApp(VanteraApp(db: db, resumed: resumed, identity: identity));
}

class VanteraApp extends StatefulWidget {
  const VanteraApp({
    this.trialEligible,
    this.db,
    this.resumed,
    this.identity,
    super.key,
  });

  /// Who this install is, read before the first frame. Null in widget tests,
  /// which run anonymously with no database — the same state a first launch is
  /// in for its first few milliseconds, and a fully supported one.
  final IdentityRow? identity;

  /// Forces the trial-ineligible (`D4`) paywall. Null — the normal case —
  /// means the store decides, which is the only party that knows.
  final bool? trialEligible;

  /// The profile as it was on disk, with the onboarding step it was abandoned
  /// on. Null on a first run — and in widget tests, which start clean.
  final ProfileDraft? resumed;

  /// The opened database, supplied by [bootstrap].
  ///
  /// Null in widget tests, which drive the UI and never touch the data layer;
  /// reading [appDbProvider] without it throws rather than silently opening a
  /// real file.
  final AppDb? db;

  @override
  State<VanteraApp> createState() => _VanteraAppState();
}

class _VanteraAppState extends State<VanteraApp> {
  /// Built once — a GoRouter rebuilt on every frame loses its history.
  late final _router = createRouter(
    trialEligible: widget.trialEligible,
    initialLocation: Routes.resumeTarget(
      widget.resumed?.step,
      hasProfile: widget.resumed != null,
    ),
  );

  /// The ProviderScope lives here rather than around `runApp` so that pumping
  /// `VanteraApp` on its own — which is exactly what the widget tests do —
  /// gives a fully working app.
  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [
      maybeAppDbProvider.overrideWithValue(widget.db),
      resumedProfileProvider.overrideWithValue(widget.resumed),
      startupIdentityProvider.overrideWithValue(widget.identity),
    ],
    child: MaterialApp.router(
      onGenerateTitle: (context) => L.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      restorationScopeId: 'vantera',
      routerConfig: _router,
      // **This is what makes right-to-left work at all.**
      //
      // Without `GlobalWidgetsLocalizations` — which arrives with
      // `flutter_localizations`, and only with it — `Directionality` resolves
      // left-to-right for every locale, so an Arabic or Hebrew device rendered
      // the entire app mirrored the wrong way regardless of its settings. The
      // RTL test in the suite passed only because it supplied the direction
      // itself. Material's own strings (dialog buttons, the date picker,
      // scrollbar semantics) were English for the same reason.
      localizationsDelegates: L.localizationsDelegates,
      supportedLocales: L.supportedLocales,
      // Everything below the router formats dates and numbers against the
      // locale the app actually resolved to, not the one the device is set to.
      // See `localeProvider` — the two disagree on any device whose language
      // this build does not yet ship.
      builder: (context, child) =>
          LocaleSync(child: child ?? const SizedBox.shrink()),
      // Dark mode first — the product is used at night in a van.
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: C.bg,
        colorScheme: const ColorScheme.dark(
          primary: C.accent,
          surface: C.panel,
        ),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
      ),
    ),
  );
}
// x
