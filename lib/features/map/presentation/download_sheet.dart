import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../paywall/presentation/pro_gate.dart';
import '../bundle_source.dart';
import '../region_download.dart';
import 'regions_screen.dart' show formatBytes;

part 'download_sheet_parts.dart';

/// G1 · downloading the area you are looking at.
///
/// [RegionDownloader] and its estimate, its interrupted-row handling and its
/// three-part progress were all fully implemented and fully tested, and
/// **nothing in the app called them**. Two screens' empty states told the user
/// to "download a region from the map"; the map had no such control. This is
/// that control.
///
/// The shape follows the promise the downloader already makes: say what it will
/// cost *before* spending it, show one bar across all three parts, and make
/// cancel real — backing out cancels the stream, which deletes the native pack
/// rather than leaving it running.
/// The map's offline-pack sheet, hard-gated like the log sheet.
///
/// Re-entry with `from: 'regions'` (the regions `ProGate` tag): a locked
/// attempt re-shows the offer instead of the sheet.
Future<void> openRegionDownloadSheet(
  BuildContext context,
  WidgetRef ref, {
  required BBox box,
}) async {
  if (!requirePro(context, ref, from: 'regions')) return;
  return showModalBottomSheet<void>(
    context: context,
    // A bottom sheet is full-bleed by definition, and `Readable` no longer sits
    // above the navigator to catch it — see the note on `_route`. Without this
    // the sheet spans a whole iPad.
    constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
    backgroundColor: C.panel,
    isScrollControlled: true,
    // Not dismissible by tap-away or drag while a download is running: the
    // gesture that means "cancel this 400 MB download" should not be the same one
    // that means "I was done reading". The sheet closes on its own buttons.
    isDismissible: false,
    enableDrag: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      side: BorderSide(color: C.borderLit),
    ),
    builder: (context) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: _DownloadSheet(box: box),
    ),
  );
}

/// A name a user can tell apart from the four other regions they downloaded.
///
/// Coordinates rather than a place name: reverse geocoding is a network call,
/// a dependency and a privacy question (P15 sends no position anywhere), and
/// the row this labels is next to a size and a stop count that do the real
/// identifying work.
String regionName(BBox box) {
  final lat = (box.minLat + box.maxLat) / 2;
  final lon = (box.minLon + box.maxLon) / 2;
  final ns = lat >= 0 ? 'N' : 'S';
  final ew = lon >= 0 ? 'E' : 'W';
  return '${lat.abs().toStringAsFixed(2)}°$ns '
      '${lon.abs().toStringAsFixed(2)}°$ew';
}

enum _Phase { estimating, ready, running, done, failed }

class _DownloadSheet extends ConsumerStatefulWidget {
  const _DownloadSheet({required this.box});

  final BBox box;

  @override
  ConsumerState<_DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends ConsumerState<_DownloadSheet> {
  /// Above this the box is continent-sized (z5–z14 tiles quadruple per zoom).
  static const maxDownloadBytes = 2 * 1024 * 1024 * 1024;

  _Phase _phase = _Phase.estimating;
  StreamSubscription<RegionProgress>? _sub;

  /// The controller behind the running download, kept so [dispose] can stop
  /// the *stages*, not just the reporting — cancelling the stream alone left
  /// the points fetch and forecast warm-up running after the sheet was gone.
  RegionDownloader? _downloader;

  int _estimatedBytes = 0;

  /// Stops the estimate covers, from [ServiceBundleSource.countIn] — usually
  /// the local count, i.e. 0 before a first download. Shown explicitly as an
  /// estimate rather than folded into a size that pretends certainty.
  int _estimatedStops = 0;

  /// Stops actually written by the download, from [RegionProgress.stops] —
  /// never the pre-download local count, which read "0 stops" on completion.
  int _written = 0;
  double _fraction = 0;
  int _bytes = 0;
  RegionStage _stage = RegionStage.tiles;
  String? _error;

  /// The estimate covers a continent-sized viewport, not a day's driving.
  bool get _tooBig => _estimatedBytes > maxDownloadBytes;

  @override
  void initState() {
    super.initState();
    unawaited(_estimate());
  }

  @override
  void dispose() {
    // The two lines that make cancel real everywhere — closing the sheet by
    // any route reaches this. Cancelling the subscription runs the tiles'
    // `onCancel`, which deletes the native pack; `cancel()` on the controller
    // stops the later stages at their next boundary.
    _downloader?.cancel();
    unawaited(_sub?.cancel());
    super.dispose();
  }

  Future<void> _estimate() async {
    try {
      final stops = await ref
          .read(serviceBundleSourceProvider)
          .countIn(widget.box);
      final e = ref
          .read(mapRegionRepoProvider)
          .estimate(widget.box, pointCount: stops);
      if (!mounted) return;
      setState(() {
        _estimatedBytes = e.total;
        _estimatedStops = stops;
        _phase = _Phase.ready;
      });
    } catch (e) {
      if (!mounted) return;
      // An estimate that cannot be produced is still a question the user can
      // answer — it just cannot be answered with a number, so the sheet says so
      // rather than showing a spinner that never resolves.
      setState(() {
        _error = '$e';
        _phase = _Phase.failed;
      });
    }
  }

  void _start() {
    setState(() => _phase = _Phase.running);
    final downloader = ref.read(regionDownloaderProvider);
    _downloader = downloader;
    _sub = downloader
        .download(name: regionName(widget.box), box: widget.box)
        .listen(
          (p) {
            if (!mounted) return;
            setState(() {
              _fraction = p.fraction;
              _bytes = p.bytes;
              _stage = p.stage;
              if (p.stops != null) _written = p.stops!;
              if (p.isFailed) {
                _error = p.error;
                _phase = _Phase.failed;
              } else if (p.isDone) {
                _phase = _Phase.done;
              }
            });
          },
          onError: (Object e) {
            if (!mounted) return;
            setState(() {
              _error = '$e';
              _phase = _Phase.failed;
            });
          },
        );
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return PopScope(
      canPop: _phase != _Phase.running,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _phase != _Phase.running) return;
        if (await confirmDownloadCancel(context) && mounted) _close();
      },
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.downloadAreaTitle,
                  style: sans(size: 19, weight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  regionName(widget.box),
                  style: mono(size: 12, color: C.dim, spacing: 1),
                ),
                const SizedBox(height: 16),
                ..._body(l),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _retry() {
    _downloader?.cancel();
    unawaited(_sub?.cancel());
    _sub = null;
    setState(() {
      _error = null;
      _fraction = 0;
      _bytes = 0;
      _phase = _Phase.estimating;
    });
    unawaited(_estimate());
  }

  void _close() => Navigator.of(context).pop();
}

/// What each phase renders. Split out of the state class for the same reason
/// `log_sheet.dart` splits its commit path out: the part with the async
/// consequences and the part that draws are two different reads.
extension _DownloadSheetBody on _DownloadSheetState {
  List<Widget> _body(L l) => switch (_phase) {
    _Phase.estimating => [
      Text(l.downloadEstimating, style: sans(size: 14, color: C.muted)),
      const SizedBox(height: 20),
      const Center(child: CircularProgressIndicator(color: C.accent)),
      const SizedBox(height: 20),
      QuietButton(l.cancel, onTap: _close),
    ],
    _Phase.ready => [
      Text(
        l.downloadSize(formatBytes(_estimatedBytes, ref.read(formatsProvider))),
        style: sans(size: 14, color: C.muted, height: 1.5),
      ),
      const SizedBox(height: 4),
      // Explicit "tiles + ~N stops (est.)" copy: countIn reads the local
      // table, so before a first download N is 0 and the size above is
      // tiles-only. Naming the stops estimate keeps a 0 from reading as
      // "this area has no stops". No backend change — see bundle_source.
      // (Plain English: l10n is owned outside this stream.)
      Text(
        'Tiles + ~$_estimatedStops stops (est.).',
        style: sans(size: 13, color: C.dim, height: 1.5),
      ),
      // The promise `bundle_source.dart` makes: a build with no point source
      // says so here, rather than reporting a successful download of nothing.
      if (!hasBundleSource) ...[
        const SizedBox(height: 8),
        Text(
          l.downloadNoPointSource,
          style: sans(size: 13, color: C.dim, height: 1.5),
        ),
      ],
      const SizedBox(height: 8),
      Text(
        l.downloadKeepOpen,
        style: sans(size: 13, color: C.dim, height: 1.5),
      ),
      // Oversize guard: never silently swap the area — the user zooms and
      // taps again.
      if (_tooBig) ...[
        const SizedBox(height: 8),
        Text(
          // ponytail: plain English until the l10n key lands (l10n owned by another stream).
          'This area is too large to download. Zoom in to a smaller area, then try again.',
          style: sans(size: 13, color: C.dim, height: 1.5),
        ),
      ],
      const SizedBox(height: 20),
      AccentButton(l.downloadStart, enabled: !_tooBig, onTap: _start),
      QuietButton(l.cancel, onTap: _close),
    ],
    _Phase.running => [
      Text(_stageLabel(l), style: sans(size: 14, color: C.muted)),
      const SizedBox(height: 12),
      _Bar(fraction: _fraction),
      const SizedBox(height: 8),
      Text(
        // The measured byte count, not the estimate. Watching the two disagree
        // is the whole reason both are recorded.
        l.downloadProgress(
          formatBytes(_bytes, ref.read(formatsProvider)),
          (_fraction * 100).round(),
        ),
        style: monoTabular(size: 12, color: C.dim),
      ),
      const SizedBox(height: 20),
      // `_close` disposes the sheet, which cancels the stream, which deletes
      // the pack. There is nothing else to do here.
      QuietButton(l.downloadCancel, onTap: _close),
    ],
    _Phase.done => [
      Text(
        l.downloadDone(
          formatBytes(_bytes, ref.read(formatsProvider)),
          _written,
        ),
        style: sans(size: 14, color: C.muted, height: 1.5),
      ),
      const SizedBox(height: 20),
      AccentButton(l.done, onTap: _close),
    ],
    _Phase.failed => [
      Text(
        l.downloadFailed,
        style: sans(size: 14, color: C.muted, height: 1.5),
      ),
      if (_error != null) ...[
        const SizedBox(height: 8),
        Text(
          _error!,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: mono(size: 11, color: C.dim),
        ),
      ],
      const SizedBox(height: 20),
      AccentButton(l.retry, onTap: _retry),
      QuietButton(l.close, onTap: _close),
    ],
  };

  String _stageLabel(L l) => switch (_stage) {
    RegionStage.tiles => l.downloadStageTiles,
    RegionStage.points => l.downloadStagePoints,
    RegionStage.forecast => l.downloadStageForecast,
    RegionStage.done => l.downloadStageDone,
  };
}

/// One bar across all three stages. See [RegionDownloader.tileFraction] for why
/// it does not reset between them.
class _Bar extends StatelessWidget {
  const _Bar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(999),
    child: LinearProgressIndicator(
      value: fraction.clamp(0.0, 1.0),
      minHeight: 6,
      backgroundColor: C.sunken,
      valueColor: const AlwaysStoppedAnimation(C.accent),
    ),
  );
}
