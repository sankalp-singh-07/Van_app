/// The two pieces a what-if is made of: the number that tracks a draft, and a
/// labelled slider that moves one.
///
/// Extracted from `build_tab.dart` when the what-if gained a second home
/// before the paywall (`TuneScreen`). The comment in `build_tab.dart` about
/// never writing a second formula applies just as much to the presentation:
/// two screens that must agree about what a delta looks like will eventually
/// disagree, and the one that is wrong will be the one on the purchase path.
library;

import 'package:flutter/material.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../l10n/app_localizations.dart';

/// The live number above the sliders. [dirty] is what turns "AUTONOMY" into
/// "WOULD BE" — the label is the only thing that says whether the figure is
/// the user's build or a hypothetical.
class WhatIfHeader extends StatelessWidget {
  const WhatIfHeader({
    required this.autonomy,
    required this.deltaHours,
    required this.dirty,
    required this.formats,
    super.key,
  });

  final Autonomy autonomy;
  final int deltaHours;
  final bool dirty;
  final Formats formats;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          dirty ? L.of(context).whatIfWouldBe : L.of(context).autonomyEyebrow,
          style: mono(size: 11, spacing: 3),
        ),
        const SizedBox(height: 4),
        // A `Wrap`, not a `Row`. "6d 4h" beside "+2d 10h" fits side by side at
        // every ordinary text size and at none of the accessibility ones — a
        // 44pt figure scaled by 2 is already most of the panel, and a Row
        // clips the delta, which is the half that says the slider did
        // anything. Wrapping costs nothing when it fits.
        Wrap(
          spacing: 10,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            CountUpHours(
              hours: autonomy.totalHours,
              formats: formats,
              size: 44,
            ),
            if (dirty && deltaHours != 0)
              Text(
                '${deltaHours > 0 ? '+' : '−'}'
                '${formats.duration(deltaHours.abs())}',
                style: monoTabular(
                  size: 15,
                  color: deltaHours > 0 ? C.ok : C.lpg,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        // A slider that visibly moves while the number does not is the single
        // most common way this screen gets read as broken — and it is the
        // model's whole thesis, not a fault: only the binding resource can
        // change the total. Saying so out loud is the difference between "this
        // app is buggy" and "oh — it's the water, not the battery".
        if (dirty && deltaHours == 0)
          Text(
            L.of(context).whatIfNoChange(autonomy.binding.label),
            style: sans(size: 13, color: C.lpg, height: 1.4),
          )
        else
          Text(
            L
                .of(context)
                .whatIfLimit(
                  autonomy.binding.label,
                  autonomy.binding.daysLabel,
                ),
            style: sans(size: 13, color: C.muted),
          ),
      ],
    ),
  );
}

class WhatIfSlider extends StatelessWidget {
  const WhatIfSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.display,
    required this.onChanged,
    super.key,
  });

  final String label;
  final int value, min, max, step;
  final String display;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: sans(size: 14),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                display,
                style: monoTabular(size: 14),
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        TankSlider(
          value: value,
          min: min,
          max: max,
          step: step,
          semanticLabel: label,
          semanticValue: display,
          onChanged: onChanged,
        ),
      ],
    ),
  );
}
