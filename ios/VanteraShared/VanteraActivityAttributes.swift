import ActivityKit
import Foundation

/// P19 · the Live Activity's shape, compiled into **both** targets.
///
/// The app starts and updates the activity; the widget extension renders it.
/// ActivityKit matches them by type, so this file has to be a member of the
/// Runner target and the VanteraWidget target — not imported by one from the
/// other. See `docs/qa/ios-widget-setup.md`.
///
/// The content state is deliberately the smallest thing that renders: a Live
/// Activity is on the Lock Screen of a phone that is probably asleep next to
/// the tank it is about, and every field here costs a push to change.
struct VanteraActivityAttributes: ActivityAttributes {
  public struct ContentState: Codable, Hashable {
    /// "6h 20m" — already formatted, by the same `Formats` as everything else.
    let hero: String

    /// "grey binds".
    let bindingLine: String

    /// water | grey | power | propane, for the tint.
    let bindingKey: String

    /// Epoch millis. The Dynamic Island's compact leading view has room for
    /// nothing else, so this is what makes a frozen activity detectable.
    let updatedAt: Int64
  }

  /// Fixed for the life of the activity. Nothing van-specific: the attributes
  /// are visible in a crash log and in the activity's own diagnostics, and the
  /// state is where anything that changes belongs.
  let title: String
}
