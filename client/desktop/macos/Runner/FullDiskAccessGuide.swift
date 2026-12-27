import Cocoa
import FlutterMacOS

/// Shows the Full Disk Access steps in a small panel beside System Settings,
/// with Sesori's icon to drag in. It never clicks or types.
///
/// Dart passes the texts over `sesori/full_disk_access_guide`. The panel follows
/// the System Settings window and closes for good once that window is gone.
final class FullDiskAccessGuide {
  static let shared = FullDiskAccessGuide()

  private var channel: FlutterMethodChannel?
  private var panel: NSPanel?
  private var timer: Timer?

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "sesori/full_disk_access_guide", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "show":
        guard let texts = call.arguments as? [String: Any], let title = texts["title"] as? String,
          let steps = texts["steps"] as? [String], let dragAfter = texts["dragAfter"] as? Int
        else {
          result(FlutterError(code: "invalid_guide", message: "Expected title, steps and dragAfter", details: nil))
          return
        }
        self?.show(title: title, steps: steps, dragAfter: dragAfter)
        result(nil)
      case "hide":
        self?.hide()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
  }

  private func show(title: String, steps: [String], dragAfter: Int) {
    hide()
    let panel = makePanel(title: title, steps: steps, dragAfter: dragAfter)
    self.panel = panel
    // System Settings takes a moment to open.
    let giveUp = Date(timeIntervalSinceNow: 10)
    var shown = false
    timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
      guard let self else { return }
      if shown && !panel.isVisible { return self.hide() }
      guard let settings = self.settingsFrame(),
        let screen = NSScreen.screens.first(where: { $0.frame.intersects(settings) })
      else {
        if shown || Date() > giveUp { self.hide() }
        return
      }
      self.place(panel, beside: settings, in: screen.visibleFrame)
      if !shown { panel.orderFrontRegardless() }
      shown = true
    }
  }

  private func hide() {
    timer?.invalidate()
    timer = nil
    panel?.close()
    panel = nil
  }

  private func makePanel(title: String, steps: [String], dragAfter: Int) -> NSPanel {
    let heading = NSTextField(wrappingLabelWithString: title)
    heading.font = .systemFont(ofSize: 13, weight: .bold)
    let stack = NSStackView(views: [heading])
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = 10
    stack.edgeInsets = NSEdgeInsets(top: 30, left: 16, bottom: 16, right: 16)
    for (index, step) in steps.enumerated() {
      let label = NSTextField(wrappingLabelWithString: "\(index + 1).  \(step)")
      label.isSelectable = false
      label.preferredMaxLayoutWidth = 208
      stack.addArrangedSubview(label)
      if index == dragAfter {
        let row = AppDragRow(app: Bundle.main.bundleURL)
        stack.addArrangedSubview(row)
        row.widthAnchor.constraint(equalToConstant: 208).isActive = true
      }
    }
    stack.widthAnchor.constraint(equalToConstant: 240).isActive = true

    let panel = GuidePanel(
      contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView, .nonactivatingPanel],
      backing: .buffered, defer: false)
    panel.contentView = stack
    panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
    panel.standardWindowButton(.zoomButton)?.isHidden = true
    panel.titlebarAppearsTransparent = true
    panel.titleVisibility = .hidden
    panel.isReleasedWhenClosed = false
    panel.hidesOnDeactivate = false
    // Above the file window that + opens, which is wider than System Settings.
    panel.level = NSWindow.Level(rawValue: NSWindow.Level.modalPanel.rawValue + 1)
    panel.setContentSize(stack.fittingSize)
    return panel
  }

  /// To the right of System Settings, or to its left where the screen ends.
  private func place(_ panel: NSPanel, beside settings: NSRect, in area: NSRect) {
    let size = panel.frame.size
    let gap: CGFloat = 44
    var x = settings.maxX + gap
    if x + size.width > area.maxX { x = settings.minX - gap - size.width }
    x = min(max(x, area.minX), area.maxX - size.width)
    panel.setFrameOrigin(NSPoint(x: x, y: max(settings.maxY - size.height, area.minY)))
  }

  /// Window positions need no permission; only their titles and contents do.
  private func settingsFrame() -> NSRect? {
    guard
      let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.systempreferences").first,
      let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
        as? [[String: Any]],
      let main = NSScreen.screens.first
    else { return nil }
    let frames = windows.compactMap { window -> CGRect? in
      guard window[kCGWindowOwnerPID as String] as? pid_t == app.processIdentifier,
        window[kCGWindowLayer as String] as? Int == 0,
        let bounds = window[kCGWindowBounds as String] as? NSDictionary
      else { return nil }
      return CGRect(dictionaryRepresentation: bounds)
    }
    guard let frame = frames.max(by: { $0.width * $0.height < $1.width * $1.height }), frame.height > 200 else {
      return nil
    }
    return NSRect(x: frame.minX, y: main.frame.maxY - frame.maxY, width: frame.width, height: frame.height)
  }
}

/// Never takes the keyboard: macOS's password dialog could not be typed in while the panel held it.
private final class GuidePanel: NSPanel {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
}

/// The row people drag: it carries the app's own file, like dragging it out of Applications.
private final class AppDragRow: NSView, NSDraggingSource {
  private let app: URL
  private let icon: NSImage

  init(app: URL) {
    self.app = app
    icon = NSWorkspace.shared.icon(forFile: app.path)
    super.init(frame: .zero)
    wantsLayer = true
    layer?.cornerRadius = 10
    layer?.borderWidth = 1
    let image = NSImageView(image: icon)
    let name = NSTextField(labelWithString: app.deletingPathExtension().lastPathComponent)
    name.font = .systemFont(ofSize: 13, weight: .semibold)
    let arrow = NSImageView(image: NSImage(systemSymbolName: "arrow.left", accessibilityDescription: nil) ?? NSImage())
    arrow.contentTintColor = .controlAccentColor
    let row = NSStackView(views: [arrow, image, name])
    row.spacing = 8
    row.translatesAutoresizingMaskIntoConstraints = false
    addSubview(row)
    NSLayoutConstraint.activate([
      image.widthAnchor.constraint(equalToConstant: 32),
      image.heightAnchor.constraint(equalToConstant: 32),
      row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
      row.centerYAnchor.constraint(equalTo: centerYAnchor),
      heightAnchor.constraint(equalToConstant: 48),
    ])
  }

  required init?(coder: NSCoder) { nil }

  override var wantsUpdateLayer: Bool { true }

  override func updateLayer() {
    layer?.borderColor = NSColor.controlAccentColor.cgColor
    layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.08).cgColor
  }

  // The panel never takes the focus, and the whole row is the handle.
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func hitTest(_ point: NSPoint) -> NSView? { frame.contains(point) ? self : nil }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }

  override func mouseDragged(with event: NSEvent) {
    let item = NSDraggingItem(pasteboardWriter: app as NSURL)
    let point = convert(event.locationInWindow, from: nil)
    item.setDraggingFrame(NSRect(x: point.x - 24, y: point.y - 24, width: 48, height: 48), contents: icon)
    beginDraggingSession(with: [item], event: event, source: self)
  }

  func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext)
    -> NSDragOperation
  {
    [.copy, .generic, .link]
  }
}
