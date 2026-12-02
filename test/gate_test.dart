import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/account_providers.dart';
import 'package:vantera/features/build/presentation/what_if.dart';
import 'package:vantera/features/paywall/presentation/pro_gate.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The two branches added with the gate, both of which fail silently if they
/// break: a gate that renders but still lets the screen underneath be tapped,
/// and a what-if that moves a slider without saying why the number stood still.
void main() {
  Future<L> pump(WidgetTester tester, {required bool locked, Widget? body}) {
    late L l;
    return tester
        .pumpWidget(
          ProviderScope(
            overrides: [lockedProvider.overrideWithValue(locked)],
            child: MaterialApp(
              localizationsDelegates: L.localizationsDelegates,
              supportedLocales: L.supportedLocales,
              theme: ThemeData(brightness: Brightness.dark),
              home: Builder(
                builder: (context) {
                  l = L.of(context);
                  return Scaffold(body: body ?? const SizedBox.shrink());
                },
              ),
            ),
          ),
        )
        .then((_) => l);
  }

  Widget gate(Widget child) =>
      ProGate(feature: 'test', title: 'Gated', body: 'Body', child: child);

  testWidgets('unlocked renders the feature and nothing else', (tester) async {
    await pump(
      tester,
      locked: false,
      body: gate(const Text('the map', textDirection: TextDirection.ltr)),
    );

    expect(find.text('the map'), findsOneWidget);
    expect(find.text('Gated'), findsNothing);
  });

  testWidgets('locked shows the offer and makes the feature unreachable', (
    tester,
  ) async {
    var tapped = false;
    await pump(
      tester,
      locked: true,
      body: gate(
        GestureDetector(
          onTap: () => tapped = true,
          behavior: HitTestBehavior.opaque,
          child: const SizedBox.expand(),
        ),
      ),
    );

    expect(find.text('Gated'), findsOneWidget);

    // The blurred screen is still painted — that is the point — so the guard
    // that matters is that it cannot be *used*. Tapping straight through the
    // scrim into the feature underneath is the failure this asserts against.
    await tester.tapAt(const Offset(20, 20));
    await tester.pump();
    expect(tapped, isFalse);
  });

  testWidgets('every gated surface has copy of its own', (tester) async {
    // The gate tags are the analytics parameter that answers "which gate
    // actually sells this" — the whole reason there are seven rather than one.
    // A tag with no copy behind it renders an empty card, and a tag that
    // duplicates another's copy quietly merges two answers into one.
    final l = await pump(tester, locked: true);

    final copy = <String, (String, String)>{
      'home': (l.gateHomeTitle, l.gateHomeBody),
      'log': (l.gateLogTitle, l.gateLogBody),
      'map': (l.gateMapTitle, l.gateMapBody),
      'build': (l.gateBuildTitle, l.gateBuildBody),
      'forecast': (l.gateForecastTitle, l.gateForecastBody),
      'resource': (l.gateResourceTitle, l.gateResourceBody),
      'service': (l.gateServiceTitle, l.gateServiceBody),
      'regions': (l.gateRegionsTitle, l.gateRegionsBody),
    };

    for (final MapEntry(key: tag, value: (title, body)) in copy.entries) {
      expect(title, isNotEmpty, reason: '$tag has no title');
      expect(body, isNotEmpty, reason: '$tag has no body');
    }

    final titles = [for (final (t, _) in copy.values) t];
    expect(titles.toSet(), hasLength(titles.length), reason: 'duplicated copy');
  });

  testWidgets('a locked gate still offers a way to the data', (tester) async {
    // ADR 0024's one non-negotiable. `AccountCard` — export and erasure — is
    // on the build tab, which is now behind this gate, so the gate's own
    // footer is the only entrance a locked user can reach. Export is a right,
    // not a feature, and a paywall in front of it is a GDPR problem however
    // the rest of the app is priced.
    final l = await pump(
      tester,
      locked: true,
      body: gate(const SizedBox.expand()),
    );

    expect(find.text(l.gateMyData), findsOneWidget);
  });

  testWidgets('a locked gate still offers a way to diagnostics', (
    tester,
  ) async {
    // `/diagnostics` is deliberately ungated, and the router says so in as
    // many words: it is how a locked-out user produces a support bundle, and
    // gating your own support channel converts churn into one-star reviews.
    //
    // But its only entrance was `BuildTab`, which *is* behind this gate — so
    // the route was ungated and unreachable at the same time, and the single
    // user the exemption was written for could not get to it. An ungated route
    // with no reachable entrance is not an exemption, it is a dead route, and
    // nothing failed when it was one.
    final l = await pump(
      tester,
      locked: true,
      body: gate(const SizedBox.expand()),
    );

    expect(find.text(l.gateDiagnostics), findsOneWidget);
  });

  testWidgets('a slider that changes nothing says which resource binds', (
    tester,
  ) async {
    // The water-bound case: no grey tank to fill, plenty of array and gas, so
    // fresh water is what runs out first and neither the battery slider nor
    // the solar one can move the total. That is exactly the configuration the
    // "the number didn't change" report comes from.
    const van = VanState(
      freshLitres: 100,
      greyType: 'none',
      batteryAh: 200,
      solarW: 800,
      bottles: 4,
    );
    final autonomy = computeAutonomy(van);
    expect(autonomy.binding.key, 'water');

    final l = await pump(
      tester,
      locked: false,
      body: WhatIfHeader(
        autonomy: autonomy,
        deltaHours: 0,
        dirty: true,
        formats: defaultFormats,
      ),
    );

    expect(find.text(l.whatIfNoChange(autonomy.binding.label)), findsOneWidget);
  });
}
