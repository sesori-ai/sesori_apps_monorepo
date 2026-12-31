import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show DesktopUpdateCheckResult, DesktopUpdateVersion;

import "../foundation/desktop_automatic_updates.dart";
import "../foundation/models/desktop_install_kind.dart";
import "../foundation/models/desktop_update_check_outcome.dart";
import "../foundation/models/desktop_update_progress.dart";
import "../foundation/models/desktop_update_state.dart";
import "../repositories/desktop_instance_repository.dart";
import "../repositories/desktop_update_repository.dart";

/// Layer-3 owner of the update state, the automatic-updates toggle, the one
/// check trigger, and the install kind's restart-to-update step.
@lazySingleton
class DesktopUpdateService._create({
  required final DesktopUpdateRepository _updateRepository,
  required final DesktopInstanceRepository _instanceRepository,
}) {
  new({
    required DesktopUpdateRepository updateRepository,
    required DesktopInstanceRepository instanceRepository,
  }) : this._create(
         updateRepository: updateRepository,
         instanceRepository: instanceRepository,
       );

  static const Duration checkInterval = Duration(hours: 6);

  late final BehaviorSubject<DesktopUpdateState> _states = BehaviorSubject<DesktopUpdateState>.seeded(
    _updateRepository.initialState(),
  );
  final BehaviorSubject<DesktopAutomaticUpdates> _automaticUpdates = BehaviorSubject<DesktopAutomaticUpdates>.seeded(
    DesktopAutomaticUpdates.enabled,
  );
  final BehaviorSubject<DesktopUpdateProgress?> _progress = BehaviorSubject<DesktopUpdateProgress?>.seeded(null);
  Timer? _checkTimer;
  final PublishSubject<void> _remoteRestartRequests = PublishSubject<void>();
  Future<DesktopUpdateCheckOutcome>? _runningCheck;
  StreamSubscription<DesktopUpdateState>? _sparkleSubscription;
  StreamSubscription<DesktopUpdateProgress?>? _progressSubscription;

  DesktopInstallKind get installKind => _updateRepository.installKind;

  /// The version this process runs; null for a source build.
  DesktopUpdateVersion? get runningVersion => _updateRepository.runningVersion();

  ValueStream<DesktopUpdateState> get states => _states.stream;

  DesktopUpdateState get currentState => _states.value;

  /// How far a newer version is on its way to Ready, whether the user or the
  /// background trigger started the check; null when none is.
  ValueStream<DesktopUpdateProgress?> get progress => _progress.stream;

  ValueStream<DesktopAutomaticUpdates> get automaticUpdates => _automaticUpdates.stream;

  DesktopAutomaticUpdates get currentAutomaticUpdates => _automaticUpdates.value;

  /// Each "Check for Updates…" chosen in the macOS app menu.
  Stream<void> get checkRequests => _updateRepository.sparkleCheckRequests;

  /// Each "Restart to Update" chosen in the macOS app menu;
  /// only a started Sparkle emits those. `BridgeControlCubit` asks first when
  /// the restart stops something.
  Stream<void> get restartRequests => _updateRepository.sparkleRestartRequests;

  /// Each restart a client asked for through the supervised bridge while an
  /// update was ready. The client asked its user already.
  Stream<void> get remoteRestartRequests => _remoteRestartRequests.stream;

  /// A client asked, through the supervised bridge, to restart into the ready
  /// update. Dropped unless an update is ready, so Desktop only ever restarts
  /// into one it verified.
  void requestRemoteRestart() {
    if (_states.value is! DesktopUpdateReady) {
      logw("Dropping a remote restart request: no update is ready");
      return;
    }
    _remoteRestartRequests.add(null);
  }

  bool get _canCheck => installKind != DesktopInstallKind.development;

  /// Sparkle schedules its own background checks; the other engines share this
  /// service's timer.
  bool get _ownsCheckTimer => switch (installKind) {
    DesktopInstallKind.linuxPackage || DesktopInstallKind.velopack => true,
    DesktopInstallKind.macosSparkle || DesktopInstallKind.development => false,
  };

  Future<void> start() async {
    _progressSubscription = _updateRepository.progress.listen(_progress.add);
    try {
      _automaticUpdates.add(await _instanceRepository.readAutomaticUpdates());
    } on Object catch (error, stackTrace) {
      logw("Failed to read the desktop automatic-updates preference; using enabled", error, stackTrace);
    }
    if (installKind == DesktopInstallKind.macosSparkle) {
      await _startSparkle();
    }
    _scheduleBackgroundChecks();
  }

  Future<void> _startSparkle() async {
    _sparkleSubscription = _updateRepository.sparkleDownloads.listen(_states.add);
    try {
      await _updateRepository.startSparkle(automaticChecks: _automaticUpdates.value.isEnabled);
    } on Object catch (error, stackTrace) {
      logw("Failed to start Sparkle; macOS updates stay idle", error, stackTrace);
    }
  }

  Future<void> setAutomaticUpdates({required DesktopAutomaticUpdates preference}) async {
    if (preference == _automaticUpdates.value) {
      return;
    }
    await _instanceRepository.writeAutomaticUpdates(preference: preference);
    _automaticUpdates.add(preference);
    if (installKind == DesktopInstallKind.macosSparkle) {
      await _updateRepository.setSparkleAutomaticChecks(enabled: preference.isEnabled);
    }
    _scheduleBackgroundChecks();
  }

  /// The single check: the background trigger and "Check for updates" share
  /// it, and a check that starts while one runs (a Velopack download can take
  /// minutes) joins it. A failure keeps the current state and is only logged.
  /// [userStarted] says someone at this computer waits for it, so Sparkle hurries
  /// and may ask for a password.
  Future<DesktopUpdateCheckOutcome> check({required bool userStarted}) {
    if (!_canCheck) {
      return Future<DesktopUpdateCheckOutcome>.value(DesktopUpdateCheckOutcome.checkFailed);
    }
    return _runningCheck ??= _check(userStarted: userStarted).whenComplete(() {
      _runningCheck = null;
      _progress.add(null);
    });
  }

  Future<DesktopUpdateCheckOutcome> _check({required bool userStarted}) async {
    try {
      if (installKind == DesktopInstallKind.macosSparkle) {
        // Sparkle reports a downloaded update on its own stream.
        return await _updateRepository.checkSparkle(userStarted: userStarted);
      }
      _states.add(await _updateRepository.check());
      return DesktopUpdateCheckOutcome.finished;
    } on Object catch (error, stackTrace) {
      logw("Failed to check for desktop updates", error, stackTrace);
      return _progress.value == null ? DesktopUpdateCheckOutcome.checkFailed : DesktopUpdateCheckOutcome.downloadFailed;
    }
  }

  /// A check a client asked for through the supervised bridge. Nobody may be
  /// at this computer, so it avoids the interactive path: a Sparkle install
  /// that would need an administrator's authorization answers
  /// [DesktopUpdateCheckResult.needsAuthorization] at once, without checking
  /// or downloading, and a failing probe answers the same. Otherwise it runs
  /// (or joins) the one shared [check].
  Future<DesktopUpdateCheckResult> checkForRemote() async {
    if (_states.value is DesktopUpdateReady) {
      return DesktopUpdateCheckResult.ready;
    }
    switch (installKind) {
      case DesktopInstallKind.development:
        return DesktopUpdateCheckResult.developmentBuild;
      case DesktopInstallKind.macosSparkle:
        if (await _sparkleInstallNeedsAuthorization()) {
          return DesktopUpdateCheckResult.needsAuthorization;
        }
      case DesktopInstallKind.velopack || DesktopInstallKind.linuxPackage:
        break;
    }
    final DesktopUpdateCheckOutcome outcome = await check(userStarted: false);
    if (_states.value is DesktopUpdateReady) {
      return DesktopUpdateCheckResult.ready;
    }
    if (outcome != DesktopUpdateCheckOutcome.finished) {
      return DesktopUpdateCheckResult.failed;
    }
    return switch (installKind) {
      DesktopInstallKind.linuxPackage => DesktopUpdateCheckResult.systemManaged,
      DesktopInstallKind.macosSparkle || DesktopInstallKind.velopack => DesktopUpdateCheckResult.upToDate,
      DesktopInstallKind.development => DesktopUpdateCheckResult.developmentBuild,
    };
  }

  Future<bool> _sparkleInstallNeedsAuthorization() async {
    try {
      return await _updateRepository.sparkleInstallNeedsAuthorization();
    } on Object catch (error, stackTrace) {
      logw("Failed to probe whether installing needs authorization; assuming it does", error, stackTrace);
      return true;
    }
  }

  /// Checks now and then every [checkInterval] while the toggle is on.
  void _scheduleBackgroundChecks() {
    _checkTimer?.cancel();
    _checkTimer = null;
    if (!_ownsCheckTimer || !_automaticUpdates.value.isEnabled) {
      return;
    }
    unawaited(check(userStarted: false));
    _checkTimer = Timer.periodic(checkInterval, (_) => unawaited(check(userStarted: false)));
  }

  /// Records the version this restart leaves from, for [takeUpdatedVersion],
  /// then runs the install kind's restart-to-update step before the helper
  /// stops.
  Future<void> prepareRestartToUpdate() async {
    await _recordLeavingVersion();
    switch (_updateRepository.installKind) {
      case DesktopInstallKind.linuxPackage:
        await _updateRepository.relaunchInstalledPackage();
      // Velopack and Sparkle apply after the helper stops, in applyDownloadedUpdate.
      case DesktopInstallKind.macosSparkle || DesktopInstallKind.velopack || DesktopInstallKind.development:
        return;
    }
  }

  /// Records the running version for [takeUpdatedVersion]. Failing to record
  /// is only logged: the update matters more than saying so after it.
  Future<void> _recordLeavingVersion() async {
    final version = runningVersion;
    if (version == null) return;
    try {
      await _instanceRepository.writeRestartedFrom(version: version);
    } on Object catch (error, stackTrace) {
      logw("Failed to record the version an update leaves from", error, stackTrace);
    }
  }

  /// The version this launch updated to, when a restart to update, or a quit
  /// that installed a downloaded update, recorded another one before it; null
  /// on an ordinary launch or after an exit that came back on the same
  /// version. Answers once: the record goes.
  Future<DesktopUpdateVersion?> takeUpdatedVersion() async {
    final restartedFrom = await _instanceRepository.readRestartedFrom();
    if (restartedFrom == null) return null;
    try {
      await _instanceRepository.clearRestartedFrom();
    } on Object catch (error, stackTrace) {
      logw("Failed to clear the version a restart to update left from", error, stackTrace);
    }
    final running = runningVersion;
    return running != restartedFrom ? running : null;
  }

  /// Runs after the helper stopped. A Ready Velopack install starts the
  /// updater, which installs the downloaded package silently once this process
  /// exits and, with [restart], opens the new version. Sparkle installs on
  /// normal termination by itself; with [restart] it installs now and relaunches.
  /// A quit that hands the update over records the version it leaves from, so
  /// the next launch says it updated; a restart recorded it already in
  /// [prepareRestartToUpdate].
  Future<void> applyDownloadedUpdate({required bool restart}) async {
    if (_states.value is! DesktopUpdateReady) {
      return;
    }
    switch (installKind) {
      case DesktopInstallKind.velopack:
        await _updateRepository.applyDownloadedUpdate(restart: restart);
        if (!restart) {
          await _recordLeavingVersion();
        }
      case DesktopInstallKind.macosSparkle when restart:
        await _updateRepository.installSparkleUpdateAndRelaunch();
      case DesktopInstallKind.macosSparkle:
        await _recordLeavingVersion();
      case DesktopInstallKind.linuxPackage || DesktopInstallKind.development:
        return;
    }
  }

  @disposeMethod
  Future<void> dispose() async {
    _checkTimer?.cancel();
    await _sparkleSubscription?.cancel();
    await _progressSubscription?.cancel();
    await _remoteRestartRequests.close();
    await _automaticUpdates.close();
    await _progress.close();
    await _states.close();
  }
}
