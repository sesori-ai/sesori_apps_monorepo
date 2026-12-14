import FirebaseAnalytics
import FirebaseCore
import FlutterMacOS
import Foundation

/// Attaching the channel never configures Firebase. Dart invokes initialization
/// only for an admitted primary process in an eligible packaged macOS release.
enum DesktopFirebaseAnalyticsChannel {
  static func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "sesori/desktop_firebase_analytics",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "initialize":
        if let error = DesktopFirebaseApp.configure() {
          result(error)
          return
        }
        Analytics.setAnalyticsCollectionEnabled(false)
        Analytics.setConsent([
          .analyticsStorage: .granted,
          .adStorage: .denied,
          .adUserData: .denied,
          .adPersonalization: .denied,
        ])
        Analytics.setAnalyticsCollectionEnabled(true)
        result(nil)
      case "logInstallationEvent":
        guard let arguments = call.arguments as? [String: Any],
              let name = arguments["name"] as? String,
              let parameters = arguments["parameters"] as? [String: Any] else {
          result(FlutterError(
            code: "invalid_analytics_event",
            message: "Expected a bounded authentication event and parameters",
            details: nil
          ))
          return
        }
        Analytics.logEvent(name, parameters: parameters)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
