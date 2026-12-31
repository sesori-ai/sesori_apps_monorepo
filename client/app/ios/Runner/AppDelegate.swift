import Flutter
import StoreKit
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var recorderPrewarmService: RecorderPrewarmService?
  private var onDeviceSpeechService: OnDeviceSpeechService?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Without this, Firebase takes the delegate over and hides the notifications the app shows while it is open.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    recorderPrewarmService = RecorderPrewarmService(
      channel: FlutterMethodChannel(
        name: RecorderPrewarmService.channelName,
        binaryMessenger: messenger
      )
    )
    onDeviceSpeechService = OnDeviceSpeechService(
      channel: FlutterMethodChannel(
        name: OnDeviceSpeechService.channelName,
        binaryMessenger: messenger
      )
    )
    FlutterMethodChannel(name: "com.sesori.app/app_review", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        guard call.method == "requestReview" else {
          result(FlutterMethodNotImplemented)
          return
        }
        guard let scene = UIApplication.shared.connectedScenes
          .compactMap({ $0 as? UIWindowScene })
          .first(where: { $0.activationState == .foregroundActive }) else {
          result(FlutterError(code: "no_active_scene", message: "No active scene for the review prompt", details: nil))
          return
        }
        if #available(iOS 16.0, *) {
          AppStore.requestReview(in: scene)
        } else {
          SKStoreReviewController.requestReview(in: scene)
        }
        // StoreKit does not report whether its prompt appeared.
        result(nil)
      }
    // Reading the free space is declared in PrivacyInfo.xcprivacy.
    FlutterMethodChannel(name: "com.sesori.app/disk_space", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        guard call.method == "freeBytes", let folder = call.arguments as? String else {
          result(FlutterMethodNotImplemented)
          return
        }
        do {
          // Counts what the system clears for a file the person asked for.
          let values = try URL(fileURLWithPath: folder)
            .resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
          result(values.volumeAvailableCapacityForImportantUsage)
        } catch {
          result(FlutterError(code: "unreadable", message: error.localizedDescription, details: nil))
        }
      }
  }
}
