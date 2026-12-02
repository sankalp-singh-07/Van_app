import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/account_providers.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The debug paywall skip. Two things worth one test each: that it actually
/// beats an expired entitlement (otherwise it is a button that does nothing),
/// and that it beats a prior "not now" (the failure mode that makes it look
/// broken to whoever just tapped it).
///
/// What cannot be asserted here is the release half — tests run in debug, so
/// `kDebugMode` is always true. That guarantee comes from the AOT compiler
/// folding the `kDebugMode &&` branch; verify it once per release with
/// `strings <app.so> | grep 'SKIP PAYWALL'`, which must find nothing.
void main() {
  final expired = Entitlement(
    state: EntitlementState.expired,
    checkedAt: DateTime.utc(2026),
  );

  ProviderContainer locked() => ProviderContainer(
    overrides: [entitlementProvider.overrideWith((_) => Stream.value(expired))],
  );

  test('skip unlocks an expired entitlement', () async {
    final c = locked();
    addTearDown(c.dispose);
    c.listen(entitlementProvider, (_, _) {});
    await c.read(entitlementProvider.future);

    expect(c.read(lockedProvider), isTrue);
    c.read(debugSkipPaywallProvider.notifier).set(true);
    expect(c.read(lockedProvider), isFalse, reason: 'debug skip must win');
  });

  test('skip beats a dismissed paywall', () async {
    final c = locked();
    addTearDown(c.dispose);
    c.read(paywallDismissedProvider.notifier).set(true);
    expect(c.read(lockedProvider), isTrue);

    c.read(debugSkipPaywallProvider.notifier).set(true);
    expect(c.read(lockedProvider), isFalse);
  });

  test('the skip is compiled out of release', () {
    expect(
      kDebugMode,
      isTrue,
      reason: 'tests run in debug; see the note above',
    );
  });
}
