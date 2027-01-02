import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show DesktopUpdateVersion;

import "../api/desktop_relaunch_api.dart";
import "../api/desktop_update_feed_api.dart";
import "../api/velopack_update_api.dart";
import "../foundation/models/desktop_bundle_identity.dart";
import "../foundation/models/desktop_install_kind.dart";
import "../foundation/models/desktop_release_channel.dart";
import "../foundation/models/desktop_update_check_outcome.dart";
import "../foundation/models/desktop_update_progress.dart";
import "../foundation/models/desktop_update_state.dart";
import "../foundation/platform/installed_desktop_bundle_source.dart";
import "../foundation/platform/sparkle_update_engine.dart";
import "desktop_update_feed_validator.dart";

/// Layer-2 update engine for this install kind: Sparkle on macOS, Velopack on
/// Windows and AppImage, and the package manager for DEB and RPM.
@lazySingleton
class DesktopUpdateRepository._create({
  required final InstalledDesktopBundleSource _bundleSource,
  required final DesktopRelaunchApi _relaunchApi,
  required final DesktopUpdateFeedApi _feedApi,
  required final DesktopUpdateFeedValidator _feedValidator,
  required final VelopackUpdateApi _velopackApi,
  required final SparkleUpdateEngine _sparkleEngine,
}) {
  new({
    required InstalledDesktopBundleSource bundleSource,
    required DesktopRelaunchApi relaunchApi,
    required DesktopUpdateFeedApi feedApi,
    required DesktopUpdateFeedValidator feedValidator,
    required VelopackUpdateApi velopackApi,
    required SparkleUpdateEngine sparkleEngine,
  }) : this._create(
         bundleSource: bundleSource,
         relaunchApi: relaunchApi,
         feedApi: feedApi,
         feedValidator: feedValidator,
         velopackApi: velopackApi,
         sparkleEngine: sparkleEngine,
       );

  /// Synchronous, so a stage is known before the check it belongs to ends.
  final StreamController<DesktopUpdateProgress> _velopackProgress = StreamController<DesktopUpdateProgress>.broadcast(
    sync: true,
  );

  late final DesktopInstallKind installKind = DesktopInstallKind.resolve(
    compiledIdentity: _bundleSource.compiledIdentity,
    isAppImage: _bundleSource.isAppImage,
  );

  /// The version this process runs, as an update to it would be named; null
  /// for a source build.
  DesktopUpdateVersion? runningVersion() => switch (_bundleSource.compiledIdentity) {
    final DesktopBundleIdentity identity => DesktopUpdateVersion(
      version: identity.version,
      internalBuildNumber: _bundleSource.channel == DesktopReleaseChannel.internal ? identity.buildNumber : null,
    ),
    null => null,
  };

  /// The state before any check has run.
  DesktopUpdateState initialState() => switch (installKind) {
    DesktopInstallKind.linuxPackage => const DesktopUpdateManagedBySystem(),
    DesktopInstallKind.velopack || DesktopInstallKind.macosSparkle => const DesktopUpdateIdle(),
    DesktopInstallKind.development => const DesktopUpdateUnavailable(
      reason: DesktopUpdateUnavailableReason.developmentBuild,
    ),
  };

  /// One check of the Linux package or Velopack engine. Throws on any failure.
  /// [progress] follows a newer version from being found until it is ready.
  Future<DesktopUpdateState> check() async => switch ((installKind, _bundleSource.compiledIdentity)) {
    (DesktopInstallKind.linuxPackage, _) => _readInstalledPackageState(),
    (DesktopInstallKind.velopack, final DesktopBundleIdentity identity) => await _checkVelopack(identity: identity),
    _ => initialState(),
  };

  /// How far the newer version a check found is; Sparkle also reports null
  /// once there is none on its way.
  Stream<DesktopUpdateProgress?> get progress => switch (installKind) {
    DesktopInstallKind.macosSparkle => _sparkleProgress,
    DesktopInstallKind.velopack ||
    DesktopInstallKind.linuxPackage ||
    DesktopInstallKind.development => _velopackProgress.stream,
  };

  Future<void> relaunchInstalledPackage() => _relaunchApi.relaunchInstalledPackage();

  /// Ready for each update Sparkle has downloaded and verified.
  Stream<DesktopUpdateState> get sparkleDownloads => _sparkleEngine.downloadedUpdates.map(
    (update) => _ready(version: update.version, buildNumber: update.buildNumber),
  );

  Stream<DesktopUpdateProgress?> get _sparkleProgress => _sparkleEngine.stages.map(
    (stage) => switch (stage) {
      SparkleUpdateDownloading(:final version, :final buildNumber, :final bytes) => DesktopUpdateDownloading(
        version: version,
        internalBuildNumber: _internalBuildNumber(buildNumber: buildNumber),
        bytes: switch (bytes) {
          (:final received, :final total) => DesktopUpdateDownloadBytes(received: received, total: total),
          null => null,
        },
      ),
      SparkleUpdatePreparing(:final version, :final buildNumber) => DesktopUpdatePreparing(
        version: version,
        internalBuildNumber: _internalBuildNumber(buildNumber: buildNumber),
      ),
      null => null,
    },
  );

  /// Each "Restart to Update" chosen in the macOS app menu.
  Stream<void> get sparkleRestartRequests => _sparkleEngine.restartRequests;

  /// Each "Check for Updates…" chosen in the macOS app menu.
  Stream<void> get sparkleCheckRequests => _sparkleEngine.checkRequests;

  /// Starts Sparkle on this install's appcast; Sparkle schedules its own checks.
  Future<void> startSparkle({required bool automaticChecks}) => switch (_bundleSource.compiledIdentity) {
    final DesktopBundleIdentity identity => _sparkleEngine.start(
      feedUri: _feedApi.appcastUri(identity: identity),
      automaticChecks: automaticChecks,
    ),
    null => throw StateError("A source build has no update feed"),
  };

  Future<void> setSparkleAutomaticChecks({required bool enabled}) =>
      _sparkleEngine.setAutomaticChecks(enabled: enabled);

  /// Completes when Sparkle's check ends, throwing when the check itself failed.
  /// Sparkle reports a downloaded update on [sparkleDownloads], not here.
  Future<DesktopUpdateCheckOutcome> checkSparkle({required bool userStarted}) async {
    try {
      await _sparkleEngine.checkNow(userStarted: userStarted);
      return DesktopUpdateCheckOutcome.finished;
    } on SparkleUpdateCancelledException {
      return DesktopUpdateCheckOutcome.cancelled;
    } on SparkleUpdateDownloadException catch (error, stackTrace) {
      logw("Failed to download the update Sparkle found", error.cause, stackTrace);
      return DesktopUpdateCheckOutcome.downloadFailed;
    }
  }

  /// Whether installing a Sparkle update needs an administrator's
  /// authorization (see [SparkleUpdateEngine.installNeedsAuthorization]).
  Future<bool> sparkleInstallNeedsAuthorization() => _sparkleEngine.installNeedsAuthorization();

  Future<void> installSparkleUpdateAndRelaunch() => _sparkleEngine.installAndRelaunch();

  /// Starts Velopack's updater for the downloaded package; it installs once this process exits.
  Future<void> applyDownloadedUpdate({required bool restart}) => _velopackApi.applyPendingRelease(restart: restart);

  /// Ready once the package manager has installed a different bundle than the
  /// one this process is running.
  DesktopUpdateState _readInstalledPackageState() {
    final DesktopBundleIdentity installed = _bundleSource.readInstalledIdentity();
    if (installed == _bundleSource.compiledIdentity) {
      return const DesktopUpdateManagedBySystem();
    }
    return _ready(version: installed.version, buildNumber: installed.buildNumber);
  }

  /// Ready once Velopack holds a verified newer package. Fetches the signed
  /// feed and verifies it on every check, so a build published while an older
  /// one waits replaces it; the package downloads only when Velopack's own
  /// check names one newer than the running version that is not already waiting.
  /// A waiting package stays Ready when the refresh fails.
  Future<DesktopUpdateState> _checkVelopack({required DesktopBundleIdentity identity}) async {
    final String? pendingVersion = await _velopackApi.readPendingVersion();
    try {
      return await _refreshVelopack(identity: identity, pendingVersion: pendingVersion);
    } on Object catch (error, stackTrace) {
      if (pendingVersion == null) {
        rethrow;
      }
      logw("Failed to refresh the desktop update feed; keeping the waiting update", error, stackTrace);
      return _velopackReady(packVersion: pendingVersion);
    }
  }

  Future<DesktopUpdateState> _refreshVelopack({
    required DesktopBundleIdentity identity,
    required String? pendingVersion,
  }) async {
    final DesktopUpdateFeed feed = await _feedApi.fetchFeed(identity: identity);
    await _feedValidator.verify(feed: feed);
    final VelopackStagedRelease? release = await _velopackApi.stageFeed(feed: feed.bytes);
    if (release == null || release.version == pendingVersion) {
      return switch (pendingVersion) {
        final String version => _velopackReady(packVersion: version),
        null => const DesktopUpdateIdle(),
      };
    }
    final DesktopUpdateReady(:version, :internalBuildNumber) = _velopackReady(packVersion: release.version);
    _velopackProgress.add(
      DesktopUpdateDownloading(version: version, internalBuildNumber: internalBuildNumber, bytes: null),
    );
    await _feedApi.downloadPackage(
      identity: identity,
      fileName: release.fileName,
      destination: await _velopackApi.stagedPackageFile(release: release),
      onProgress: ({required received, required total}) => _velopackProgress.add(
        DesktopUpdateDownloading(
          version: version,
          internalBuildNumber: internalBuildNumber,
          bytes: DesktopUpdateDownloadBytes(received: received, total: total),
        ),
      ),
    );
    _velopackProgress.add(DesktopUpdatePreparing(version: version, internalBuildNumber: internalBuildNumber));
    return _velopackReady(packVersion: await _velopackApi.downloadStagedRelease());
  }

  /// Internal Velopack packages carry the build in their SemVer, as
  /// `<version>-internal.<build>`; stable ones are the plain version.
  DesktopUpdateReady _velopackReady({required String packVersion}) =>
      switch (_internalPackVersion.firstMatch(packVersion)?.groups(<int>[1, 2])) {
        [final String version?, final String build?] => _ready(version: version, buildNumber: int.parse(build)),
        _ => DesktopUpdateReady(version: packVersion, internalBuildNumber: null),
      };

  DesktopUpdateReady _ready({required String version, required int buildNumber}) => DesktopUpdateReady(
    version: version,
    internalBuildNumber: _internalBuildNumber(buildNumber: buildNumber),
  );

  @disposeMethod
  Future<void> dispose() => _velopackProgress.close();

  int? _internalBuildNumber({required int buildNumber}) =>
      _bundleSource.channel == DesktopReleaseChannel.internal ? buildNumber : null;

  static final RegExp _internalPackVersion = RegExp(r"^(.+)-internal\.(\d+)$");
}
