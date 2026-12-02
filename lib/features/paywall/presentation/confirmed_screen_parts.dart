part of 'confirmed_screen.dart';

extension ConfirmedScreenParts on ConfirmedScreen {
  /// **ADR 0025.** The permission ask, moved to the front of the trial.
  ///
  /// ADR 0016 §6 put it after the first logged fill, and the reasoning was
  /// right: never on launch, never before onboarding has paid off. What it
  /// missed is that the ask and the log are circular. A trial user who never
  /// logs is never asked, so no notification can ever reach them, so nothing
  /// brings them back to log — and "never logged" is the single largest
  /// non-converting cohort the funnel has.
  ///
  /// This screen is neither launch nor before value: it is after the reveal,
  /// the tune screen, the arithmetic and a purchase decision. On iOS the ask
  /// is *provisional* (`NotificationGateway.requestPermission`) — quiet
  /// delivery, no dialog — so there is nothing here to burn; on Android 13+ it
  /// is the real dialog, at the moment the user has just told us they want
  /// this app to watch their tanks for a week.
  ///
  /// On tap rather than from `build`, so it is user-initiated and cannot land
  /// mid-frame on a screen the user has not read yet. `askPermission` is
  /// idempotent against `notify_permission_asked`, so the original call after
  /// the first logged fill stays exactly where it is and becomes the fallback
  /// for anyone who arrives at a log without having been asked.
  void _ask(WidgetRef ref) =>
      unawaited(ref.read(notificationSchedulerProvider).askPermission());
}

class _TrialStatus extends StatelessWidget {
  const _TrialStatus({
    required this.endsLabel,
    required this.pending,
    required this.prefix,
    required this.suffix,
    required this.checking,
  });

  final String? endsLabel;
  final bool pending;
  final String prefix;
  final String suffix;
  final String checking;

  @override
  Widget build(BuildContext context) {
    if (endsLabel != null) {
      return Text.rich(
        TextSpan(
          style: sans(size: 16, color: C.muted, height: 1.5),
          children: [
            TextSpan(text: prefix),
            TextSpan(
              text: endsLabel,
              style: sans(size: 16, weight: FontWeight.w600),
            ),
            TextSpan(text: suffix),
          ],
        ),
      );
    }
    // Null until the store's own answer has landed — the
    // row is written moments after the purchase that opened
    // this screen. Waiting with a spinner, not silence;
    // once the answer is in and there is still no date,
    // there is no trial and nothing to wait for.
    if (pending) {
      return Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
          // Expanded, not bare: at accessibility text
          // sizes the bare text overflowed the row by
          // 300+ px instead of wrapping.
          Expanded(
            child: Text(checking, style: sans(size: 14, color: C.muted)),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}

class _LogFirstPanel extends StatelessWidget {
  const _LogFirstPanel({
    required this.prefix,
    required this.your,
    required this.suffix,
  });

  final String prefix;
  final String your;
  final String suffix;

  @override
  Widget build(BuildContext context) => Panel(
    child: Text.rich(
      TextSpan(
        style: sans(color: C.muted, height: 1.5),
        children: [
          TextSpan(text: prefix),
          TextSpan(
            text: your,
            style: sans(color: C.text),
          ),
          TextSpan(text: suffix),
        ],
      ),
    ),
  );
}
