import ActivityKit
import SwiftUI
import WidgetKit

/// P19 · the Live Activity and the Dynamic Island.
///
/// Only ever running when the binding resource is inside
/// `kLiveActivityWithin` — twelve hours. That decision is made in Dart
/// (`shouldRunLiveActivity`) and this file never second-guesses it: an activity
/// the app did not start is an activity nobody can end.
///
/// The rule this rendering follows is the same one the notifications follow:
/// name the number and the constraint, never manufacture urgency. There is no
/// red, no countdown ticking toward zero, no exclamation mark. "Grey tank full
/// in 6h" is alarming enough on its own if you are in a car park in Périgueux.
@available(iOS 16.1, *)
struct VanteraLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: VanteraActivityAttributes.self) { context in
      // The Lock Screen / banner presentation.
      HStack(spacing: 14) {
        RoundedRectangle(cornerRadius: 3)
          .fill(V.resource(context.state.bindingKey))
          .frame(width: 8, height: 34)
        VStack(alignment: .leading, spacing: 3) {
          Text(context.state.hero)
            .font(V.mono(26))
            .foregroundColor(V.accent)
          Text(context.state.bindingLine)
            .font(V.sans(12))
            .foregroundColor(V.muted)
        }
        Spacer()
        Text(staleNote(context.state))
          .font(V.mono(9))
          .foregroundColor(V.dim)
      }
      .padding(16)
      .activityBackgroundTint(V.bg)
      .activitySystemActionForegroundColor(V.accent)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Text(context.state.hero)
            .font(V.mono(22))
            .foregroundColor(V.accent)
        }
        DynamicIslandExpandedRegion(.trailing) {
          Text(staleNote(context.state))
            .font(V.mono(9))
            .foregroundColor(V.dim)
        }
        DynamicIslandExpandedRegion(.bottom) {
          Text(context.state.bindingLine)
            .font(V.sans(12))
            .foregroundColor(V.muted)
        }
      } compactLeading: {
        Circle()
          .fill(V.resource(context.state.bindingKey))
          .frame(width: 8, height: 8)
      } compactTrailing: {
        Text(context.state.hero)
          .font(V.mono(12))
          .foregroundColor(V.accent)
      } minimal: {
        Circle()
          .fill(V.resource(context.state.bindingKey))
      }
      .widgetURL(Deeplink.url("/home"))
    }
  }

  /// Empty while the number is fresh, an age once it is not.
  ///
  /// A Live Activity outlives the app's ability to update it — the process is
  /// suspended, the phone is in a valley — and an hours-old "6h remaining" on
  /// a Lock Screen is worse than no activity at all. This is the smallest
  /// honest hedge that fits.
  private func staleNote(_ state: VanteraActivityAttributes.ContentState) -> String {
    let updated = Date(timeIntervalSince1970: Double(state.updatedAt) / 1000)
    let age = Date().timeIntervalSince(updated)
    return age > 60 * 60 ? ageLabel(age) : ""
  }
}
