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

import 'package:share_plus/share_plus.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../l10n/app_localizations.dart';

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
  if (snapshot.state == SurfaceState.empty) {
    return l.shareEmpty;
  }
  final setup = [
    l.shareFresh(formats.measure(Measure.litres(van.freshLitres.toDouble()))),
    if (van.greyType != 'none')
      l.shareGrey(formats.measure(Measure.litres(van.greyLitres.toDouble()))),
    '${formats.integer(van.batteryAh)} Ah ${van.chem == 'lifepo4' ? 'LiFePO₄' : van.chem}',
    l.shareSolar(formats.integer(van.solarW)),
  ].join(' · ');

  return '${snapshot.sentence}\n$setup';
}

Future<void> shareSnapshot({
  required SurfaceSnapshot snapshot,
  required VanState van,
  required Formats formats,
  required L l,
}) => SharePlus.instance.share(
  ShareParams(
    text: shareText(snapshot: snapshot, van: van, formats: formats, l: l),
  ),
);
// x
