/// An update Sparkle has downloaded and verified: the appcast's display
/// version and its `sparkle:version`, which is the build number.
class const SparkleDownloadedUpdate({required final String version, required final int buildNumber});

/// A stage of the update Sparkle found, before it is a [SparkleDownloadedUpdate].
sealed class const SparkleUpdateStage({required final String version, required final int buildNumber});

/// It downloads. [bytes] is null in a background check, whose bytes Sparkle
/// doesn't tell.
final class const SparkleUpdateDownloading({
  required super.version,
  required super.buildNumber,
  required final ({int received, int total})? bytes,
}) extends SparkleUpdateStage;

/// It has downloaded; Sparkle verifies and unpacks it.
final class const SparkleUpdatePreparing({required super.version, required super.buildNumber})
    extends SparkleUpdateStage;

/// The user closed the password prompt an update needs.
class const SparkleUpdateCancelledException({required final Exception cause}) implements Exception;

/// Sparkle found an update but couldn't download, verify or unpack it.
class const SparkleUpdateDownloadException({required final Exception cause}) implements Exception;

/// Layer-0 seam over Sparkle in the macOS runner. Sparkle schedules its own
/// background checks, downloads silently and verifies each update's EdDSA
/// signature against the runner's `SUPublicEDKey`; normal updates show no
/// Sparkle UI. The runner also adds "Check for Updates…" to the app menu.
abstract interface class SparkleUpdateEngine() {
  /// Starts Sparkle on [feedUri]. Runs once, before any other call.
  Future<void> start({required Uri feedUri, required bool automaticChecks});

  Future<void> setAutomaticChecks({required bool enabled});

  /// Checks once and completes when Sparkle's update cycle ends; throws when it
  /// failed, [SparkleUpdateDownloadException] when only the found update did, and
  /// [SparkleUpdateCancelledException] when the user called it off or Sparkle's
  /// own window asks them about the update.
  /// A newer update downloads silently and appears on [downloadedUpdates]
  /// before this completes. A check the user started downloads at normal
  /// priority, tells its bytes and may ask for a password; otherwise it runs in
  /// the background.
  Future<void> checkNow({required bool userStarted});

  /// How far the update that any check found is; null once it is ready, failed
  /// or waits for an answer in Sparkle's own window.
  Stream<SparkleUpdateStage?> get stages;

  /// Whether installing an update into this app would need an administrator's
  /// authorization, so Sparkle would ask for it interactively. Mirrors
  /// Sparkle's own `SPUSystemNeedsAuthorizationAccessForBundlePath`, failing
  /// closed: the runner answers true whenever its probe can't tell.
  Future<bool> installNeedsAuthorization();

  /// Each update Sparkle has downloaded and verified. It installs when the
  /// app terminates normally.
  Stream<SparkleDownloadedUpdate> get downloadedUpdates;

  /// Each "Restart to Update" chosen in the app menu.
  Stream<void> get restartRequests;

  /// Each "Check for Updates…" chosen in the app menu.
  Stream<void> get checkRequests;

  /// Installs the downloaded update now. Sparkle then asks the app to quit and
  /// opens the new version once it has exited.
  Future<void> installAndRelaunch();
}
