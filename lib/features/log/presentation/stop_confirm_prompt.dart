// After a log with coordinates, ask "was this at {stop}?" so one tap
// becomes map freshness. Queued behind the undo toast; Confirm records a
// confirmation, Dismiss (or timeout/swipe) records nothing.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/toast.dart';
import '../../../diagnostics/reporter.dart';
import '../../../repo/contribution_repo.dart';
import '../../../repo/service_repo.dart';

/// Ask once whether a just-logged entry belongs to the nearest known stop.
///
/// Fire-and-forget: never throws, never toasts, never disturbs the undo
/// window already showing — the prompt queues behind it. No prompt for
/// backdated entries: callers only pass coordinates actually attached to
/// the log, never the phone's current position stamped onto a past event.
void maybePromptStopConfirm(
  ScaffoldMessengerState messenger, {
  required ServiceRepo services,
  required ContributionRepo contributions,
  required double lat,
  required double lon,
  required String confirmLabel,
  required String dismissLabel,
}) {
  unawaited(
    _ask(
      messenger,
      services: services,
      contributions: contributions,
      lat: lat,
      lon: lon,
      confirmLabel: confirmLabel,
      dismissLabel: dismissLabel,
    ),
  );
}

Future<void> _ask(
  ScaffoldMessengerState messenger, {
  required ServiceRepo services,
  required ContributionRepo contributions,
  required double lat,
  required double lon,
  required String confirmLabel,
  required String dismissLabel,
}) async {
  final ServicePoint? stop;
  try {
    // 150 m default: a forecourt, not a town — see [ServiceRepo.nearest].
    stop = await services.nearest(lat: lat, lon: lon);
  } on Object {
    // Opportunistic prompt; a failed lookup is silence, not an error.
    return;
  }
  if (stop == null) return;
  final stopId = stop.id;
  // ponytail: plain English until l10n owns a "was this at {name}?" key —
  // nearestBest/freshnessConfirmed don't fit (detour copy / "ago" copy).
  // Buttons reuse L.detailConfirm / L.dismiss, so no new ARB keys.
  final message = 'Was this at ${stop.name}?';
  // Queued, not shown over: `showSnackBar` waits behind the undo window
  // instead of evicting it — see [showToastVia]'s `critical` path.
  messenger.showSnackBar(
    SnackBar(
      content: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(message, style: sans(size: 14)),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: messenger.hideCurrentSnackBar,
                    child: Text(dismissLabel, style: sans(size: 14)),
                  ),
                  TextButton(
                    onPressed: () {
                      messenger.hideCurrentSnackBar();
                      // The log already succeeded; this confirmation must
                      // never surface a failure nor disturb the undo toast.
                      unawaited(() async {
                        try {
                          await contributions.confirm(stopId);
                        } on Object {
                          Reporter.instance.leaveBreadcrumb(
                            'log: stop confirm failed',
                          );
                        }
                      }());
                    },
                    child: Text(
                      confirmLabel,
                      style: sans(size: 14, color: C.accent),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      backgroundColor: C.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: C.borderLit),
      ),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 90),
      duration: readingTime(
        '$message $confirmLabel $dismissLabel',
        floorMs: 5000,
      ),
    ),
  );
}
