// The storage screen's sections and delete flow, split out of
// `regions_screen.dart` purely for size.
//
// A `part`, not a separate library: every widget here is private to this
// screen and none of it is reusable.
part of 'regions_screen.dart';

class _Total extends ConsumerWidget {
  const _Total({required this.bytes, required this.count});

  final int bytes;
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formats = ref.watch(formatsProvider);
    return Panel(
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
                  formatBytes(bytes, formats),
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
}

class _RegionRow extends ConsumerWidget {
  const _RegionRow({
    required this.region,
    required this.onDelete,
    this.deleting = false,
  });

  final MapRegionRow region;
  final VoidCallback onDelete;

  /// A delete is in flight for this row. Disables the button until the
  /// stream emits or the delete settles.
  final bool deleting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formats = ref.watch(formatsProvider);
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
                        ? formatBytes(bytes, formats)
                        : L
                              .of(context)
                              .estimatedSize(formatBytes(bytes, formats)),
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
            enabled: !deleting,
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
    final formats = ref.watch(formatsProvider);
    final percent = formats.decimal((error * 100).abs(), 1);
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

/// The delete question. True when the user confirmed.
///
/// Asked here rather than in the state class so the state keeps the delete
/// flow (pack first, row second, toasts, in-flight set) while this owns the
/// dialog.
Future<bool> confirmRegionDelete(
  BuildContext context, {
  required MapRegionRow region,
  required Formats formats,
}) async {
  final l = L.of(context);
  final go = await showDialog<bool>(
    context: context,
    builder: (context) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: AlertDialog(
          backgroundColor: C.panel,
          title: Text(
            l.deleteRegionTitle(region.name),
            style: sans(size: 16),
          ),
          content: Text(
            l.deleteRegionBody(
              formatBytes(_RegionsScreenState._size(region), formats),
            ),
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
      ),
    ),
  );
  return go ?? false;
}

/// Just the accounting row. False when the pack is already gone but the row
/// survived — the card retries exactly this.
///
/// A top-level function of its inputs rather than a state method so the state
/// class stays about the flow: it takes the ref it reads and nothing else.
Future<bool> deleteRegionRow(WidgetRef ref, MapRegionRow region) async {
  try {
    await ref.read(mapRegionRepoProvider).delete(region.id);
    return true;
  } on Object {
    return false;
  }
}
