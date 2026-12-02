/// P20 · share your setup, or your number.
///
/// Text only, and text built from the same [SurfaceSnapshot] every other
/// surface renders — so what a user pastes into a forum is the number their
/// widget showed, not a second formatting of it.
///
/// No image, no card, no watermark. The thing worth sharing here is a claim
/// about a van that somebody else can check against their own; a rendered
/// graphic is a marketing asset pretending to be one.
library;

import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_bridges.dart';

/// **What the iPad share popover points at.**
///
/// On iPhone the share sheet slides up from the bottom and this is ignored.
/// On iPad it is a popover, and a popover has to be anchored to something:
/// UIKit needs a source rect in screen coordinates or it has nothing to draw
/// an arrow from. share_plus falls back to the middle of the window, which
/// does not crash but produces a sheet that appears to have come from nowhere.
///
/// Pass the most local context available — the card, the sheet, the button —
/// since the rect it resolves to is what the arrow will point at.
///
/// Null when the context has no laid-out box, which is the state a widget is
/// in if it was disposed while an `await` before the share was in flight. Null
/// is exactly what share_plus wants for "anchor it yourself".
Rect? shareOrigin(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  if (box == null || !box.attached) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// "3d 02h. grey binds." plus the setup that produced it.
///
/// The setup line is the part that makes the number useful to a stranger: a
/// figure with no rig behind it is not comparable to anything, and the first
/// reply to every one of those posts asks for it.
///
/// [l] is passed in because the copy is the user's, in the user's language —
/// the caller is a screen and has a context; this file does not.
String shareText({
  required SurfaceSnapshot snapshot,
  required VanState van,
  required Formats formats,
  required L l,
}) {
  if (snapshot.state == SurfaceState.empty || van.rig == null) {
    return l.shareEmpty;
  }
  final chem = van.chem == 'lifepo4' ? 'LiFePO₄' : van.chem;
  final setup = localizedJoin(l, [
    l.shareFresh(formats.measure(Measure.litres(van.freshLitres.toDouble()))),
    if (van.greyType != 'none')
      l.shareGrey(formats.measure(Measure.litres(van.greyLitres.toDouble()))),
    '${l.shareBattery(formats.integer(van.batteryAh))} ${l.batteryChemName(chem)}',
    l.shareSolar(formats.integer(van.solarW)),
  ]);

  return '${snapshot.sentence}\n$setup';
}

Future<void> shareSnapshot({
  required BuildContext context,
  required SurfaceSnapshot snapshot,
  required VanState van,
  required Formats formats,
  required L l,
}) => SharePlus.instance.share(
  ShareParams(
    text: shareText(snapshot: snapshot, van: van, formats: formats, l: l),
    sharePositionOrigin: shareOrigin(context),
  ),
);
