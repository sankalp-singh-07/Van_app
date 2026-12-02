import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/account_providers.dart';
import '../../../app/notify_providers.dart';
import '../../../app/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../notify/gateway.dart';
import '../../../surface/surface_providers.dart';

/// The two switches, and the sentence that makes turning both off a real
/// option rather than a hidden one.
///
/// P12's passive-observation switch lives here too. It had no home before —
/// its only control was "Stop asking" on a card that renders about twice a
/// month — which meant a user who turned it off had no way to turn it back on.
/// That is a bug, and one switch panel is the fix for both features.
class NotifySettingsCard extends ConsumerWidget {
  const NotifySettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(notifySettingsProvider);
    final store = ref.watch(notifyPrefsStoreProvider);
    final l = L.of(context);

    Future<void> write(NotifySettings next) async {
      await store?.setSettings(next);
      // Immediately, not on the next model change: "opt-out is respected
      // within one app session" means the pending notifications are gone
      // before the user has put the phone down.
      await ref.read(notificationSchedulerProvider).reconcile();
    }

    // Asked-but-not-granted is the state Android 13+ makes easy to land in,
    // and the OS then drops every notification silently. Saying so here —
    // with the way out — is the honest version of a switch that cannot work.
    final asked =
        ref.watch(notifyPrefsProvider).asData?.value.permissionAsked ?? false;
    // Null is unknown (still loading, or the platform could not say) — not
    // granted. Only a definite false earns the off-state card. (AsyncValue
    // .value is already nullable, so no `??` fallback here.)
    final granted = ref.watch(notificationPermissionProvider).value;

    Future<void> openOsSettings() async {
      await ref.read(notificationGatewayProvider).openOsSettings();
      // Whatever the user did there, ask the OS again rather than trust the
      // cache from before they left.
      ref.invalidate(notificationPermissionProvider);
    }

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.notifyHeading, style: mono(size: 11, spacing: 2)),
          const SizedBox(height: 10),
          _Switch(
            label: l.notifyVanLabel,
            detail: l.notifyVanDetail,
            value: settings.operational,
            // `lifecycle: false` permanently: there is no trial-or-billing
            // switch because there are no trial or billing notifications. It
            // also keeps `settings.silent` meaning what it says below.
            onChanged: (v) => unawaited(
              write(NotifySettings(operational: v, lifecycle: false)),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            settings.silent
                ? l.notifySilent
                : l.notifyQuietHours(
                    kQuietFromHour.toString().padLeft(2, '0'),
                    kQuietUntilHour.toString().padLeft(2, '0'),
                    kOperationalWeeklyCap,
                  ),
            style: sans(size: 12, color: C.dim, height: 1.45),
          ),
          if (asked && granted == false) ...[
            const SizedBox(height: 12),
            InlineErrorCard(
              what: l.notifyOffWhat,
              known: l.notifyOffKnown,
              retryLabel: l.notifyOpenSettings,
              onRetry: () => unawaited(openOsSettings()),
            ),
          ],
          if (defaultTargetPlatform == TargetPlatform.android) ...[
            const Divider(color: C.border, height: 26),
            // P19. Android's answer to a Live Activity. Its own switch rather
            // than a mode of the operational one, because it is not a message:
            // it is silent, it never buzzes, and a user who wants no
            // interruptions may still want the number pinned to the shade.
            _Switch(
              label: l.notifyOngoingLabel,
              detail: l.notifyOngoingDetail,
              value:
                  ref.watch(ongoingNotificationProvider).asData?.value ?? false,
              onChanged: (v) => unawaited(
                ref.read(ongoingNotificationProvider.notifier).set(v),
              ),
            ),
          ],
          const Divider(color: C.border, height: 26),
          _Switch(
            label: l.notifyObserveLabel,
            detail: l.notifyObserveDetail,
            value: ref.watch(vanStateProvider).passiveObservation,
            onChanged: (v) => unawaited(
              ref.read(vanStateProvider.notifier).setPassiveObservation(on: v),
            ),
          ),
        ],
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({
    required this.label,
    required this.detail,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  // The row's Semantics carries an `onTap` because the real `Switch` sits in
  // `ExcludeSemantics` below: without an action of its own, VoiceOver and
  // TalkBack could read the row but not flip it.
  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    label: label,
    hint: detail,
    onTap: () => onChanged(!value),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: sans(size: 15, weight: FontWeight.w500)),
              const SizedBox(height: 2),
              Text(detail, style: sans(size: 12, color: C.muted, height: 1.4)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        ExcludeSemantics(
          child: Switch(
            value: value,
            activeThumbColor: C.bg,
            activeTrackColor: C.accent,
            onChanged: onChanged,
          ),
        ),
      ],
    ),
  );
}
