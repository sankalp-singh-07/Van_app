import 'dart:async';
// Aliased: intl also exports a TextDirection, and the unqualified name would
// be ambiguous exactly where this file needs the renderer's one.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:intl/intl_standalone.dart'
    if (dart.library.js_interop) 'package:intl/intl_browser.dart';
import 'package:vantera_domain/vantera_domain.dart' show Entitlement;
import 'package:vantera_ui/vantera_ui.dart';

import 'analytics/analytics.dart';
import 'analytics/events.dart';
import 'app/account_providers.dart';
import 'app/clock.dart';
import 'app/data_providers.dart';
import 'app/flags.dart';
import 'app/notify_providers.dart';
import 'app/providers.dart';
import 'app/recovery.dart';
import 'app/router.dart';
import 'data/app_db.dart';
import 'data/db_key.dart';
import 'diagnostics/reporter.dart';
import 'diagnostics/sentry_bootstrap.dart';
import 'features/service/photo.dart';
import 'flavor.dart';
import 'l10n/app_localizations.dart';
import 'repo/entitlement_repo.dart';
import 'repo/forecast_repo.dart';
import 'repo/identity_repo.dart';
import 'repo/notify_prefs_repo.dart';
import 'repo/profile_repo.dart';

void main() => bootstrap(Flavor.prod);

/// Who this install is, set once [IdentityRepo.ensure] has run and read by the
/// crash sink at post time — the sink is built before the database opens, but
/// a report is only ever *sent* long after both.
IdentityRow? _crashIdentity;

/// Shared entry point for every flavor. `main_dev.dart`, `main_staging.dart`
/// and `main_prod.dart` differ only in the [Flavor] they pass.
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  appFlavor = flavor;

  // P27 · first, before anything else can throw. An in-memory sink so the
  // diagnostics screen and the support bundle have something to show; nothing
  // leaves the device until a backend is configured (ADR 0021), and every
  // report is scrubbed on the way in either way.
  Reporter.instance = Reporter(
    // Identity headers are resolved at post time — the database opens after
    // this line, and a crash report without them is refused by the server.
    sink: crashSinkWithSentry(
      flavor,
      identityHeaders: () async {
        final id = _crashIdentity;
        return id == null
            ? const <String, String>{}
            : {'x-anonymous-id': id.anonymousId};
      },
    ),
  );
  Reporter.instance.install();
  // The SDK initialises here — after the Reporter owns the global handlers
  // (it must stay the single handler; see sentry_bootstrap.dart), before
  // anything that can throw. A crash reporter that crashes startup is two
  // problems, so a failed init is reported, not thrown.
  try {
    await initSentryIfConfigured(flavor);
  } on Object catch (error, stack) {
    Reporter.instance.report(error, stack: stack);
  }
  Reporter.instance.leaveBreadcrumb('bootstrap ${flavor.name}');

  // Flutter's default error widget is light-theme yellow-and-grey under a
  // dark app — a brand failure on top of whatever actually broke.
  ErrorWidget.builder = (details) => const _QuietErrorBox();

  // **Everything up to `runApp` is guarded, not just the database open.**
  //
  // `install()` above sets `PlatformDispatcher.onError` to return true, which
  // is right for a running app and lethal here: nothing between this line and
  // `runApp` had a `try`, so a throw was reported, swallowed, and left the
  // process alive on the *native* splash — the centred mark, forever, with no
  // first frame and no crash to find. Both store keys and the keystore live in
  // that window, and both differ between a dev run and an installed prod
  // build, which is exactly when nobody is attached to a debugger.
  //
  // The recovery screen is not only about a broken database any more. It is
  // the answer to "the app did not start", and its job is to *say the reason*.
  try {
    await _start(flavor);
  } on Object catch (error, stack) {
    Reporter.instance.report(error, stack: stack, fatal: true);
    runApp(RecoveryApp(error: error, canStartOver: _reachedDatabase));
  }
}

/// Whether the failure happened at or after the database open.
///
/// The recovery screen's "start over" deletes every log the user has — the one
/// repair for a database that will not open, and pure data loss for a failure
/// that happened before it was ever touched. Only the startup path knows which
/// one this was.
bool _reachedDatabase = false;

/// Fail-open over [Routes.resumeTarget]: a finished onboarding (profile row,
/// no step) with a locked entitlement starts at the reveal — the aha the user
/// already earned — rather than at home, where the gate would be the first
/// thing they see. Null entitlement (widget tests, which pass none) keeps the
/// old target.
String _failOpenInitialLocation(ProfileDraft? resumed, Entitlement? entitlement) {
  final target = Routes.resumeTarget(
    resumed?.step,
    hasProfile: resumed != null,
  );
  if (resumed != null &&
      resumed.step == null &&
      entitlement != null &&
      !entitlement.unlocked(DateTime.now())) {
    return Routes.reveal;
  }
  return target;
}

Future<void> _start(Flavor flavor) async {
  // The brand is settled (VANTERA — see brand.dart), so the old name gate is
  // gone. The store keys still have to be real: a prod release wired to
  // FakeBilling grants subscriptions for free.
  checkStoreConfigured();
  checkBackendConfigured();

  // The app's background clock starts here rather than starting itself, so a
  // widget test gets a deterministic frozen one. See `clock.dart`.
  kClockTicks = true;

  // Month names, weekday names and number grouping all come from intl, which
  // ships only `en` symbols until this runs.
  Intl.systemLocale = await findSystemLocale();
  await initializeDateFormatting();

  // Opening the database is the one thing that must happen before the first
  // frame — everything downstream reads from it, never from the network.
  // `openAppDb` recovers from a key the keystore no longer has; a migration
  // that failed part-way, a corrupt page or a full disk during `createAll`
  // reaches the guard in `bootstrap`.
  _reachedDatabase = true;
  final db = await openAppDb();
  Reporter.instance.leaveBreadcrumb('database open');

  // One row, read before the first frame, so a user who was killed at step 3
  // relaunches *onto* step 3 rather than seeing the cold open and then being
  // yanked forward. Doing this asynchronously after `runApp` would trade a
  // 1 ms read for a visible flash.
  final resumed = await ProfileRepo(db).readDraft();

  // Cold notification payload wins only when onboarding is finished (or never
  // started): mid-flow the resume target owns the start so a tap cannot yank
  // a user off step 3. Fail-open: null on any platform error.
  final coldRoute = await readColdNotificationRoute();
  final String? initialRoute =
      (coldRoute != null &&
          coldRoute.isNotEmpty &&
          resumed?.step == null)
      ? coldRoute
      : null;

  // Who this install is. Before the first frame and before anything can write
  // a row, because every row is owned by this identity — and it is created
  // offline, with no account and no network, which is the promise the cold
  // open makes.
  final identity = await IdentityRepo(db).ensure();
  _crashIdentity = identity;

  // The entitlement, read before the first frame for the same reason the
  // profile is: `lockedProvider` answers from this until the drift watch
  // lands, so a lapsed subscriber's gated content does not flash unlocked
  // on every cold start.
  final entitlement = await EntitlementRepo(db).read();

  // P29 · the experiment assignment is derived from the install id, so it is
  // decided here, offline, before any screen asks — and is the same answer on
  // every screen that does.
  Flags.instance.installId = identity.anonymousId;

  // P29 · hydrate the consent gate before the first track. `Analytics`
  // defaults to unknown (collects nothing), and the first `coldOpen` must
  // reflect the stored answer rather than the default. Read here rather than
  // through the provider so the gate is correct before the first frame; the
  // consent card keeps it in step from then on.
  final notifyPrefs = await NotifyPrefsRepo(db).read();
  Analytics.instance.consent = notifyPrefs.analytics ?? Consent.unknown;
  // Close the restart window: without this a `trackOnce` fired before the
  // stored marks finished loading would re-send last session's funnel step.
  await Analytics.instance.onceReady;

  Analytics.instance.track(Event.coldOpen);

  // Housekeeping, not correctness: the forecast read path already filters
  // past days and rows too stale to use, so this only reclaims the disk they
  // were sitting on. Unawaited because nothing on the first frame depends on
  // it, and a delete taking 3 ms is not worth a frame.
  unawaited(ForecastRepo(db).sweep());
  // Photos are files, not rows, so nothing else reclaims them.
  unawaited(sweepOrphanedPhotos(db));

  runApp(
    VanteraApp(
      db: db,
      resumed: resumed,
      identity: identity,
      entitlement: entitlement,
      initialRoute: initialRoute,
    ),
  );
}

class VanteraApp extends StatefulWidget {
  const VanteraApp({
    this.trialEligible,
    this.db,
    this.resumed,
    this.identity,
    this.entitlement,
    this.initialRoute,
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

  /// The entitlement as it was on disk, read before the first frame. Null in
  /// widget tests, which start with the provider's own null default — the same
  /// "not yet known" state a first launch is in for its first milliseconds.
  final Entitlement? entitlement;

  /// Cold-start notification route, when onboarding is finished and a tap
  /// payload was waiting. Null in widget tests and mid-onboarding — the
  /// router then falls back to [_failOpenInitialLocation].
  final String? initialRoute;

  @override
  State<VanteraApp> createState() => _VanteraAppState();
}

class _VanteraAppState extends State<VanteraApp> {
  /// Built once — a GoRouter rebuilt on every frame loses its history.
  late final _router = createRouter(
    trialEligible: widget.trialEligible,
    initialLocation:
        widget.initialRoute ??
        _failOpenInitialLocation(widget.resumed, widget.entitlement),
  );

  @override
  void initState() {
    super.initState();
    // One-shot: if the last launch had to set an unreadable vault aside, say
    // so now — once, calmly, with the file kept, instead of a silent blank
    // onboarding. `takeRecoveryNotice` clears itself, so this answers exactly
    // once per loss.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showRecoveryNotice();
    });
  }

  Future<void> _showRecoveryNotice() async {
    if (widget.db == null) return;
    final when = await const DbKeyStore().takeRecoveryNotice();
    if (!mounted || when == null) return;
    final l = L.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AlertDialog(
            backgroundColor: C.panel,
            title: Text(l.recoveryVaultTitle),
            content: Text(l.recoveryVaultBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(
                  MaterialLocalizations.of(dialogContext).okButtonLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The ProviderScope lives here rather than around `runApp` so that pumping
  /// `VanteraApp` on its own — which is exactly what the widget tests do —
  /// gives a fully working app.
  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [
      maybeAppDbProvider.overrideWithValue(widget.db),
      resumedProfileProvider.overrideWithValue(widget.resumed),
      startupIdentityProvider.overrideWithValue(widget.identity),
      startupEntitlementProvider.overrideWithValue(widget.entitlement),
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
      // The generated `supportedLocales` lists `de` first, so an unsupported
      // device locale would resolve to German. Match by language, fall back
      // to English — the source language of every string in the app.
      localeResolutionCallback: (locale, supported) {
        if (locale != null) {
          for (final s in supported) {
            if (s.languageCode == locale.languageCode) return s;
          }
        }
        return const Locale('en');
      },
      // Everything below the router formats dates and numbers against the
      // locale the app actually resolved to, not the one the device is set to.
      // See `localeProvider` — the two disagree on any device whose language
      // this build does not yet ship.
      // [Readable] used to be here, above every route at once. It moved down to
      // `_route` so that the screens which lay out in two columns on an iPad
      // can have the width, while every single-column screen keeps its 560 dp
      // measure — see the note on `_route`. The modal sheets it used to catch
      // from above now wrap themselves, which is the cost of the move and is
      // asserted in `ipad_test.dart`.
      builder: (context, child) =>
          LocaleSync(child: child ?? const SizedBox.shrink()),
      // Dark mode first — the product is used at night in a van. Pinned
      // explicitly rather than following the system: there is deliberately no
      // light theme, and `ThemeMode.system` would render one the product never
      // designed on any day-mode device.
      themeMode: ThemeMode.dark,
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

/// Flutter's error box, in the brand's voice.
///
/// Reads the ARB when a `Localizations` ancestor exists and falls back to the
/// English source strings when not — this renders in exactly the subtrees
/// where something has already gone wrong, so looking up the words must never
/// be the thing that throws second.
class _QuietErrorBox extends StatelessWidget {
  const _QuietErrorBox();

  @override
  Widget build(BuildContext context) {
    final l = Localizations.of<L>(context, L);
    return Directionality(
      // A build-phase error can leave no Directionality above this either.
      textDirection: Directionality.maybeOf(context) ?? ui.TextDirection.ltr,
      child: ColoredBox(
        color: C.bg,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // English fallback mirrors the ARB `genericErrorTitle` — keep
                  // in sync with it. The ARB is preferred whenever a
                  // `Localizations` ancestor exists; this is for the subtrees
                  // where even that lookup could throw second.
                  l?.genericErrorTitle ?? 'Something went wrong',
                  style: sans(size: 17, weight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  // Same mirror rule as above: keep in sync with ARB
                  // `genericErrorBody`.
                  l?.genericErrorBody ??
                      'This part of the app stopped working. '
                          'Restarting the app usually fixes it.',
                  style: sans(size: 13, color: C.muted, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
