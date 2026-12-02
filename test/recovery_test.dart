import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/recovery.dart';
import 'package:vantera/diagnostics/reporter.dart';

void main() {
  setUp(() {
    Reporter.instance = Reporter(sink: InMemoryCrashSink());
  });

  testWidgets('the recovery screen renders instead of crashing', (
    tester,
  ) async {
    // Regression: RecoveryApp built a bare MaterialApp with no localizations
    // delegates, so `L.of(context)` threw on the very first build — a crash
    // on the screen whose whole job is surviving one. Nothing else covered
    // this widget.
    await tester.pumpWidget(
      const RecoveryApp(error: FormatException('corrupt page')),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // The scrubbed exception is on screen for a support conversation.
    expect(find.textContaining('corrupt page'), findsOneWidget);
    // A database that will not open is what "start over" repairs.
    expect(find.text('Start over'), findsOneWidget);
  });

  testWidgets('a failure before the database open does not offer to wipe it', (
    tester,
  ) async {
    // Regression: `bootstrap` routes every pre-runApp failure here, so a
    // missing build-time key landed on a screen offering to delete every log
    // the user has — which repairs nothing and cannot be undone.
    await tester.pumpWidget(
      RecoveryApp(
        error: StateError('A prod release must supply REVENUECAT_IOS_KEY'),
        canStartOver: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('REVENUECAT_IOS_KEY'), findsOneWidget);
    expect(find.text('Start over'), findsNothing);
  });
}
