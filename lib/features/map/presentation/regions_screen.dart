import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../app/toast.dart';
import '../../../data/app_db.dart';
import '../../../l10n/app_localizations.dart';
import '../region_download.dart' show deleteTilePack;

part 'regions_parts.dart';

/// "What's downloaded" — G1's storage screen.
///
/// Its job is to be able to answer, honestly and without hedging, the two
/// questions a user asks when their phone is full: what is this, and what is it
/// costing me. So it shows measured bytes where a download finished and the
/// estimate where one did not, says which is which, and puts the calibration
/// error at the bottom rather than hiding it.
class RegionsScreen extends ConsumerStatefulWidget {
  const RegionsScreen({super.key});

  @override
  ConsumerState<RegionsScreen> createState() => _RegionsScreenState();
}

class _RegionsScreenState extends ConsumerState<RegionsScreen> {
  /// Ids with a delete in flight. The row stays on screen until the stream
  /// emits, so without this a second tap fires a second delete.
  final _deleting = <String>{};

  /// A region whose tile pack is gone but whose accounting row survived.
  /// Kept so the card below can retry just the row delete.
  MapRegionRow? _rowFailed;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);

    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: C.bg,
        surfaceTintColor: Colors.transparent,
        // `popOrHome`, not `context.pop`, like every other screen pushed over
        // the shell. This one was the exception, and a bare `pop` throws
        // `GoError` when there is nothing beneath it — which is the state a
        // restored session or a cold deep link starts in.
        leading: BackButton(color: C.text, onPressed: () => popOrHome(context)),
        title: Text(
          l.downloadsTitle,
          style: sans(size: 17, weight: FontWeight.w600),
        ),
      ),
      // Loading and error are not "nothing is downloaded yet": that copy on a
      // read failure tells a user their downloads are gone when the files are
      // sitting untouched on disk.
      body: SafeArea(
        child: ref
            .watch(mapRegionsProvider)
            .when(
              // Static, not a spinner: this state lasts one frame on any real
              // device, and an indeterminate animation here means every widget
              // test that pumps the screen can never settle.
              loading: () => Center(
                child: Text('…', style: mono(size: 14, color: C.dim)),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.all(20),
                child: InlineErrorCard(
                  what: l.downloadsLoadFailedWhat,
                  known: l.downloadsLoadFailedKnown,
                ),
              ),
              data: (regions) {
                final total = regions.fold<int>(0, (a, r) => a + _size(r));
                return RefreshIndicator(
                  color: C.accent,
                  backgroundColor: C.panel,
                  // Local re-read: the regions are a watched stream, so
                  // invalidating re-issues the query.
                  onRefresh: () async {
                    ref.invalidate(mapRegionsProvider);
                  },
                  child: CardFlow(
                    // Always scrollable so pull-to-refresh works with few
                    // regions too — same shape as the forecast screen.
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    spacing: 8,
                    header: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Total(bytes: total, count: regions.length),
                        // Partial failure, kept visible: the bytes are gone but
                        // the row survived, and a toast alone leaves no way back.
                        if (_rowFailed case final failed?) ...[
                          const SizedBox(height: 8),
                          InlineErrorCard(
                            what: l.deleteRegionFailed,
                            known: '',
                            retryLabel: l.retry,
                            onRetry: () => _retryRowDelete(failed),
                          ),
                        ],
                        if (regions.isEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            l.downloadsEmpty,
                            style: sans(size: 14, color: C.muted, height: 1.5),
                          ),
                        ],
                      ],
                    ),
                    footer: _Calibration(),
                    children: [
                      for (final r in regions)
                        _RegionRow(
                          region: r,
                          deleting: _deleting.contains(r.id),
                          onDelete: () => _confirmDelete(context, r),
                        ),
                    ],
                  ),
                );
              },
            ),
      ),
    );
  }

  /// Deleting a region throws away something the user deliberately downloaded,
  /// possibly for the trip they are on. It gets a question, never a swipe.
  Future<void> _confirmDelete(BuildContext context, MapRegionRow region) async {
    if (_deleting.contains(region.id)) return;
    // Captured before the awaits: the dialog and the deletes outlive the
    // frame, and the toasts below must still speak — see `showToastVia`.
    final l = L.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final direction = Directionality.of(context);
    final formats = ref.read(formatsProvider);
    if (!await confirmRegionDelete(context, region: region, formats: formats)) {
      return;
    }
    setState(() => _deleting.add(region.id));
    try {
      // The tile pack goes first. If MapLibre will not give the bytes back,
      // the row stays and the toast says so — deleting only the accounting
      // row reported space freed that was not, which is how a "deleted"
      // region kept costing the user its download.
      if (!await deleteTilePack(region.tileRegionId)) {
        showToastVia(messenger, l.deleteRegionFailed, direction);
        return;
      }
      // The row disappears the moment the stream emits, so a silent failure
      // here leaves it on screen with no explanation of why Delete "did
      // nothing" — and a silent success gives no receipt for a destructive
      // action either.
      if (await deleteRegionRow(ref, region)) {
        if (!mounted) return;
        setState(() => _rowFailed = null);
        showToastVia(messenger, l.deleted, direction);
      } else if (mounted) {
        setState(() => _rowFailed = region);
      }
    } finally {
      if (mounted) setState(() => _deleting.remove(region.id));
    }
  }

  Future<void> _retryRowDelete(MapRegionRow region) async {
    if (!_deleting.add(region.id)) return;
    setState(() {});
    final l = L.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final direction = Directionality.of(context);
    try {
      if (await deleteRegionRow(ref, region)) {
        if (!mounted) return;
        setState(() => _rowFailed = null);
        showToastVia(messenger, l.deleted, direction);
      }
    } finally {
      if (mounted) setState(() => _deleting.remove(region.id));
    }
  }

  static int _size(MapRegionRow r) =>
      r.actualBytes > 0 ? r.actualBytes : r.estimatedBytes;
}

/// Bytes, in the unit a human would use. MB and GB in the storage sense the
/// operating system's settings screen uses, so the two agree.
///
/// The unit symbols are deliberately not localised: they are SI-style symbols
/// the OS storage screen shows verbatim in every locale, and this formatter is
/// shared by several screens that must all agree with it.
String formatBytes(int bytes, Formats formats) {
  const mb = 1024 * 1024;
  if (bytes >= 1024 * mb) {
    return '${formats.decimal(bytes / (1024 * mb), 1)} GB';
  }
  if (bytes >= mb) return '${formats.integer((bytes / mb).round())} MB';
  if (bytes >= 1024) return '${formats.integer((bytes / 1024).round())} KB';
  return '${formats.integer(bytes)} B';
}
