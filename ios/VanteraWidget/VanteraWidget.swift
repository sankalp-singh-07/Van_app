import SwiftUI
import WidgetKit

/// P19 · H1. The number lives outside the app.
///
/// Small, medium, and the two Lock Screen accessories, off one payload. The
/// timeline is deliberately dumb: one entry, valid until the app pushes a new
/// one. The app pushes on every model change (`SurfaceSync`), so there is
/// nothing for the widget to interpolate and no reason to spend refresh budget
/// predicting a number that is about to be handed to it anyway.
///
/// The one exception is staleness. If the app stops pushing — no launches, an
/// uninstalled account, a phone in a valley for two days — the number on the
/// home screen has to start saying how old it is without anybody telling it to.
/// That is the second timeline entry, and it is the only thing this file
/// schedules.

struct SurfaceEntry: TimelineEntry {
  let date: Date
  let snapshot: SurfaceSnapshot
}

struct VanteraProvider: TimelineProvider {
  func placeholder(in context: Context) -> SurfaceEntry {
    SurfaceEntry(date: Date(), snapshot: .empty)
  }

  func getSnapshot(in context: Context, completion: @escaping (SurfaceEntry) -> Void) {
    completion(SurfaceEntry(date: Date(), snapshot: SurfaceSnapshot.load()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<SurfaceEntry>) -> Void) {
    let now = Date()
    let snapshot = SurfaceSnapshot.load()

    // Now, and the moment this number becomes old enough to have to admit it.
    // Two entries, then `.never`: the app owns every other refresh, so asking
    // for a periodic reload would be the widget competing with its own source
    // for the OS budget.
    var entries = [SurfaceEntry(date: now, snapshot: snapshot)]
    let staleAt = snapshot.updated.addingTimeInterval(Double(snapshot.staleAfter) / 1000)
    if staleAt > now {
      entries.append(SurfaceEntry(date: staleAt, snapshot: snapshot))
    }
    completion(Timeline(entries: entries, policy: .never))
  }
}

// MARK: - Pieces

/// The 270° gauge from the design board: a track from 135°, and the filled arc
/// over it.
struct Ring: View {
  let fraction: Double
  let color: Color
  var lineWidth: CGFloat = 3.5

  private let sweep = 0.75

  var body: some View {
    ZStack {
      Circle()
        .trim(from: 0, to: sweep)
        .stroke(V.track, style: StrokeStyle(lineWidth: lineWidth))
      Circle()
        .trim(from: 0, to: sweep * max(0, min(fraction, 1)))
        .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
    }
    .rotationEffect(.degrees(135))
  }
}

struct MiniGauge: View {
  let gauge: SurfaceGauge

  var body: some View {
    VStack(spacing: 3) {
      Ring(fraction: gauge.fraction, color: V.resource(gauge.key))
        .frame(width: 34, height: 34)
      Text(gauge.tag)
        .font(V.mono(8))
        .tracking(1)
        .foregroundColor(V.resource(gauge.key))
    }
  }
}

struct SectionLabel: View {
  let text: String

  init(_ text: String) { self.text = text }

  var body: some View {
    Text(text)
      .font(V.mono(9))
      .tracking(2)
      .foregroundColor(V.dim)
  }
}

/// The hero, plus whatever qualification the state requires.
///
/// This is where "never a stale number without a timestamp" is actually
/// enforced for the home screen sizes. `footnote` is nil in exactly one case —
/// a measured number inside its freshness window — and that is the only case
/// where the hero has nothing to qualify.
struct Hero: View {
  let snapshot: SurfaceSnapshot
  let size: CGFloat
  let now: Date

  private var locked: Bool { snapshot.state == .locked }

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(snapshot.hero)
        .font(V.mono(size))
        .tracking(-size * 0.03)
        .foregroundColor(snapshot.state == .empty ? V.muted : V.accent)
        .opacity(locked ? 0.4 : 1)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
      if let note = footnote {
        Text(note)
          .font(V.mono(9))
          .foregroundColor(V.dim)
          .lineLimit(1)
      }
    }
  }

  /// The qualification, in priority order. Locked first, because a hero
  /// showing an em dash needs saying why more than anything else does. Then
  /// staleness. Then "est.", which is the same word the dashboard uses for the
  /// same state.
  ///
  /// It used to read "frozen · 2d ago", which described the soft lock: the
  /// number was still there and merely out of date. ADR 0024 withholds it, so
  /// there is no age to quote — quoting one would imply a number behind it.
  private var footnote: String? {
    if locked { return String(localized: "widget.subscriptionEnded", defaultValue: "subscription ended") }
    if snapshot.isStale(at: now) { return ageLabel(now.timeIntervalSince(snapshot.updated)) }
    if snapshot.state == .estimated { return String(localized: "widget.estimated", defaultValue: "est.") }
    return nil
  }
}

struct BindingLine: View {
  let snapshot: SurfaceSnapshot

  var body: some View {
    HStack(spacing: 6) {
      if snapshot.state != .empty {
        RoundedRectangle(cornerRadius: 2)
          .fill(V.resource(snapshot.bindingKey))
          .frame(width: 7, height: 7)
      }
      Text(snapshot.bindingLine)
        .font(V.sans(11))
        .foregroundColor(V.muted)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
  }
}

// MARK: - Sizes

struct SmallView: View {
  let entry: SurfaceEntry

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      SectionLabel(String(localized: "widget.autonomy", defaultValue: "AUTONOMY"))
      Spacer(minLength: 4)
      Hero(snapshot: entry.snapshot, size: 38, now: entry.date)
      Spacer(minLength: 4)
      BindingLine(snapshot: entry.snapshot)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

struct MediumView: View {
  let entry: SurfaceEntry

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack {
        SectionLabel(String(localized: "widget.autonomy", defaultValue: "AUTONOMY"))
        Spacer()
        // The wall clock the number was computed at. Always present on the
        // medium size, stale or not — there is room for it, and a timestamp
        // that only appears when something is wrong is a timestamp nobody
        // learns to read.
        Text(entry.snapshot.updated, style: .time)
          .font(V.mono(9))
          .foregroundColor(V.dim)
      }
      Spacer(minLength: 6)
      Hero(snapshot: entry.snapshot, size: 30, now: entry.date)
      BindingLine(snapshot: entry.snapshot)
      Spacer(minLength: 8)
      if entry.snapshot.gauges.isEmpty {
        // The empty state earns its space rather than leaving a gap where four
        // rings will one day be.
        Text(String(localized: "widget.empty", defaultValue: "Four tanks, one number. Finish setup and this fills in."))
          .font(V.sans(11))
          .foregroundColor(V.dim)
          .fixedSize(horizontal: false, vertical: true)
      } else {
        HStack(spacing: 6) {
          ForEach(entry.snapshot.gauges, id: \.key) { gauge in
            MiniGauge(gauge: gauge)
            if gauge.key != entry.snapshot.gauges.last?.key { Spacer(minLength: 0) }
          }
        }
        .opacity(entry.snapshot.state == .locked ? 0.4 : 1)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

/// Lock Screen circular — days remaining, monochrome per system tint.
///
/// One number and one ring, because that is all the space there is. The days
/// figure is taken off the front of the already-formatted hero rather than
/// recomputed, so it cannot round differently to the home screen.
struct CircularView: View {
  let entry: SurfaceEntry

  private var days: String {
    entry.snapshot.hours.map { "\($0 / 24)d" } ?? "—"
  }

  var body: some View {
    ZStack {
      Ring(
        fraction: Double(entry.snapshot.hours ?? 0) / (7 * 24),
        color: .primary,
        lineWidth: 4
      )
      Text(days)
        .font(V.mono(13, weight: .semibold))
    }
    .widgetAccentable()
  }
}

/// Lock Screen inline — one line, above the clock.
struct InlineView: View {
  let entry: SurfaceEntry

  var body: some View {
    if entry.snapshot.state == .empty {
      Text(String(localized: "widget.setup", defaultValue: "Set up your van"))
    } else if entry.snapshot.isStale(at: entry.date) {
      // The inline accessory has no room for a second line, so the age goes
      // inline rather than being dropped. A stale number with no age is the one
      // thing this widget is not allowed to render.
      Text("\(entry.snapshot.hero) · \(ageLabel(entry.date.timeIntervalSince(entry.snapshot.updated)))")
    } else {
      Text("\(entry.snapshot.hero) · \(entry.snapshot.bindingLine)")
    }
  }
}

// MARK: - Entry point

// The watch complication target compiles this file for `SurfaceEntry`, `Ring`
// and `InlineView`. The phone widget itself names `.systemSmall`, which
// watchOS does not have, so it is fenced to iOS.
#if os(iOS)
struct VanteraWidgetEntryView: View {
  @Environment(\.widgetFamily) var family
  let entry: SurfaceEntry

  var body: some View {
    switch family {
    case .systemSmall: SmallView(entry: entry)
    case .accessoryCircular: CircularView(entry: entry)
    case .accessoryInline, .accessoryRectangular: InlineView(entry: entry)
    default: MediumView(entry: entry)
    }
  }
}

struct VanteraAutonomyWidget: Widget {
  /// Must match `SurfaceBridge.kIosWidgetKind`. A mismatch is a widget that
  /// never reloads, and it fails silently — `surface_contract_test.dart`
  /// greps this file for the string rather than trusting anyone to notice.
  let kind = "VanteraAutonomyWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: VanteraProvider()) { entry in
      VanteraWidgetEntryView(entry: entry)
        .surfaceBackground()
        // Everything that is not the plain number opens the plain number.
        // There is one screen worth deep-linking to from a readout.
        .widgetURL(Deeplink.url("/home"))
    }
    .configurationDisplayName(String(localized: "widget.displayName", defaultValue: "Autonomy"))
    .description(String(localized: "widget.description", defaultValue: "How long you can stay, and what runs out first."))
    .supportedFamilies([
      .systemSmall,
      .systemMedium,
      .accessoryCircular,
      .accessoryInline,
    ])
  }
}
#endif
