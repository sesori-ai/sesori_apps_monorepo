import FirebaseCore
import FlutterMacOS
import Foundation

/// Configures the shared Firebase app on first use by analytics or Crashlytics.
enum DesktopFirebaseApp {
  /// Returns an error when the bundled desktop configuration is missing.
  static func configure() -> FlutterError? {
    if FirebaseApp.app() != nil { return nil }
    // Read the registered desktop app's explicit options only here, never
    // through a default Firebase plist or automatic plugin startup.
    guard let path = Bundle.main.path(forResource: "DesktopFirebase-Info", ofType: "plist"),
          let options = FirebaseOptions(contentsOfFile: path) else {
      return FlutterError(
        code: "firebase_configuration_missing",
        message: "Missing desktop Firebase configuration",
        details: nil
      )
    }
    FirebaseApp.configure(options: options)
    return nil
  }
}
