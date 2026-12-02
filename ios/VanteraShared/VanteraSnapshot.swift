import SwiftUI
import WidgetKit

/// P19 · the Swift half of `SurfaceSnapshot`.
///
/// Decode only. Nothing in this file computes anything about the van — the
/// number, its label, the gauge fractions and the state were all decided by
/// `computeAutonomy` and frozen by `SurfaceSnapshot.of` on the Dart side. A
/// widget that did its own arithmetic would be a second model, and the two
/// would disagree on the day one of them was changed.
///
/// The one thing this side *does* decide is how old is too old, and only
/// because the widget goes on rendering long after the app stopped pushing.

struct SurfaceGauge: Decodable {
  let key: String
  let tag: String
  let fraction: Double
  let label: String
}

enum SurfaceState: String, Decodable {
  case empty, estimated, measured, locked
}

struct SurfaceSnapshot: Decodable {
  let state: SurfaceState
  let hero: String
  let hours: Int?
  let bindingKey: String
  let bindingLine: String
  let gauges: [SurfaceGauge]

  /// Epoch millis, as written by Dart.
  let updatedAt: Int64
  let staleAfter: Int64

  var updated: Date { Date(timeIntervalSince1970: Double(updatedAt) / 1000) }

  /// Past this, every rendering is required to show the age. The threshold
  /// travels in the payload rather than being repeated here, so there is one
  /// definition of "stale" across three languages.
  func isStale(at now: Date) -> Bool {
    now.timeIntervalSince(updated) > Double(staleAfter) / 1000
  }

  /// What a placeholder, a preview, and a first install before the app has ever
  /// run all show. Never a zero — see the Dart side's note on why.
  static let empty = SurfaceSnapshot(
    state: .empty,
    hero: "—",
    hours: nil,
    bindingKey: "",
    bindingLine: String(localized: "snapshot.setup", defaultValue: "Set up your van"),
    gauges: [],
    updatedAt: Int64(Date().timeIntervalSince1970 * 1000),
    staleAfter: 6 * 60 * 60 * 1000
  )

  /// Read whatever the app last pushed.
  ///
  /// Returns [.empty] on every failure — no group, no key, unreadable JSON.
  /// A widget cannot show an error usefully and must never take its host
  /// process down, so the honest fallback is the state that says "nothing yet".
  static func load() -> SurfaceSnapshot {
    guard
      let group = Bundle.main.object(forInfoDictionaryKey: "AppGroupId") as? String,
      let defaults = UserDefaults(suiteName: group),
      let raw = defaults.string(forKey: "vantera.snapshot"),
      let data = raw.data(using: .utf8),
      let decoded = try? JSONDecoder().decode(SurfaceSnapshot.self, from: data)
    else { return .empty }
    return decoded
  }
}

/// The design's palette, and the only place it is written in Swift.
enum V {
  static let bg = Color(hex: 0x0B0D0E)
  static let panel = Color(hex: 0x14171A)
  static let border = Color(hex: 0x232729)
  static let track = Color(hex: 0x181C1E)
  static let text = Color(hex: 0xF2F4F3)
  static let muted = Color(hex: 0x9BA3A5)
  static let dim = Color(hex: 0x5F686B)
  static let accent = Color(hex: 0xE4FF54)

  /// Same mapping as `resourceColor` in `vantera_ui`. Unknown keys fall back to
  /// the muted grey rather than to the accent — an unrecognised resource must
  /// not be able to impersonate the binding one.
  static func resource(_ key: String) -> Color {
    switch key {
    case "water": return Color(hex: 0x4CC9E8)
    case "grey": return Color(hex: 0x8A7FA8)
    case "power": return accent
    case "propane": return Color(hex: 0xFF9E4A)
    default: return muted
    }
  }

  /// The bundled family, added to the extension target as a resource. Falls
  /// back to the system monospace if the font failed to register, which keeps
  /// the digits aligned even when the build is misconfigured.
  static func mono(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
    .custom("JetBrainsMono-Medium", size: size)
      .monospacedDigit()
      .weight(weight)
  }

  static func sans(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    .custom("Inter-Regular", size: size).weight(weight)
  }
}

/// P20 · every surface link carries its flavor's scheme, read from the
/// target's Info.plist (`DeeplinkScheme`, driven by the `DEEPLINK_SCHEME`
/// build setting). A literal `vantera` in a surface would mean a dev widget
/// opening the prod app — the same trap `BuildConfig.DEEP_LINK_SCHEME`
/// closes in Kotlin.
enum Deeplink {
  /// `path` starts with `/`, which yields the triple-slash spelling the
  /// router requires — see `IntentRouter._go`.
  static func url(_ path: String) -> URL? {
    let scheme =
      Bundle.main.object(forInfoDictionaryKey: "DeeplinkScheme") as? String ?? "vantera"
    return URL(string: "\(scheme)://\(path)")
  }
}

extension View {
  /// `containerBackground(_:for:)` arrived in iOS 17 / watchOS 10. Below
  /// that, a plain background is the same pixels without the StandBy
  /// treatment — and without it the extension does not compile at a 16.0
  /// deployment target.
  @ViewBuilder func surfaceBackground() -> some View {
    if #available(iOS 17.0, watchOS 10.0, *) {
      containerBackground(V.bg, for: .widget)
    } else {
      background(V.bg)
    }
  }
}

extension Color {
  init(hex: UInt32) {
    self.init(
      .sRGB,
      red: Double((hex >> 16) & 0xFF) / 255,
      green: Double((hex >> 8) & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255,
      opacity: 1
    )
  }
}

/// "4 h ago" / "2 days ago" — the same coarseness as `Formats.age`, and for the
/// same reason: "5 h 12 min ago" implies a precision the number does not have.
/// Localized via Swift's defaultValue so English is unchanged; translations
/// live in `Localizable.xcstrings` per locale.
func ageLabel(_ interval: TimeInterval) -> String {
  let minutes = Int(interval / 60)
  if minutes < 60 { return String(localized: "age.justNow", defaultValue: "just now") }
  if minutes < 24 * 60 {
    let h = minutes / 60
    // ponytail: simple interpolation, per-locale plural live in xcstrings
    return "\(h) h ago"
  }
  let days = minutes / (24 * 60)
  if days == 1 {
    return String(localized: "age.oneDayAgo", defaultValue: "1 day ago")
  }
  return "\(days) days ago"
}
