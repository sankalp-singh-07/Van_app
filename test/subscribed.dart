import 'package:vantera/app/account_providers.dart';

/// **A subscribed install**, for the many tests that are about something else.
///
/// Since ADR 0024, `EntitlementState.none` is locked — and a test that opens a
/// real database gets exactly that, because nothing has ever written an
/// entitlement row to it. Every screen behind a gate then renders the gate, and
/// a test asserting on the dashboard fails with "found 0 widgets with text
/// AUTONOMY", which says nothing about what actually changed.
///
/// So the tests that exercise the *product* declare that the product has been
/// paid for, in one line, next to the line where they declare a configured van.
/// The tests that exercise the *gate* — `gate_test.dart`, `entitlement_test.dart`
/// and the subscription matrix — deliberately do not use this and drive the
/// entitlement themselves.
///
/// A shared constant rather than a copied `overrideWithValue(false)` so that
/// this explanation lives in one place, and so `grep subscribed test/` answers
/// "which tests assume a paying user".
final subscribed = lockedProvider.overrideWithValue(false);
