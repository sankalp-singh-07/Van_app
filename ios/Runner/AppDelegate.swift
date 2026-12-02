import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // P18. Without this, a notification that arrives while the app is open is
    // swallowed and — worse — the tap callback that carries our deep link never
    // fires. FlutterAppDelegate implements the delegate protocol; the plugin
    // hooks into it from there.
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    // P20. Activated at launch rather than on the first push: `WCSession` can
    // take seconds to reach `.activated`, and the first snapshot goes out
    // moments after the dashboard appears.
    WatchBridge.shared.start()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // P19. Registered here rather than as a plugin because it is not one — it
    // is this app's own channel, and it needs the same registrar the generated
    // plugins get.
    SurfaceChannel.register(
      with: engineBridge.pluginRegistry.registrar(forPlugin: "VanteraSurface")!
    )
  }
}
