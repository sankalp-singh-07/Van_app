import Foundation
import WatchConnectivity

/// P20 · the number on the wrist.
///
/// App Groups do not reach watchOS — the watch app is a separate process on a
/// separate device — so the snapshot travels over `WCSession`, and
/// `updateApplicationContext` is the right verb for it: latest-value-wins, no
/// queue, delivered opportunistically and still there when the watch next wakes
/// up. A message queue would deliver six stale numbers in a row after an hour
/// out of range; the complication only ever wants the last one.
///
/// Read-only, deliberately. Logging *from* the watch would need a write path
/// from a second device into the drift database, which is P21/P22's problem
/// (identity, then sync) and not a complication's. See ADR 0017.
final class WatchBridge: NSObject, WCSessionDelegate {
  static let shared = WatchBridge()

  private var session: WCSession? {
    guard WCSession.isSupported() else { return nil }
    return WCSession.default
  }

  func start() {
    guard let session else { return }
    session.delegate = self
    session.activate()
  }

  /// Latest snapshot wins. Silent on failure: no watch paired, the watch app
  /// not installed, and the session not yet activated are all normal states,
  /// and none of them are the phone's problem.
  func send(_ json: String?) {
    guard
      let json,
      let session,
      session.activationState == .activated,
      session.isWatchAppInstalled
    else { return }
    try? session.updateApplicationContext(["snapshot": json])
  }

  // MARK: WCSessionDelegate

  func session(
    _ session: WCSession,
    activationDidCompleteWith state: WCSessionActivationState,
    error: Error?
  ) {}

  func sessionDidBecomeInactive(_ session: WCSession) {}

  /// The watch was unpaired and another one paired. Reactivate, so the new one
  /// starts getting the number rather than silently showing nothing forever.
  func sessionDidDeactivate(_ session: WCSession) {
    session.activate()
  }
}
