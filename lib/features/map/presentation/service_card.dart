import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/toast.dart';
import '../../../l10n/app_localizations.dart';
import '../directions.dart';
import 'service_list.dart' show freshnessLine;

/// The card that rises from the bottom when a marker is tapped.
///
/// The name, what it costs you, what it offers, and the two things anyone
/// actually wants from a map pin: take me there, and tell me more. Everything
/// else is on the detail screen — a bottom card that grows into a second
/// screen is a bottom card nobody can dismiss.
class ServiceCard extends StatelessWidget {
  const ServiceCard({
    required this.point,
    required this.detourMinutes,
    required this.routed,
    required this.onDismiss,
    required this.onOpen,
    required this.formats,
    super.key,
  });

  final ServicePoint point;
  final Formats formats;
  final int detourMinutes;

  /// Whether [detourMinutes] came from a routing engine or from geometry.
  final bool routed;

  final VoidCallback onDismiss;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Panel(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        point.name,
                        style: sans(size: 17, weight: FontWeight.w600),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        routed
                            ? l.cardDetour(detourMinutes)
                            : l.cardDetourEstimated(detourMinutes),
                        style: sans(size: 13, color: C.muted),
                      ),
                    ],
                  ),
                ),
                // 8 px around an 18 px icon was a ~26 x 18 target — a third of
                // the 48 dp floor, on the control you reach for while parking.
                // [Pressable] grows it without moving a pixel of the paint.
                Pressable(
                  onTap: onDismiss,
                  label: l.dismiss,
                  child: const Icon(Icons.close, size: 18, color: C.dim),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ServiceChips(point: point, formats: formats),
            if (freshnessLine(l, point) case final line?) ...[
              const SizedBox(height: 8),
              Text(line, style: sans(size: 12, color: C.dim)),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Button(
                    label: l.directions,
                    primary: true,
                    onTap: () => _directions(context),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Button(label: l.details, onTap: onOpen),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _directions(BuildContext context) async {
    switch (await openDirections(point)) {
      case DirectionsResult.opened:
        return;
      case DirectionsResult.cancelled:
        // The user dismissed the handoff: a no-op, not a failure. No toast.
        return;
      case DirectionsResult.unavailable:
        break;
    }
    if (!context.mounted) return;

    // Nothing on the device took the handoff. A coordinate the user can paste
    // is a working answer; "could not open maps" is not.
    final coordinate = coordinateFor(point);
    await Clipboard.setData(ClipboardData(text: coordinate));
    if (context.mounted) {
      showToast(context, L.of(context).noMapsAppCopied(coordinate));
    }
  }
}

/// The service chips: what this stop can actually do for you.
class ServiceChips extends StatelessWidget {
  const ServiceChips({required this.point, required this.formats, super.key});

  final ServicePoint point;
  final Formats formats;

  /// The chip order, which is the order the chips read in, not the order the
  /// data arrives in.
  static const _order = [
    'water',
    'greyDump',
    'blackDump',
    'propane',
    'electric',
  ];

  static String _label(L l, String service) => switch (service) {
    'water' => l.chipPotableWater,
    'greyDump' => l.grey,
    'blackDump' => l.chipBlack,
    'propane' => l.chipLpg,
    _ => l.chipShorePower,
  };

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final services = point.services.isEmpty ? {point.kind} : point.services;
    final ordered = _order.where(services.contains);

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final s in ordered) _chip(_label(l, s), resourceColor(_keyFor(s))),
        if (point.isFree) _chip(l.filterFree, C.ok),
        // The barrier is a chip when it is known and a *different* chip when it
        // is not. Silence would read as "no barrier", and that is the reading
        // that costs someone a roof.
        if (point.heightBarrierCm case final cm?)
          // In the user's units — always-metres on a roof-clearance number
          // was the one place a unit muddle is safety-relevant.
          _chip(l.chipHeightLimit(formats.height(cm)), C.muted)
        else
          _chip(l.chipHeightUnknown, C.dim),
      ],
    );
  }

  static String _keyFor(String service) => switch (service) {
    'water' => 'water',
    'greyDump' || 'blackDump' => 'grey',
    'electric' => 'power',
    _ => 'propane',
  };

  static Widget _chip(String label, Color colour) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: colour.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(label, style: sans(size: 12, color: colour)),
  );
}

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final String label;
  final bool primary;
  final VoidCallback onTap;

  @override
  // Pressable, not a bare GestureDetector: focus ring, keyboard activation
  // and the 48 dp floor — the same fix the header icons already got.
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: label,
    child: Container(
      height: 48,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: primary ? C.accent : C.sunken,
        border: Border.all(color: primary ? C.accent : C.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: sans(
          size: 14,
          weight: FontWeight.w600,
          color: primary ? C.bg : C.text,
        ),
      ),
    ),
  );
}
