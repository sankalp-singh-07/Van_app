import Foundation
import WidgetKit

/// P20 · where the phone's snapshot lands, and the reload that follows it.
///
/// Its own file because it is the piece both watch targets compile — the app
/// writes on `WCSession` delivery, the complication reads on render — and each
/// of those files carries an `@main` the other target must not see.
///
/// The complication runs in its own extension process, so `UserDefaults`
/// alone does not reach it: the two watch targets share an App Group, the
/// same per-flavor `$(APP_GROUP_ID)` the phone uses. (App Groups still do not
/// cross devices — the snapshot arrives over `WCSession`; the group only
/// carries it the last hop, from watch app to complication.)
enum WatchStore {
  static let key = "vantera.snapshot"

  private static var defaults: UserDefaults {
    guard
      let group = Bundle.main.object(forInfoDictionaryKey: "AppGroupId") as? String,
      let shared = UserDefaults(suiteName: group)
    else { return .standard }
    return shared
  }

  static func save(_ json: String) {
    defaults.set(json, forKey: key)
  }

  static func load() -> SurfaceSnapshot {
    guard
      let raw = defaults.string(forKey: key),
      let data = raw.data(using: .utf8),
      let decoded = try? JSONDecoder().decode(SurfaceSnapshot.self, from: data)
    else { return .empty }
    return decoded
  }
}

enum WidgetCenterBridge {
  static func reload() { WidgetCenter.shared.reloadAllTimelines() }
}
