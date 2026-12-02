import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/account_providers.dart';
import '../../../app/toast.dart';
import '../../../auth/auth_api.dart';
import '../../../l10n/app_localizations.dart';
import '../../../repo/identity_repo.dart';
import '../../../surface/share.dart';
import '../../paywall/purchase_controller.dart';

/// Account, export, deletion, and the store's own subscription page.
///
/// All four in one card because they are one subject — "what you have here and
/// how to take it away" — and because burying deletion is both a dark pattern
/// and, since 2022, an App Store rejection.
///
/// Stateful for one reason: every row here starts an async job with real
/// consequences, and a row that gives no feedback and stays tappable gets
/// tapped twice. `_busy` is what makes the second tap a no-op.
class AccountCard extends ConsumerStatefulWidget {
  const AccountCard({super.key});

  @override
  ConsumerState<AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends ConsumerState<AccountCard> {
  bool _busy = false;

  /// Runs [job] with the card inert, and never lets an exception escape.
  ///
  /// Every one of these used to be a bare `unawaited(...)`: `_export` had no
  /// `catch` at all, and `_signIn` caught two named auth failures and nothing
  /// else — including the `accountId!` assertion inside it. A throw from any of
  /// them vanished into the zone, so the user tapped, waited, and was told
  /// nothing either way.
  Future<void> _run(Future<void> Function(L l) job) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l = L.of(context);
    try {
      await job(l);
    } on AuthUnavailable {
      if (mounted) showToast(context, l.accountOffline);
    } catch (_) {
      if (mounted) showToast(context, l.accountFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final identity = ref.watch(identityProvider);

    // `.asData?.value` was null for `loading` and `error` as well as for
    // "no account", so a signed-in user saw the whole no-account pitch — and
    // its "Create an account" button — every time the identity row was being
    // re-read. `valueOrNull` on the *previous* data is what keeps the card
    // steady across a refresh; only a genuinely absent identity reads as
    // signed out.
    final signedIn = identity.value?.accountId != null;
    final unknown = identity.isLoading && !identity.hasValue;

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.accountHeading, style: mono(size: 11, spacing: 2)),
          const SizedBox(height: 10),
          Text(
            unknown
                ? l.accountChecking
                : signedIn
                ? l.accountSignedIn
                : l.accountNone,
            style: sans(size: 13, color: C.muted, height: 1.5),
          ),
          const SizedBox(height: 14),
          // Nothing account-shaped is offered until the answer is known:
          // "Create an account" on an account that already exists re-runs the
          // link flow against a live identity.
          if (!unknown)
            if (!signedIn)
              // The passkey credential comes from a platform API this build
              // does not ship yet — see `HttpAuthApi`, which acquires none.
              // Inert and saying so is the honest state; the previous version
              // POSTed an empty credential the server always rejected, so
              // this was a prominent button whose only outcome was a generic
              // "something went wrong" toast.
              _Action(
                l.accountCreate,
                detail: l.accountCreateUnavailable,
                enabled: false,
                onTap: () {},
              )
            else
              _Action(
                l.accountSignOut,
                detail: l.accountSignOutDetail,
                enabled: !_busy,
                onTap: () => unawaited(
                  _run((_) async => ref.read(identityRepoProvider)?.signOut()),
                ),
              ),
          _Action(
            l.accountExport,
            detail: l.accountExportDetail,
            enabled: !_busy,
            onTap: () => unawaited(_run(_export)),
          ),
          _Action(
            l.accountManage,
            detail: l.accountManageDetail,
            enabled: !_busy,
            onTap: () => unawaited(
              _run(
                (_) => ref
                    .read(purchaseControllerProvider.notifier)
                    .manage(context: context),
              ),
            ),
          ),
          _Action(
            l.accountDelete,
            detail: l.accountDeleteDetail,
            danger: true,
            enabled: !_busy,
            onTap: () => unawaited(_delete()),
          ),
        ],
      ),
    );
  }
}

/// The three jobs with consequences — a network link, a share sheet, an
/// irreversible delete. Split from the layout above for the same reason
/// `log_sheet.dart` splits its commit path out: a reader looking for any of
/// them should not have to scroll past a list of rows to find them.
extension _AccountJobs on _AccountCardState {
  // `_signIn` is deliberately gone. The linking sequence (repo.link →
  // billing.identify → entitlement save → pull) belongs to the day
  // `HttpAuthApi` can actually acquire a credential; until then the row is
  // disabled above rather than wired to a call that always fails.

  /// **A file, not a wall of text.**
  ///
  /// This used to be `ShareParams(text: json, fileNameOverrides: [...])`, and
  /// `fileNameOverrides` only applies to `files` — with no `files` it is
  /// ignored entirely. So the whole export went to the share sheet as one
  /// enormous string: unopenable as a document, truncated by most targets, and
  /// silently lossy in anything with a message length limit. On the path that
  /// exists to satisfy a GDPR access request.
  ///
  /// Written to the temp directory rather than to documents: it is a handoff to
  /// another app, not app state, and the OS reclaims it. The name carries the
  /// date *and time* because a user exporting twice wants two files, not an
  /// overwrite.
  Future<void> _export(L l) async {
    final json = await ref.read(identityRepoProvider)!.export();
    final dir = await getTemporaryDirectory();
    final t = DateTime.now();
    final stamp =
        '${t.toIso8601String().split('T').first}-'
        '${t.hour.toString().padLeft(2, '0')}'
        '${t.minute.toString().padLeft(2, '0')}'
        '${t.second.toString().padLeft(2, '0')}';
    final file = File(
      '${dir.path}${Platform.pathSeparator}vantera-$stamp.json',
    );
    await file.writeAsString(json);

    if (!mounted) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        sharePositionOrigin: shareOrigin(context),
      ),
    );
  }

  Future<void> _delete() async {
    final l = L.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AlertDialog(
            backgroundColor: C.panel,
            title: Text(l.deleteAllTitle, style: sans(size: 17)),
            content: Text(
              l.deleteAllBody,
              style: sans(size: 14, color: C.muted, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l.keepIt, style: sans(size: 14)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l.delete, style: sans(size: 14, color: C.lpg)),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    await _run((l) async {
      await ref.read(identityRepoProvider)!.deleteAccount();
      if (mounted) showToast(context, l.deleted);
    });
  }
}

class _Action extends StatelessWidget {
  const _Action(
    this.label, {
    required this.detail,
    required this.onTap,
    this.danger = false,
    this.enabled = true,
  });

  final String label;
  final String detail;
  final VoidCallback onTap;
  final bool danger;

  /// False while another row's job is in flight. Dimmed and inert, and the
  /// screen reader is told so — an enabled-looking row that swallows taps is
  /// worse than one that says why.
  final bool enabled;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    enabled: enabled,
    label: label,
    hint: detail,
    child: Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: sans(
                size: 14,
                weight: FontWeight.w600,
                // The palette has no red; lpg orange is the warmest thing in it
                // and reads as "careful" without the false alarm of an error.
                color: danger ? C.lpg : C.accent,
              ),
            ),
            const SizedBox(height: 2),
            Text(detail, style: sans(size: 12, color: C.dim, height: 1.4)),
          ],
        ),
      ),
    ),
  );
}
