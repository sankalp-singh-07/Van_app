import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/brand.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';

/// 01 · cold open — one line, no logo lockup.
///
/// Not wrapped in [OnboardingScaffold]: there is no step to record, nothing to
/// go back to, and a progress bar reading 0 % is a worse first impression than
/// no progress bar.
class ColdScreen extends StatelessWidget {
  const ColdScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: C.bg,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                // Centred at normal text sizes, scrollable at accessibility ones —
                // `Center` inside a scroll view that is taller than its content is
                // the standard way to get both without a LayoutBuilder.
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(appName, style: mono(size: 12, spacing: 3)),
                      const SizedBox(height: 18),
                      Semantics(
                        header: true,
                        child: Text(
                          L.of(context).coldTitle,
                          style: sans(
                            size: 34,
                            weight: FontWeight.w600,
                            height: 1.15,
                            spacing: -0.7,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        L.of(context).coldBody,
                        style: sans(size: 17, color: C.muted, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  16,
                  24,
                  24 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AccentButton(
                      L.of(context).coldCta,
                      semanticHint: L.of(context).coldCtaHint,
                      onTap: () => context.go(Routes.rig),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        L.of(context).coldFootnote,
                        textAlign: TextAlign.center,
                        style: mono(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
