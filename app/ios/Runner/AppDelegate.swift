import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Hatırlatmaya dokunulunca eklentiye haber verilir (yalnızca yerel bildirim, anlık bildirim yok)
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Kullanım bilgisi için yalnızca iOS sürümü: model ve cihaz kimliği okunmaz
    FlutterMethodChannel(name: "matematik/cihaz", binaryMessenger: engineBridge.applicationRegistrar.messenger())
      .setMethodCallHandler { cagri, sonuc in
        if cagri.method == "surum" {
          sonuc(UIDevice.current.systemVersion)
        } else {
          sonuc(FlutterMethodNotImplemented)
        }
      }
  }
}
