import SwiftUI
import WatchConnectivity

/// P20 · the Watch app, which exists to feed the complication.
///
/// Read-only and about as small as a watchOS target can be: one screen showing
/// the number, and a `WCSession` delegate whose entire job is to catch the
/// snapshot the phone pushes and put it somewhere the complication can read.
///
/// Quick-log from the wrist is deferred, with the reason written down in
/// ADR 0017: a write from a second device needs an identity and a sync path to
/// land in the same log the estimator learns from, and both of those are P21
/// and P22. A complication that can read but not write is a complete, honest
/// thing; one that writes into a database it cannot reconcile is not.
@main
struct VanteraWatchApp: App {
  @WKApplicationDelegateAdaptor private var delegate: WatchDelegate

  var body: some Scene {
    WindowGroup {
      WatchRootView()
    }
  }
}

final class WatchDelegate: NSObject, WKApplicationDelegate, WCSessionDelegate {
  func applicationDidFinishLaunching() {
    guard WCSession.isSupported() else { return }
    WCSession.default.delegate = self
    WCSession.default.activate()
  }

  func session(
    _ session: WCSession,
    activationDidCompleteWith state: WCSessionActivationState,
    error: Error?
  ) {}

  /// Latest-value-wins, which is what the phone sends. Reloading every
  /// complication on arrival is the whole point of receiving it.
  func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
    guard let json = context["snapshot"] as? String else { return }
    WatchStore.save(json)
    WidgetCenterBridge.reload()
  }
}

struct WatchRootView: View {
  private var snapshot: SurfaceSnapshot { WatchStore.load() }

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text("AUTONOMY")
        .font(V.mono(9))
        .tracking(2)
        .foregroundColor(V.dim)
      Text(snapshot.hero)
        .font(V.mono(30))
        .foregroundColor(V.accent)
      Text(snapshot.bindingLine)
        .font(V.sans(12))
        .foregroundColor(V.muted)
      // Same rule as every other surface: past the threshold, the age is not
      // optional. On a watch it is the only hedge there is room for.
      if snapshot.isStale(at: Date()) {
        Text(ageLabel(Date().timeIntervalSince(snapshot.updated)))
          .font(V.mono(9))
          .foregroundColor(V.dim)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}
