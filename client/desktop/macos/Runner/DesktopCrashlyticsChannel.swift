import FirebaseCore
import FirebaseCrashlytics
import FlutterMacOS
import Foundation

/// Attaching the channel never configures Firebase. Dart initializes it only
/// for an admitted primary process, so secondary launches report nothing.
/// Native crashes are captured by the SDK itself once Firebase is configured.
enum DesktopCrashlyticsChannel {
  static func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "sesori/desktop_crashlytics",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "initialize" {
        result(DesktopFirebaseApp.configure())
        return
      }
      // Crashlytics raises an exception when used before Firebase is configured.
      guard FirebaseApp.app() != nil else {
        result(FlutterError(
          code: "firebase_not_configured",
          message: "Crashlytics was used before initialization",
          details: nil
        ))
        return
      }
      let arguments = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "log":
        guard let message = arguments["message"] as? String else {
          result(invalidArguments(method: call.method))
          return
        }
        Crashlytics.crashlytics().log(message)
        result(nil)
      case "setCustomKey":
        guard let key = arguments["key"] as? String, let value = arguments["value"] as? String else {
          result(invalidArguments(method: call.method))
          return
        }
        Crashlytics.crashlytics().setCustomValue(value, forKey: key)
        result(nil)
      case "recordError":
        guard let exception = arguments["exception"] as? String,
              let information = arguments["information"] as? String,
              let fatal = arguments["fatal"] as? Bool,
              let frames = arguments["stackTrace"] as? [[String: String]] else {
          result(invalidArguments(method: call.method))
          return
        }
        recordError(
          exception: exception,
          reason: arguments["reason"] as? String,
          information: information,
          fatal: fatal,
          frames: frames
        )
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Mirrors FlutterFire's report shape so desktop issues read like mobile ones.
  /// The public SDK records Dart errors as non-fatal; an uncaught Dart error
  /// does not end the desktop process, and real crashes are still fatal.
  private static func recordError(
    exception: String,
    reason: String?,
    information: String,
    fatal: Bool,
    frames: [[String: String]]
  ) {
    let crashlytics = Crashlytics.crashlytics()
    if !information.isEmpty {
      crashlytics.log(information)
    }
    let message = reason.map { "\(exception). Error thrown \($0)." } ?? exception
    let model = ExceptionModel(name: fatal ? "FlutterFatalError" : "FlutterError", reason: message)
    model.stackTrace = frames.map { frame in
      let method = frame["method"] ?? "<fn>"
      let symbol = frame["class"].map { "\($0).\(method)" } ?? method
      return StackFrame(symbol: symbol, file: frame["file"] ?? "", line: Int(frame["line"] ?? "") ?? 0)
    }
    crashlytics.record(exceptionModel: model)
  }

  private static func invalidArguments(method: String) -> FlutterError {
    FlutterError(code: "invalid_arguments", message: "Invalid arguments for \(method)", details: nil)
  }
}
