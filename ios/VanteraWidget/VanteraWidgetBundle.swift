import SwiftUI
import WidgetKit

/// The extension's entry point. One bundle, three things: the home screen and
/// Lock Screen widget, the Live Activity, and — on watchOS builds of the same
/// target — the complication, which is the same accessory families the phone
/// already renders.
@main
struct VanteraWidgetBundle: WidgetBundle {
  var body: some Widget {
    VanteraAutonomyWidget()
    // Guarded rather than raising the extension's deployment target: the home
    // screen widget is the feature, and it should not stop shipping to iOS 16.0
    // because ActivityKit needs 16.1.
    if #available(iOS 16.1, *) {
      VanteraLiveActivity()
    }
  }
}
