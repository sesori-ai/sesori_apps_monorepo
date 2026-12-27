import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  /// Carries the View menu's text-size items to Dart (`MethodChannelDesktopAppMenu`).
  private var appMenuChannel: FlutterMethodChannel?
  /// Whether AppKit has ordered the window in once; see `order(_:relativeTo:)`.
  private var orderedAtLaunch = false

  override func awakeFromNib() {
    let flutterProject = FlutterDartProject()
    // Pass the native process arguments through explicitly so LaunchAgent
    // startup reaches Dart with --hidden on macOS as it does on other hosts.
    flutterProject.dartEntrypointArguments = Array(CommandLine.arguments.dropFirst())
    let flutterViewController = FlutterViewController(project: flutterProject)
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    let messenger = flutterViewController.engine.binaryMessenger
    ApplicationTermination.shared.attach(messenger: messenger)
    SparkleUpdater.shared.attach(messenger: messenger)
    MenuBarAppearance.shared.attach(messenger: messenger)
    FullDiskAccessGuide.shared.attach(messenger: messenger)
    DesktopFirebaseAnalyticsChannel.attach(messenger: messenger)
    DesktopCrashlyticsChannel.attach(messenger: messenger)
    appMenuChannel = FlutterMethodChannel(name: "sesori/app_menu", binaryMessenger: messenger)

    // The page runs to the window's top edge (the Dart side hides the title
    // bar). An empty unified toolbar makes AppKit itself set the traffic lights
    // lower and further in, onto the title line; nativeapi cannot move them.
    let toolbar = NSToolbar()
    self.toolbar = toolbar
    self.toolbarStyle = .unified
    self.titlebarSeparatorStyle = .none
    // In full screen AppKit hides the lights and draws the toolbar as an opaque
    // bar over the content's top, so it steps aside until the window is back.
    let center = NotificationCenter.default
    center.addObserver(forName: NSWindow.willEnterFullScreenNotification, object: self, queue: .main) { _ in
      toolbar.isVisible = false
    }
    center.addObserver(forName: NSWindow.didExitFullScreenNotification, object: self, queue: .main) { _ in
      toolbar.isVisible = true
    }

    super.awakeFromNib()
  }

  // The View menu's text-size items (MainMenu.xib). Flutter sees a key
  // equivalent before the menu does and binds the same keys, so a press it
  // handles never reaches these; a pick from the menu runs the same command.
  @IBAction func increaseTextSize(_ sender: Any?) {
    appMenuChannel?.invokeMethod("increaseTextSize", arguments: nil)
  }

  @IBAction func decreaseTextSize(_ sender: Any?) {
    appMenuChannel?.invokeMethod("decreaseTextSize", arguments: nil)
  }

  @IBAction func resetTextSize(_ sender: Any?) {
    appMenuChannel?.invokeMethod("resetTextSize", arguments: nil)
  }

  // MainMenu.xib orders the Flutter window before Dart can restore persisted
  // bounds. Hide that first native ordering for every launch, and only that
  // one, so FlutterWindowHost can perform the first visible show after
  // restoration (or remain hidden for --hidden).
  override public func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
    super.order(place, relativeTo: otherWin)
    if !orderedAtLaunch {
      orderedAtLaunch = true
      setIsVisible(false)
    }
  }
}
