import 'package:flutter/material.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import 'account_card.dart';
import 'analytics_card.dart';

/// [AccountCard] on a route of its own, reachable while locked.
///
/// The card is also on the build tab, which ADR 0024 gates. Export and erasure
/// are a right rather than a feature — a paywall in front of them is a GDPR
/// problem however the rest of the app is priced, and it is what turns a
/// cancelled subscription into a complaint instead of a churn event. So the
/// same widget gets a second, ungated entrance, linked from `ProGate`'s footer.
///
/// Deliberately the *same* widget and not a locked-down copy: two account
/// screens would drift, and the one that drifts is the one nobody opens until
/// they are angry.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);

    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: C.bg,
        surfaceTintColor: Colors.transparent,
        // `popOrHome` rather than `context.pop`: this is reached from the gate
        // as often as from the build tab, and on a cold start through a gate
        // there is nothing beneath it to pop to.
        leading: BackButton(color: C.text, onPressed: () => popOrHome(context)),
        title: Text(
          l.accountTitle,
          style: sans(size: 17, weight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: const [
            AccountCard(),
            SizedBox(height: 20),
            // The same opt-in as on the build tab, reachable while locked: the
            // build tab sits behind `ProGate`, and consent must be grantable
            // before the paywall.
            AnalyticsCard(),
          ],
        ),
      ),
    );
  }
}
