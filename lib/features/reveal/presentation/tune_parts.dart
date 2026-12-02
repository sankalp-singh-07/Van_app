// The tune screen's chrome, explainer and sliders, split out of
// `tune_screen.dart` for size. A `part` rather than a library because all of
// it is private to this screen.
part of 'tune_screen.dart';

/// The back chevron, pinned above the scrolling number.
class _TuneBackButton extends StatelessWidget {
  const _TuneBackButton({required this.label, required this.onBack});

  final String label;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      // 48 via Pressable; arrow_back flips in RTL.
      child: Pressable(
        onTap: onBack,
        label: label,
        focusRadius: 12,
        child: const Padding(
          padding: EdgeInsets.all(14),
          child: Icon(Icons.arrow_back, size: 20, color: C.muted),
        ),
      ),
    );
  }
}

/// The title and the live number the sliders below are moving.
class _TuneHeader extends StatelessWidget {
  const _TuneHeader({
    required this.autonomy,
    required this.deltaHours,
    required this.dirty,
    required this.formats,
    required this.title,
    required this.subtitle,
  });

  final Autonomy autonomy;
  final int deltaHours;
  final bool dirty;
  final Formats formats;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: sans(size: 24, weight: FontWeight.w600, spacing: -0.5),
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: sans(size: 13, color: C.muted)),
        const SizedBox(height: 14),
        WhatIfHeader(
          autonomy: autonomy,
          deltaHours: deltaHours,
          dirty: dirty,
          formats: formats,
        ),
      ],
    );
  }
}

/// The two exits, pinned under the sliders.
class _TuneActions extends StatelessWidget {
  const _TuneActions({
    required this.keepLabel,
    required this.howLabel,
    required this.onPaywall,
    required this.onExplain,
  });

  final String keepLabel;
  final String howLabel;
  final VoidCallback onPaywall;
  final VoidCallback onExplain;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccentButton(keepLabel, onTap: onPaywall),
          QuietButton(howLabel, onTap: onExplain),
        ],
      ),
    );
  }
}

/// **Why the button under this leads to a price.**
///
/// This screen used to end with sliders and then, with nothing in between,
/// "Start my free trial". The user had just been shown what changes their
/// consumption — an interesting fact about a van they might build — and was
/// handed a pricing page that never said what the money was for, what stops
/// working without it, or what they would gain. The offer answered a question
/// nobody had been asked.
///
/// So: the promise first (today's number is a snapshot; a subscription is what
/// keeps it true), then three things that are true the moment it starts. Every
/// string here is the paywall's own — `paywallPromise` and the top three of
/// `_Benefits` — deliberately, so the argument the user agreed to on this
/// screen is word-for-word the one waiting on the next.
///
/// Titles only, no bodies. This is the bridge, not the sales page; a full
/// five-row list here would be the paywall rendered twice.
class _WhatThisBuys extends StatelessWidget {
  const _WhatThisBuys();

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.benefitsEyebrow, style: mono(size: 11, spacing: 3)),
          const SizedBox(height: 10),
          Text(
            l.paywallPromise,
            style: sans(size: 14, color: C.muted, height: 1.45),
          ),
          const SizedBox(height: 12),
          for (final t in [
            l.benefitLiveTitle,
            l.benefitPlanTitle,
            l.benefitWaterTitle,
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '—',
                    style: sans(size: 13, color: C.accent, height: 1.5),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t,
                      style: sans(size: 14, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Three sliders, not the build tab's five.
///
/// The binding resource first, because it is the only one that can move the
/// number at all right now, then battery and solar — which is what the user
/// almost certainly *thought* was the constraint before the reveal told them
/// otherwise. Watching those two do nothing is the product thesis landing.
///
/// A set, so a power-bound van gets battery, solar and the next candidate
/// rather than the battery slider twice — and the tail is long enough that
/// three always survive the dedup.
List<String> _sliderKeys(String binding) =>
    {binding, 'power', 'solar', 'grey', 'water'}.take(3).toList();

Widget _sliderFor(
  String key, {
  required VanState draft,
  required Formats formats,
  required void Function(String, String, VanState Function(VanState)) edit,
  required L l,
}) => switch (key) {
  'water' => WhatIfSlider(
    label: l.tuneFreshWater,
    value: draft.freshLitres,
    min: 20,
    max: 400,
    step: 5,
    display: formats.measure(draft.freshWater),
    onChanged: (v) => edit(
      l.tuneFreshWater,
      formats.measure(Measure.litres(v.toDouble())),
      (s) => s.copyWith(freshLitres: v),
    ),
  ),
  'grey' => WhatIfSlider(
    label: l.tuneGreyWater,
    value: draft.greyLitres,
    min: 0,
    max: 200,
    step: 5,
    display: formats.measure(draft.greyWater),
    onChanged: (v) => edit(
      l.tuneGreyTank,
      formats.measure(Measure.litres(v.toDouble())),
      (s) => s.copyWith(greyLitres: v),
    ),
  ),
  'propane' => WhatIfSlider(
    label: l.tunePropaneBottles,
    value: draft.bottles,
    min: 0,
    max: 4,
    step: 1,
    display: formats.measure(draft.propane),
    onChanged: (v) => edit(
      l.propane,
      formats.measure(Measure.kilograms((v * draft.bottleKg).toDouble())),
      (s) => s.copyWith(bottles: v),
    ),
  ),
  'solar' => WhatIfSlider(
    label: l.tuneSolar,
    value: draft.solarW,
    min: 0,
    max: 1200,
    step: 25,
    display: l.tuneWatts(formats.integer(draft.solarW)),
    onChanged: (v) => edit(
      l.tuneSolar,
      l.tuneWatts(formats.integer(v)),
      (s) => s.copyWith(solarW: v),
    ),
  ),
  _ => WhatIfSlider(
    label: l.tuneBattery,
    value: draft.batteryAh,
    min: 50,
    max: 800,
    step: 10,
    display: l.tuneAmpHours(formats.integer(draft.batteryAh)),
    onChanged: (v) => edit(
      l.tuneBattery,
      l.tuneAmpHours(formats.integer(v)),
      (s) => s.copyWith(batteryAh: v),
    ),
  ),
};
