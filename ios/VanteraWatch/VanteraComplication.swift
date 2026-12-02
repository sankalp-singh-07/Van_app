import SwiftUI
import WidgetKit

/// P20 · the watch complication.
///
/// The same four accessory families the Lock Screen widget already renders,
/// against the same decoded snapshot — so the number on the wrist, the number
/// on the Lock Screen and the number in the app are one value formatted once,
/// on the phone, in Dart.
///
/// Timeline policy matches the phone widget's, and for the same reason: the
/// data arrives by push (`WCSession`, then `WidgetCenter.reloadAllTimelines`),
/// so a periodic refresh would be the complication competing with its own
/// source for the watch's very small budget. The one scheduled entry is the
/// moment the number becomes old enough to have to say so.

struct WatchProvider: TimelineProvider {
  func placeholder(in context: Context) -> SurfaceEntry {
    SurfaceEntry(date: Date(), snapshot: .empty)
  }

  func getSnapshot(in context: Context, completion: @escaping (SurfaceEntry) -> Void) {
    completion(SurfaceEntry(date: Date(), snapshot: WatchStore.load()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<SurfaceEntry>) -> Void) {
    let now = Date()
    let snapshot = WatchStore.load()
    var entries = [SurfaceEntry(date: now, snapshot: snapshot)]
    let staleAt = snapshot.updated.addingTimeInterval(Double(snapshot.staleAfter) / 1000)
    if staleAt > now {
      entries.append(SurfaceEntry(date: staleAt, snapshot: snapshot))
    }
    completion(Timeline(entries: entries, policy: .never))
  }
}

struct WatchComplicationView: View {
  @Environment(\.widgetFamily) var family
  let entry: SurfaceEntry

  private var days: String { entry.snapshot.hours.map { "\($0 / 24)d" } ?? "—" }

  var body: some View {
    switch family {
    case .accessoryCorner, .accessoryCircular:
      ZStack {
        Ring(
          fraction: Double(entry.snapshot.hours ?? 0) / (7 * 24),
          color: .primary,
          lineWidth: 4
        )
        Text(days).font(V.mono(13, weight: .semibold))
      }
      .widgetAccentable()
    case .accessoryRectangular:
      VStack(alignment: .leading, spacing: 1) {
        Text(entry.snapshot.hero).font(V.mono(18))
        Text(entry.snapshot.bindingLine).font(V.sans(11))
        if entry.snapshot.isStale(at: entry.date) {
          Text(ageLabel(entry.date.timeIntervalSince(entry.snapshot.updated)))
            .font(V.mono(9))
            .foregroundColor(V.dim)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    default:
      InlineView(entry: entry)
    }
  }
}

@main
struct VanteraComplication: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "VanteraComplication", provider: WatchProvider()) { entry in
      WatchComplicationView(entry: entry)
        .surfaceBackground()
    }
    .configurationDisplayName("Autonomy")
    .description("Days remaining, and what runs out first.")
    .supportedFamilies([
      .accessoryCircular,
      .accessoryCorner,
      .accessoryInline,
      .accessoryRectangular,
    ])
  }
}
