part of 'service_detail_screen.dart';

class _Detail extends ConsumerWidget {
  const _Detail({required this.detail});

  final ServiceDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final point = detail.point;
    final formats = ref.watch(formatsProvider);
    final consensus = resolveReports(_votes(detail.reports));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Text(
          point.name,
          style: sans(size: 26, weight: FontWeight.w600, spacing: -0.5),
        ),
        const SizedBox(height: 8),
        if (freshnessLine(L.of(context), point) case final line?)
          Text(line, style: sans(size: 13, color: C.muted)),
        const SizedBox(height: 16),

        // The photo the user themselves attached, and only that. No photo from
        // any other user is ever displayed: there is no server to screen
        // images, and an unscreened image shown to a stranger is the exact
        // thing ADR 0015 forbids.
        if (_ownPhoto(detail.reports) case final path?) ...[
          _OwnPhoto(path: path, point: point),
          const SizedBox(height: 16),
        ],

        ServiceChips(point: point, formats: formats),
        const SizedBox(height: 20),

        DetailFacts(
          attributes: detail.attributes,
          point: point,
          formats: formats,
        ),

        if (consensus.disagreement) ...[
          const SizedBox(height: 16),
          DetailDisagreement(consensus: consensus, reports: detail.reports),
        ],

        const SizedBox(height: 24),
        _Actions(point: point, reports: detail.reports),

        const SizedBox(height: 24),
        _Attribution(point: point),
      ],
    );
  }

  /// The reports this device filed, as votes.
  ///
  /// Every one carries the same author id, because they are all this device.
  /// That is not a placeholder for real identity — it is what makes the
  /// per-author cap do something useful locally: forty taps from this phone
  /// cannot make a stop look unanimously anything.
  static List<Vote> _votes(List<ServiceReportRow> reports) => [
    for (final r in reports)
      Vote(authorId: 'self', verdict: r.verdict.name, at: r.occurredAt),
  ];

  static String? _ownPhoto(List<ServiceReportRow> reports) {
    for (final r in reports) {
      if (r.photoPath != null) return r.photoPath;
    }
    return null;
  }
}

class _OwnPhoto extends StatelessWidget {
  const _OwnPhoto({required this.path, required this.point});

  final String path;
  final ServicePoint point;

  /// When each path was last probed. The exists-cache outlives the files it
  /// describes (deleted outside the app, reclaimed by the OS); entries older
  /// than this are re-probed rather than trusted.
  static const _probeTtl = Duration(minutes: 5);
  static final _probedAt = <String, DateTime>{};

  @override
  Widget build(BuildContext context) {
    // Bounded: one entry per photo ever seen would grow without limit.
    if (photoExistsCache.length > 50) {
      photoExistsCache.clear();
      _probedAt.clear();
    }
    final probed = _probedAt[path];
    if (probed != null && DateTime.now().difference(probed) > _probeTtl) {
      evictPhotoExists(path);
    }
    final future = photoExistsCache.putIfAbsent(
      path,
      // ignore: avoid_slow_async_io — sync would jank main isolate
      () => File(path).exists(),
    );
    _probedAt[path] = DateTime.now();
    return FutureBuilder<bool>(
      future: future,
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        // The file is gone — deleted outside the app, or reclaimed by the
        // OS. Say so with a way back, not a silent gap.
        if (snap.data != true) {
          evictPhotoExists(path);
          return _MissingPhoto(point: point);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                File(path),
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) {
                  // A file that exists but does not decode (truncated
                  // write, OS reclaim mid-read): evict the stale `true`
                  // and show the missing UI, not a silent gap.
                  evictPhotoExists(path);
                  return _MissingPhoto(point: point);
                },
              ),
            ),
            const SizedBox(height: 6),
            Text(
              L.of(context).detailOwnPhotoNote,
              style: sans(size: 12, color: C.dim),
            ),
          ],
        );
      },
    );
  }
}

/// The file is gone or unreadable. Say so with a way back, not a silent gap.
class _MissingPhoto extends StatelessWidget {
  const _MissingPhoto({required this.point});

  final ServicePoint point;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        L.of(context).detailPhotoMissing,
        style: sans(size: 13, color: C.muted, height: 1.4),
      ),
      const SizedBox(height: 8),
      QuietButton(
        L.of(context).reportSheetTakePhoto,
        onTap: () => showReportSheet(context, point),
      ),
    ],
  );
}

class _Actions extends ConsumerStatefulWidget {
  const _Actions({required this.point, required this.reports});

  final ServicePoint point;
  final List<ServiceReportRow> reports;

  @override
  ConsumerState<_Actions> createState() => _ActionsState();
}

class _ActionsState extends ConsumerState<_Actions> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // Whether *this device* already confirmed today. Read from the reports the
    // screen already has rather than with a second query, so the button and
    // the history can never disagree. **Local** calendar day, not UTC: "today"
    // to the person holding the phone rolls over at their midnight, and the
    // UTC day re-enabled or froze the button at the wrong local moment for
    // anyone east or west of Greenwich.
    final today = DateTime.now();
    final confirmedToday = widget.reports.any((r) {
      final at = r.occurredAt.toLocal();
      return r.verdict == ReportVerdict.working &&
          at.day == today.day &&
          at.month == today.month &&
          at.year == today.year;
    });

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _Button(
                label: l.directions,
                onTap: () => _directions(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Button(
                // One tap, and it stays confirmed across a restart — a Confirm
                // that forgets itself invites the user to tap it again.
                label: confirmedToday ? l.detailConfirmed : l.detailConfirm,
                primary: !confirmedToday,
                enabled: !confirmedToday && !_busy,
                onTap: _confirm,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _Button(
          label: l.detailReportProblem,
          onTap: () => showReportSheet(context, widget.point),
        ),
      ],
    );
  }

  Future<void> _confirm() async {
    setState(() => _busy = true);
    // Captured before the write: the toast below must still speak — see
    // `showToastVia`.
    final l = L.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final direction = Directionality.of(context);
    try {
      // No network call on this path at all: a local row plus an outbox row,
      // in one transaction. It works in a tunnel and in airplane mode.
      final accepted = await ref
          .read(contributionRepoProvider)
          .confirm(widget.point.id);
      if (!mounted) return;
      showToastVia(
        messenger,
        accepted ? l.detailConfirmThanks : l.detailConfirmRateLimited,
        direction,
      );
    } on Object {
      // A write failure used to leave `_busy` true forever — Confirm was
      // permanently dead with no message and no way back.
      if (mounted) showToastVia(messenger, l.detailConfirmFailed, direction);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _directions(BuildContext context) async {
    final l = L.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final direction = Directionality.of(context);
    try {
      switch (await openDirections(widget.point)) {
        case DirectionsResult.opened:
          return;
        case DirectionsResult.cancelled:
          // The user dismissed the handoff — a no-op, not the coordinate
          // fallback. A throw from the platform launcher still falls through
          // below.
          return;
        case DirectionsResult.unavailable:
          break;
      }
    } on Object {
      // Fall through to the coordinate answer — a throw from the platform
      // launcher deserves the same fallback as an unavailable handoff.
    }
    if (context.mounted) {
      showToastVia(
        messenger,
        l.noMapsApp(coordinateFor(widget.point)),
        direction,
      );
    }
  }
}

/// The stream failed. Distinct from [_Missing]: the stop may well be on this
/// phone, the read just did not complete.
class _LoadFailed extends StatelessWidget {
  const _LoadFailed();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            L.of(context).detailLoadFailedTitle,
            style: sans(size: 18, weight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            L.of(context).detailLoadFailedBody,
            style: sans(size: 14, color: C.muted, height: 1.5),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

/// Where this stop's facts came from. ODbL requires the credit to reach the
/// user, not just the repository, so it is on the screen and not in a licence
/// file nobody opens.
class _Attribution extends StatelessWidget {
  const _Attribution({required this.point});

  final ServicePoint point;

  @override
  Widget build(BuildContext context) => Text(
    L.of(context).detailAttribution,
    style: sans(size: 11, color: C.dim, height: 1.4),
  );
}

class _Missing extends StatelessWidget {
  const _Missing({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            L.of(context).detailMissingTitle,
            style: sans(size: 18, weight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            L.of(context).detailMissingBody,
            style: sans(size: 14, color: C.muted, height: 1.5),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.onTap,
    this.primary = false,
    this.enabled = true,
  });

  final String label;
  final bool primary;
  final bool enabled;
  final VoidCallback onTap;

  @override
  // Pressable, not a bare GestureDetector: focus ring, keyboard activation
  // and press feedback — the defect the sibling comments say was fixed
  // everywhere else.
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    enabled: enabled,
    label: label,
    child: Container(
      height: 48,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: primary && enabled ? C.accent : C.sunken,
        border: Border.all(color: primary && enabled ? C.accent : C.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: sans(
          size: 14,
          weight: FontWeight.w600,
          color: !enabled
              ? C.dim
              : primary
              ? C.bg
              : C.text,
        ),
      ),
    ),
  );
}
