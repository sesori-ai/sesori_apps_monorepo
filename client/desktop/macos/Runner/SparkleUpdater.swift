import Cocoa
import FlutterMacOS
import Sparkle

/// Sparkle behind `sesori/sparkle`. Dart supplies the feed and the automatic
/// check toggle and shows every stage of an update; downloads stay silent
/// (`SUAutomaticallyUpdate`) and a downloaded update installs when the app
/// quits, or at once with a relaunch through `installAndRelaunch`. The app menu
/// gets "Check for Updates…", which becomes "Restart to Update" once an update
/// has downloaded; Dart answers both.
final class SparkleUpdater: NSObject, SPUUpdaterDelegate {
  static let shared = SparkleUpdater()

  private enum CheckOutcome {
    case upToDate
    case downloaded
    case cancelled
    case failed(Error)
    case downloadFailed(Error)
  }

  private var channel: FlutterMethodChannel?
  private var updater: SPUUpdater?
  private var userDriver: SparkleUserDriver?
  private var feedURL: String?
  /// The update the running cycle found; nil outside one.
  private var foundItem: SUAppcastItem?
  private var installNow: (() -> Void)?
  private var checkCompletions: [(CheckOutcome) -> Void] = []
  private var menuItem: NSMenuItem?

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "sesori/sparkle", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call: call, result: result)
    }
    self.channel = channel
  }

  private func handle(call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any]
    switch call.method {
    case "start":
      guard let feedURL = arguments?["feedUrl"] as? String,
            let automaticChecks = arguments?["automaticChecks"] as? Bool else {
        result(FlutterError(code: "invalid-arguments", message: "start needs feedUrl and automaticChecks", details: nil))
        return
      }
      start(feedURL: feedURL, automaticChecks: automaticChecks, result: result)
    case "setAutomaticChecks":
      guard let enabled = arguments?["enabled"] as? Bool else {
        result(FlutterError(code: "invalid-arguments", message: "setAutomaticChecks needs enabled", details: nil))
        return
      }
      updater?.automaticallyChecksForUpdates = enabled
      result(nil)
    case "checkNow":
      guard let userStarted = arguments?["userStarted"] as? Bool else {
        result(FlutterError(code: "invalid-arguments", message: "checkNow needs userStarted", details: nil))
        return
      }
      check(userStarted: userStarted) { outcome in
        switch outcome {
        case .upToDate, .downloaded:
          result(nil)
        case .cancelled:
          result(FlutterError(code: "cancelled", message: "The update was cancelled", details: nil))
        case .failed(let error):
          result(FlutterError(code: "check-failed", message: error.localizedDescription, details: "\(error)"))
        case .downloadFailed(let error):
          result(FlutterError(code: "download-failed", message: error.localizedDescription, details: "\(error)"))
        }
      }
    case "installAndRelaunch":
      guard let installNow else {
        result(FlutterError(code: "no-update", message: "No downloaded update to install", details: nil))
        return
      }
      // Sparkle asks the app to quit; Dart terminates once its exit work is done.
      ApplicationTermination.shared.beginQuit()
      installNow()
      result(nil)
    case "installNeedsAuthorization":
      result(installNeedsAuthorization(bundlePath: Bundle.main.bundlePath))
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func start(feedURL: String, automaticChecks: Bool, result: FlutterResult) {
    self.feedURL = feedURL
    let bundle = Bundle.main
    let userDriver = SparkleUserDriver(hostBundle: bundle, delegate: nil)
    userDriver.updater = self
    let updater = SPUUpdater(
      hostBundle: bundle,
      applicationBundle: bundle,
      userDriver: userDriver,
      delegate: self
    )
    updater.automaticallyChecksForUpdates = automaticChecks
    do {
      try updater.start()
      self.updater = updater
      self.userDriver = userDriver
      installMenuItem()
      result(nil)
    } catch {
      result(FlutterError(code: "start-failed", message: error.localizedDescription, details: "\(error)"))
    }
  }

  /// Runs one check, or joins the update cycle already running, and reports how
  /// it ended. One the user started downloads at normal priority and tells its
  /// bytes; Sparkle's background check does neither. A downloaded update keeps
  /// Sparkle's session open until it installs, so checks after it report that
  /// update at once. While Sparkle's own window has the update, a check the user
  /// started brings that window forward, and any other ends without showing it.
  private func check(userStarted: Bool, completion: @escaping (CheckOutcome) -> Void) {
    guard let updater else {
      completion(.failed(NSError(domain: "com.sesori.desktop.updates", code: 1, userInfo: [
        NSLocalizedDescriptionKey: "The updater has not started.",
      ])))
      return
    }
    if installNow != nil {
      completion(.downloaded)
      return
    }
    if let userDriver, userDriver.showsOwnWindow {
      if userStarted {
        userDriver.showUpdateInFocus()
      }
      completion(.cancelled)
      return
    }
    checkCompletions.append(completion)
    if updater.sessionInProgress {
      // Joining the download of a background check: if it turns out to need the
      // user's password, they get asked at once, as in a check they started.
      if userStarted, foundItem != nil {
        userDriver?.userStarted = true
      }
      return
    }
    if userStarted {
      userDriver?.userStarted = true
      updater.checkForUpdates()
    } else {
      updater.checkForUpdatesInBackground()
    }
  }

  private func installMenuItem() {
    // The first main-menu item is the app menu; the new item goes right under "About Sesori".
    guard menuItem == nil, let appMenu = NSApp.mainMenu?.items.first?.submenu else { return }
    let item = NSMenuItem(title: "Check for Updates…", action: #selector(menuItemSelected), keyEquivalent: "")
    item.target = self
    appMenu.insertItem(item, at: min(1, appMenu.numberOfItems))
    menuItem = item
  }

  @objc private func menuItemSelected() {
    channel?.invokeMethod(installNow == nil ? "checkRequested" : "restartRequested", arguments: nil)
  }

  /// Approximates Sparkle's SPUSystemNeedsAuthorizationAccessForBundlePath: the bundle and its folder must be
  /// writable, owned by this user and in one of this user's groups. Anything it can't read counts as needing
  /// authorization, so a remote check answers needsAuthorization instead of risking the password prompt.
  private func installNeedsAuthorization(bundlePath: String) -> Bool {
    let fileManager = FileManager.default
    let parentPath = (bundlePath as NSString).deletingLastPathComponent
    guard fileManager.isWritableFile(atPath: bundlePath), fileManager.isWritableFile(atPath: parentPath) else {
      return true
    }
    guard let attributes = try? fileManager.attributesOfItem(atPath: bundlePath),
          let owner = (attributes[.ownerAccountID] as? NSNumber)?.uint32Value,
          let group = (attributes[.groupOwnerAccountID] as? NSNumber)?.uint32Value else {
      return true
    }
    if owner != getuid() {
      return true
    }
    let groupCount = getgroups(0, nil)
    if groupCount < 0 {
      return true
    }
    var groups = [gid_t](repeating: 0, count: Int(groupCount))
    if getgroups(groupCount, &groups) < 0 {
      return true
    }
    return group != getegid() && !groups.contains(group)
  }

  func feedURLString(for updater: SPUUpdater) -> String? {
    return feedURL
  }

  func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
    foundItem = item
    report(stage: "downloading", bytes: [:])
  }

  func updater(_ updater: SPUUpdater, willExtractUpdate item: SUAppcastItem) {
    report(stage: "preparing", bytes: [:])
  }

  /// Only a check the user started tells its bytes.
  func downloadAdvanced(received: UInt64, total: UInt64) {
    report(stage: "downloading", bytes: ["received": Int(received), "total": Int(total)])
  }

  private func report(stage: String, bytes: [String: Int]) {
    guard let foundItem else { return }
    let arguments: [String: Any] = [
      "version": foundItem.displayVersionString,
      "build": foundItem.versionString,
      "stage": stage,
    ]
    channel?.invokeMethod("updateProgress", arguments: arguments.merging(bytes) { _, new in new })
  }

  /// Sparkle's own window takes the found update over, so checks waiting for it end.
  func handedToSparkleWindow() {
    completeChecks(outcome: .cancelled)
    progressEnded()
  }

  /// The found update is ready, failed, or waits for an answer in Sparkle's own window.
  private func progressEnded() {
    channel?.invokeMethod("updateProgressEnded", arguments: nil)
  }

  func updater(
    _ updater: SPUUpdater,
    willInstallUpdateOnQuit item: SUAppcastItem,
    immediateInstallationBlock immediateInstallHandler: @escaping () -> Void
  ) -> Bool {
    updateReady(installNow: immediateInstallHandler)
    return true
  }

  /// The found update installs once the app quits, or through [installNow].
  /// Sparkle's update cycle stays open for it, so it never reaches
  /// didFinishUpdateCycleFor; the waiting checks end here.
  func updateReady(installNow: @escaping () -> Void) {
    guard let foundItem else { return }
    self.installNow = installNow
    menuItem?.title = "Restart to Update"
    channel?.invokeMethod("updateDownloaded", arguments: [
      "version": foundItem.displayVersionString,
      "build": foundItem.versionString,
    ])
    completeChecks(outcome: .downloaded)
    progressEnded()
  }

  func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: Error?) {
    userDriver?.userStarted = false
    userDriver?.showsOwnWindow = false
    if let error = error as NSError?, error.domain == SUSparkleErrorDomain {
      switch error.code {
      case Int(SUError.noUpdateError.rawValue):
        completeChecks(outcome: .upToDate)
      // The user closed the password prompt an install outside their own folders needs.
      case Int(SUError.installationCanceledError.rawValue):
        completeChecks(outcome: .cancelled)
      default:
        completeChecks(outcome: failure(error))
      }
    } else if let error {
      completeChecks(outcome: failure(error))
    } else {
      completeChecks(outcome: .upToDate)
    }
    foundItem = nil
    progressEnded()
  }

  /// Sparkle's download error (2001) also stands for a feed it couldn't fetch, so
  /// the code alone can't tell: what fails after an update was found is that update.
  private func failure(_ error: Error) -> CheckOutcome {
    return foundItem == nil ? .failed(error) : .downloadFailed(error)
  }

  private func completeChecks(outcome: CheckOutcome) {
    let completions = checkCompletions
    checkCompletions = []
    completions.forEach { $0(outcome) }
  }
}

/// Answers Sparkle without a window for a check the user started: Settings
/// shows its stages. Everything else, such as an update that waits for the
/// user's password after a background download, keeps Sparkle's own windows.
final class SparkleUserDriver: SPUStandardUserDriver {
  weak var updater: SparkleUpdater?
  var userStarted = false
  /// Sparkle's own window has the update until the update cycle ends. Sparkle may
  /// hold that window back until the user returns to the app.
  var showsOwnWindow = false

  private var received: UInt64 = 0
  private var total: UInt64 = 0
  private var reportedPercent: UInt64 = 0

  override func showUserInitiatedUpdateCheck(cancellation: @escaping () -> Void) {
    guard userStarted else { return super.showUserInitiatedUpdateCheck(cancellation: cancellation) }
  }

  override func showUpdateFound(
    with appcastItem: SUAppcastItem,
    state: SPUUserUpdateState,
    reply: @escaping (SPUUserUpdateChoice) -> Void
  ) {
    guard userStarted else {
      showsOwnWindow = true
      updater?.handedToSparkleWindow()
      return super.showUpdateFound(with: appcastItem, state: state, reply: reply)
    }
    switch state.stage {
    case .notDownloaded, .downloaded:
      reply(.install)
    // An installer from before this launch already waits, so installing now would quit the app.
    case .installing:
      updater?.updateReady(installNow: { reply(.install) })
    @unknown default:
      reply(.dismiss)
    }
  }

  override func showUpdateReleaseNotes(with downloadData: SPUDownloadData) {
    guard userStarted else { return super.showUpdateReleaseNotes(with: downloadData) }
  }

  override func showUpdateReleaseNotesFailedToDownloadWithError(_ error: Error) {
    guard userStarted else { return super.showUpdateReleaseNotesFailedToDownloadWithError(error) }
  }

  override func showUpdateNotFoundWithError(_ error: Error, acknowledgement: @escaping () -> Void) {
    guard userStarted else { return super.showUpdateNotFoundWithError(error, acknowledgement: acknowledgement) }
    acknowledgement()
  }

  override func showUpdaterError(_ error: Error, acknowledgement: @escaping () -> Void) {
    guard userStarted else { return super.showUpdaterError(error, acknowledgement: acknowledgement) }
    acknowledgement()
  }

  override func showDownloadInitiated(cancellation: @escaping () -> Void) {
    guard userStarted else { return super.showDownloadInitiated(cancellation: cancellation) }
  }

  override func showDownloadDidReceiveExpectedContentLength(_ expectedContentLength: UInt64) {
    guard userStarted else {
      return super.showDownloadDidReceiveExpectedContentLength(expectedContentLength)
    }
    received = 0
    total = expectedContentLength
    reportedPercent = 0
  }

  override func showDownloadDidReceiveData(ofLength length: UInt64) {
    guard userStarted else { return super.showDownloadDidReceiveData(ofLength: length) }
    received += length
    guard total > 0, received * 100 / total > reportedPercent else { return }
    reportedPercent = received * 100 / total
    updater?.downloadAdvanced(received: received, total: total)
  }

  override func showDownloadDidStartExtractingUpdate() {
    guard userStarted else { return super.showDownloadDidStartExtractingUpdate() }
  }

  override func showExtractionReceivedProgress(_ progress: Double) {
    guard userStarted else { return super.showExtractionReceivedProgress(progress) }
  }

  override func showReady(toInstallAndRelaunch reply: @escaping (SPUUserUpdateChoice) -> Void) {
    guard userStarted else { return super.showReady(toInstallAndRelaunch: reply) }
    updater?.updateReady(installNow: { reply(.install) })
  }

  override func showInstallingUpdate(
    withApplicationTerminated applicationTerminated: Bool,
    retryTerminatingApplication: @escaping () -> Void
  ) {
    guard userStarted else {
      return super.showInstallingUpdate(
        withApplicationTerminated: applicationTerminated,
        retryTerminatingApplication: retryTerminatingApplication
      )
    }
  }

  override func showUpdateInstalledAndRelaunched(_ relaunched: Bool, acknowledgement: @escaping () -> Void) {
    guard userStarted else {
      return super.showUpdateInstalledAndRelaunched(relaunched, acknowledgement: acknowledgement)
    }
    acknowledgement()
  }

  override func dismissUpdateInstallation() {
    guard userStarted else { return super.dismissUpdateInstallation() }
  }

  override func showUpdateInFocus() {
    guard userStarted else { return super.showUpdateInFocus() }
  }
}
