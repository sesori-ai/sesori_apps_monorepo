import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  // The tray owns the app lifecycle after the window is closed. The Flutter
  // window adapter decides whether a close hides the window or performs a
  // coordinated Quit, so macOS must not terminate merely because no window is
  // currently visible.
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  // Dart stops the bridge helper before the app exits; see ApplicationTermination.
  override func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    return ApplicationTermination.shared.shouldTerminate()
  }

  // Opening Sesori again (Dock, Finder, Spotlight) while its window is hidden
  // shows the window. AppKit does not bring a hidden window back by itself.
  override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    if !flag {
      ApplicationTermination.shared.requestReopen()
    }
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
