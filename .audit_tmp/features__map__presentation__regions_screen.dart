import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/toast.dart';
import '../../../data/app_db.dart';
import '../../../l10n/app_localizations.dart';

/// "What's downloaded" — G1's storage screen.
///
/// Its job is to be able to answer, honestly and without hedging, the two
/// questions a user asks when their phone is full: what is this, and what is it
/// costing me. So it shows measured bytes where a download finished and the
/// estimate where one did not, says which is which, and puts the calibration
/// error at the bottom rather than hiding it.
class RegionsScreen extends ConsumerWidget {
  const RegionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);

    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: C.bg,
        surfaceTintColor: Colors.transparent,
        leading: BackButton(color: C.text, onPressed: context.pop),
        title: Text(
          l.downloadsTitle,
          style: sans(size: 17, weight: FontWeight.w600),
        ),
      ),
      // Loading and error are not "nothing is downloaded yet": that copy on a
      // read failure tells a user their downloads are gone when the files are
      // sitting untouched on disk.
      body: ref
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
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  _Total(bytes: total, count: regions.length),
                  const SizedBox(height: 16),
                  if (regions.isEmpty)
                    Text(
                      l.downloadsEmpty,
                      style: sans(size: 14, color: C.muted, height: 1.5),
                    )
                  else
                    for (final r in regions) ...[
                      _RegionRow(
                        region: r,
                        onDelete: () => _confirmDelete(context, ref, r),
                      ),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 20),
                  _Calibration(),
                ],
              );
            },
          ),
    );
  }

  /// Deleting a region throws away something the user deliberately downloaded,
  /// possibly for the trip they are on. It gets a question, never a swipe.
  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    MapRegionRow region,
  ) async {
    final l = L.of(context);
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: C.panel,
        title: Text(l.deleteRegionTitle(region.name), style: sans(size: 16)),
        content: Text(
          l.deleteRegionBody(formatBytes(_size(region))),
          style: sans(size: 14, color: C.muted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: Text(l.keep, style: sans(size: 14, color: C.muted)),
          ),
          TextButton(
            onPressed: () => context.pop(true),
            child: Text(l.delete, style: sans(size: 14, color: C.accent)),
          ),
        ],
      ),
    );
    if (go ?? false) {
      // The row disappears the moment the stream emits, so a silent failure
      // here leaves it on screen with no explanation of why Delete "did
      // nothing" — and a silent success gives no receipt for a destructive
      // action either.
      try {
        await ref.read(mapRegionRepoProvider).delete(region.id);
        if (context.mounted) showToast(context, l.deleted);
      } on Object {
        if (context.mounted) showToast(context, l.deleteRegionFailed);
      }
    }
  }

  static int _size(MapRegionRow r) =>
      r.actualBytes > 0 ? r.actualBytes : r.estimatedBytes;
}

class _Total extends StatelessWidget {
  const _Total({required this.bytes, required this.count});

  final int bytes;
  final int count;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                L.of(context).onThisPhone,
                style: sans(size: 13, color: C.muted),
              ),
              const SizedBox(height: 4),
              Text(
                formatBytes(bytes),
                style: monoTabular(size: 24, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
        Text(
          L.of(context).regionCount(count),
          style: sans(size: 13, color: C.dim),
        ),
      ],
    ),
  );
}

class _RegionRow extends StatelessWidget {
  const _RegionRow({required this.region, required this.onDelete});

  final MapRegionRow region;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final done = region.downloadedAt != null;
    final bytes = region.actualBytes > 0
        ? region.actualBytes
        : region.estimatedBytes;

    return Panel(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(region.name, style: sans(weight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  [
                    // An unfinished download says so rather than looking like
                    // a complete one that happens to be small.
                    if (!done) L.of(context).interrupted,
                    done
                        ? formatBytes(bytes)
                        : L.of(context).estimatedSize(formatBytes(bytes)),
                    if (region.pointCount > 0)
                      L.of(context).stopCount(region.pointCount),
                    'z${region.minZoom}–${region.maxZoom}',
                  ].join(' · '),
                  style: sans(size: 12, color: C.dim),
                ),
              ],
            ),
          ),
          // A ~32 x 20 target on a destructive action. [Pressable] takes it to
          // the 48 dp floor and makes it keyboard-reachable, which a bare
          // `GestureDetector` never was.
          Pressable(
            onTap: onDelete,
            label: L.of(context).deleteRegion(region.name),
            child: const Icon(Icons.delete_outline, size: 20, color: C.dim),
          ),
        ],
      ),
    );
  }
}

/// How far the size estimates have been off, across every completed download.
///
/// P15 promises within 5 %. Rather than measure that once before launch and
/// never again, the app keeps both numbers and shows the answer — a promise
/// that checks itself is the only kind that stays true.
class _Calibration extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rendered only inside the screen's `data` branch, so this re-watch has
    // data whenever it builds; the fallback is belt and braces, and a footnote
    // that vanishes during loading claims nothing false.
    final regions = ref.watch(mapRegionsProvider).asData?.value ?? const [];
    final done = regions.where(
      (r) => r.downloadedAt != null && r.actualBytes > 0,
    );
    if (done.isEmpty) return const SizedBox.shrink();

    final estimated = done.fold<int>(0, (a, r) => a + r.estimatedBytes);
    final actual = done.fold<int>(0, (a, r) => a + r.actualBytes);
    final error = TileSizeModel.error(estimated: estimated, actual: actual);
    if (error == null) return const SizedBox.shrink();

    final l = L.of(context);
    final percent = (error * 100).abs().toStringAsFixed(1);
    return Text(
      error.abs() <= 0.05
          ? l.calibrationWithin(percent)
          : error > 0
          ? l.calibrationUnder(percent)
          : l.calibrationOver(percent),
      style: sans(size: 12, color: C.dim, height: 1.4),
    );
  }
}

/// Bytes, in the unit a human would use. MB and GB in the storage sense the
/// operating system's settings screen uses, so the two agree.
///
/// The unit symbols are deliberately not localised: they are SI-style symbols
/// the OS storage screen shows verbatim in every locale, and this formatter is
/// shared by several screens that must all agree with it.
String formatBytes(int bytes) {
  const mb = 1024 * 1024;
  if (bytes >= 1024 * mb) {
    return '${(bytes / (1024 * mb)).toStringAsFixed(1)} GB';
  }
  if (bytes >= mb) return '${(bytes / mb).round()} MB';
  if (bytes >= 1024) return '${(bytes / 1024).round()} KB';
  return '$bytes B';
}
// x
