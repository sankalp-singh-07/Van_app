import ActivityKit
import Flutter
import Foundation

/// P19 · the app half of the Live Activity.
///
/// Hand-rolled rather than a plugin. The whole surface is start / update / end
/// over one payload the app already serialises, ActivityKit is stable, and a
/// dependency here would be a third-party package sitting on the path between
/// the model and the Lock Screen for the sake of forty lines.
///
/// Every failure is swallowed. ActivityKit refuses for reasons that are none of
/// the app's business — Live Activities disabled, no slots free, the app
/// backgrounded without a push token — and none of them are worth surfacing to
/// a user who did not ask for this and none may fail a log write.
enum SurfaceChannel {
  static let name = "vantera/surface"

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: name, binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      // The Watch gets every push, whatever the Live Activity is doing — a
      // complication is a readout, and it is as interested in "you are fine"
      // as in "six hours". Before the availability check, because the watch
      // has nothing to do with ActivityKit's deployment target.
      WatchBridge.shared.send(call.arguments as? String)

      guard #available(iOS 16.2, *) else {
        // 16.2 is where `Activity.request(content:)` lands. Below it the app
        // simply has no Live Activity, which is a supported configuration and
        // not an error — the widget still shows the number.
        result(nil)
        return
      }

      switch call.method {
      case "sync": sync(call.arguments as? String)
      case "end": end()
      default: result(FlutterMethodNotImplemented); return
      }
      result(nil)
    }
  }

  @available(iOS 16.2, *)
  private static var current: Activity<VanteraActivityAttributes>? {
    Activity<VanteraActivityAttributes>.activities.first
  }

  /// Start one, or move the running one. Never two: an activity per push would
  /// stack the Lock Screen with the same fact at four different ages.
  @available(iOS 16.2, *)
  private static func sync(_ json: String?) {
    guard
      ActivityAuthorizationInfo().areActivitiesEnabled,
      let data = json?.data(using: .utf8),
      let snapshot = try? JSONDecoder().decode(SurfaceSnapshot.self, from: data)
    else { return }

    let state = VanteraActivityAttributes.ContentState(
      hero: snapshot.hero,
      bindingLine: snapshot.bindingLine,
      bindingKey: snapshot.bindingKey,
      updatedAt: snapshot.updatedAt
    )
    let content = ActivityContent(
      state: state,
      // Ends itself when the number it is about would have run out. An activity
      // that outlives its own subject is the failure mode here, and the OS can
      // enforce this even with the app never running again.
      staleDate: Date().addingTimeInterval(Double(snapshot.hours ?? 0) * 3600)
    )

    if let activity = current {
      Task { await activity.update(content) }
    } else {
      _ = try? Activity.request(
        attributes: VanteraActivityAttributes(title: "Autonomy"),
        content: content,
        pushType: nil
      )
    }
  }

  @available(iOS 16.2, *)
  private static func end() {
    guard let activity = current else { return }
    Task { await activity.end(nil, dismissalPolicy: .immediate) }
  }
}
