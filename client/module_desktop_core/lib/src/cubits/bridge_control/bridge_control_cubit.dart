import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../foundation/bridge_process_desired_state.dart";
import "../../foundation/models/desktop_update_state.dart";
import "../../foundation/platform/desktop_application_terminator.dart";
import "../../foundation/platform/launch_at_login.dart";
import "../../foundation/platform/system_tray.dart";
import "../../foundation/platform/window_host.dart";
import "../../orchestration/desktop_bridge_takeover_orchestrator.dart";
import "../../orchestration/desktop_exit_orchestrator.dart";
import "../../repositories/bridge_process_log_repository.dart";
import "../../services/bridge_process_service.dart";
import "../../services/bridge_process_state.dart";
import "../../services/desktop_instance_service.dart";
import "../../services/desktop_relay_connection_service.dart";
import "../../services/desktop_restart_impact_service.dart";
import "../../services/desktop_update_service.dart";
import "../../services/window_bounds_service.dart";
import "../../trackers/bridge_control_status.dart";
import "../../trackers/bridge_status_tracker.dart";
import "../../trackers/desktop_logout_tracker.dart";
import "bridge_control_state.dart";

/// What a restart into the update loses: in the bridge, null when it couldn't
/// say, and the files in unsent messages of this app. [whenIdle] is whether it
/// can wait instead, which the bridge has to do.
typedef DesktopRestartQuestion = ({
  RestartImpact? impact,
  bool impactIncomplete,
  int unsentFileCount,
  WhenIdleRestart whenIdle,
});

/// A stopped bridge has nothing a restart could stop.
const _nothingStops = RestartImpact(
  commandCount: 0,
  commandNames: [],
  subAgentCount: 0,
  subAgentsResumable: true,
  requestCount: 0,
  secretCount: 0,
  scheduledJobCount: 0,
  scheduledJobNames: [],
  unseenPluginIds: [],
  agentTurnRunning: false,
);

/// The status line and its optional secondary text.
typedef _StatusText = ({String label, String? detail});

/// Layer-4 owner of desktop bridge tray/window controls and lifecycle commands.
///
/// Platform adapters only render [SystemTrayMenu], emit typed events, and
/// perform native window operations. This cubit derives presentation from
/// Layer-2/3 snapshots, sequences bridge and launch-at-login actions, applies
/// hidden-startup tray fallback, and exits only after expected bridge teardown
/// succeeds.
class BridgeControlCubit._create({
  required final BridgeProcessService _processService,
  required final BridgeStatusTracker _statusTracker,
  required final SystemTray _systemTray,
  required final WindowHost _windowHost,
  required final WindowBoundsService _windowBoundsService,
  required final DesktopApplicationTerminator _applicationTerminator,
  required final BridgeProcessLogRepository _logRepository,
  required final DesktopInstanceService _instanceService,
  required final DesktopRelayConnectionService _relayConnectionService,
  required final DesktopBridgeTakeoverOrchestrator _takeoverOrchestrator,
  required final DesktopLogoutTracker _logoutTracker,
  required final UrlLauncher _urlLauncher,
  required final LaunchAtLogin _launchAtLogin,
  required final DesktopUpdateService _updateService,
  required final DesktopExitOrchestrator _exitOrchestrator,
  required final DesktopRestartImpactService _restartImpactService,
  required final bool _hiddenLaunch,
}) extends Cubit<BridgeControlState> {
  new({
    required BridgeProcessService processService,
    required BridgeStatusTracker statusTracker,
    required SystemTray systemTray,
    required WindowHost windowHost,
    required WindowBoundsService windowBoundsService,
    required DesktopApplicationTerminator applicationTerminator,
    required BridgeProcessLogRepository logRepository,
    required DesktopInstanceService instanceService,
    required DesktopRelayConnectionService relayConnectionService,
    required DesktopBridgeTakeoverOrchestrator takeoverOrchestrator,
    required DesktopLogoutTracker logoutTracker,
    required UrlLauncher urlLauncher,
    required LaunchAtLogin launchAtLogin,
    required DesktopUpdateService updateService,
    required DesktopExitOrchestrator exitOrchestrator,
    required DesktopRestartImpactService restartImpactService,
    required bool hiddenLaunch,
  }) : this._create(
         processService: processService,
         statusTracker: statusTracker,
         systemTray: systemTray,
         windowHost: windowHost,
         windowBoundsService: windowBoundsService,
         applicationTerminator: applicationTerminator,
         logRepository: logRepository,
         instanceService: instanceService,
         relayConnectionService: relayConnectionService,
         takeoverOrchestrator: takeoverOrchestrator,
         logoutTracker: logoutTracker,
         urlLauncher: urlLauncher,
         launchAtLogin: launchAtLogin,
         updateService: updateService,
         exitOrchestrator: exitOrchestrator,
         restartImpactService: restartImpactService,
         hiddenLaunch: hiddenLaunch,
       );

  this
    : super(
        BridgeControlState(
          trayAvailability: SystemTrayAvailability.initializing,
          activity: _logoutTracker.status.locksBridgeControls
              ? BridgeControlActivity.signingOut
              : BridgeControlActivity.idle,
          statusLabel: _statusText(processState: _processService.state, status: _statusTracker.status).label,
          statusDetail: _statusText(processState: _processService.state, status: _statusTracker.status).detail,
          processState: _processService.state,
          desiredState: _processService.desiredState,
          toggleTarget: _toggleTarget(
            processState: _processService.state,
            desiredState: _processService.desiredState,
          ),
          launchAtLoginEnabled: false,
          controlStatus: _statusTracker.status,
          updateState: _updateService.currentState,
          otherBridgeSurvived: false,
          stoppingCommandCount: 0,
        ),
      );

  StreamSubscription<BridgeProcessState>? _processSubscription;
  StreamSubscription<BridgeControlStatus>? _statusSubscription;
  StreamSubscription<SystemTrayCommand>? _commandSubscription;
  StreamSubscription<WindowHostEvent>? _windowSubscription;
  StreamSubscription<DesktopLogoutStatus>? _logoutSubscription;
  StreamSubscription<void>? _focusRequestSubscription;
  StreamSubscription<DesktopUpdateState>? _updateSubscription;
  StreamSubscription<void>? _restartRequestSubscription;
  StreamSubscription<void>? _remoteRestartRequestSubscription;
  StreamSubscription<void>? _checkRequestSubscription;
  int _stoppingCommandCount = 0;
  bool _helperOnline = false;
  final StreamController<DesktopRestartQuestion> _restartQuestions = StreamController.broadcast();
  SystemTrayAvailability _trayAvailability = SystemTrayAvailability.initializing;
  BridgeControlActivity _activity = BridgeControlActivity.idle;
  DesktopLogoutStatus _logoutStatus = DesktopLogoutStatus.idle;
  bool _quitAfterActivity = false;

  // Another bridge on this computer is being ended because the user turned the
  // bridge off, or it runs although this one is off.
  bool _otherBridgeRuns = false;
  bool _otherBridgeSurvived = false;

  /// How long after Off the app looks once more for another bridge: a service
  /// may start it again.
  static const Duration otherBridgeLookDelay = Duration(seconds: 20);
  Timer? _otherBridgeLookTimer;
  Future<void> _otherBridgeLook = Future<void>.value();
  bool _launchAtLoginEnabled = false;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) {
      throw StateError("BridgeControlCubit is already initialized");
    }
    _initialized = true;
    _helperOnline = _statusTracker.status.helperOnline;
    _processSubscription = _processService.states.listen((_) => _rebuildMenu());
    _statusSubscription = _statusTracker.statusStream.listen((_) => _onStatusChange());
    _commandSubscription = _systemTray.commands.listen((command) => _onCommand(command: command));
    _windowSubscription = _windowHost.events.listen((event) => _onWindowEvent(event: event));
    _logoutSubscription = _logoutTracker.statuses.listen(_onLogoutStatus);
    _focusRequestSubscription = _instanceService.focusRequests.listen((_) => unawaited(showWindow()));
    _updateSubscription = _updateService.states.listen((_) => _rebuildMenu());
    // The shell opens Settings on the update row, which joins this check. It
    // starts here because a signed-out window has no Settings.
    _checkRequestSubscription = _updateService.checkRequests.listen((_) {
      unawaited(showWindow());
      unawaited(_updateService.check(userStarted: true));
    });
    _restartRequestSubscription = _updateService.restartRequests.listen((_) {
      if (_controlsLocked) {
        // The runner's menu can't see the lock, so a restart requested
        // meanwhile is dropped.
        logi("Ignoring a restart request while desktop controls are locked");
        return;
      }
      unawaited(askToRestartToUpdate());
    });
    _remoteRestartRequestSubscription = _updateService.remoteRestartRequests.listen((_) {
      if (_controlsLocked) {
        // A remote client can't see the lock either.
        logi("Ignoring a restart request while desktop controls are locked");
        return;
      }
      // Asked elsewhere, so this app doesn't know what it stops; the default
      // count leaves commands out of the line.
      unawaited(restartToUpdate());
    });

    await _loadLaunchAtLoginState();
    if (!isClosed) {
      _rebuildMenu(syncTray: false);
    }

    final SystemTrayAvailability availability;
    try {
      availability = await _systemTray.initialize(menu: state.menu);
    } on Object catch (error, stackTrace) {
      logw("System tray initialization failed; keeping the desktop window visible", error, stackTrace);
      if (!isClosed) {
        _trayAvailability = SystemTrayAvailability.unavailable;
        _rebuildMenu(syncTray: false);
        await _showWindowForUnavailableHiddenLaunch();
      }
      return;
    }
    if (isClosed) {
      return;
    }

    _trayAvailability = availability;
    if (!availability.isAvailable) {
      logw("System tray host is unavailable; keeping the desktop window visible");
    }
    _rebuildMenu(syncTray: false);
    if (!availability.isAvailable) {
      await _showWindowForUnavailableHiddenLaunch();
    }
    if (availability.isAvailable) {
      await _setMenu(menu: state.menu);
    }
  }

  void _onCommand({required SystemTrayCommand command}) {
    switch (command) {
      case SystemTrayCommand.openWindow:
        unawaited(showWindow());
      case SystemTrayCommand.toggleBridge:
        if (!_controlsLocked) {
          unawaited(toggleBridge());
        }
      case SystemTrayCommand.takeOver:
        if (!_controlsLocked) {
          unawaited(takeOver());
        }
      case SystemTrayCommand.toggleLaunchAtLogin:
        if (!_controlsLocked) {
          unawaited(toggleLaunchAtLogin());
        }
      case SystemTrayCommand.restartToUpdate:
        if (!_controlsLocked) {
          unawaited(askToRestartToUpdate());
        }
      case SystemTrayCommand.quit:
        if (!_controlsLocked) {
          unawaited(quit());
        }
    }
  }

  void _onWindowEvent({required WindowHostEvent event}) {
    switch (event) {
      case WindowHostEvent.moved || WindowHostEvent.resized:
        return;
      case WindowHostEvent.closeRequested:
        if (_trayAvailability.isAvailable) {
          unawaited(hideWindow());
          return;
        }
        _quitWhenIdle();
      case WindowHostEvent.quitRequested:
        _quitWhenIdle();
    }
  }

  /// Quits now, or after the running lifecycle operation; a running quit
  /// already covers the request.
  void _quitWhenIdle() {
    if (_logoutStatus.locksBridgeControls) {
      _quitAfterActivity = true;
      return;
    }
    switch (_activity) {
      case BridgeControlActivity.idle || BridgeControlActivity.checkingRestart:
        unawaited(quit());
      case BridgeControlActivity.toggling ||
          BridgeControlActivity.signingOut ||
          BridgeControlActivity.configuringLaunchAtLogin:
        _quitAfterActivity = true;
      case BridgeControlActivity.quitting || BridgeControlActivity.restartingToUpdate:
        return;
    }
  }

  void _onLogoutStatus(DesktopLogoutStatus status) {
    _logoutStatus = status;
    if (status.locksBridgeControls) {
      _otherBridgeRuns = false;
      _otherBridgeLookTimer?.cancel();
    }
    _rebuildMenu();
    if (!status.locksBridgeControls && _activity == BridgeControlActivity.idle && _quitAfterActivity) {
      _quitAfterActivity = false;
      _quitWhenIdle();
    }
  }

  bool get _controlsLocked => _activity.locksCommands || _logoutTracker.status.locksBridgeControls;

  /// Reconciles General preferences with the OS without racing a quick toggle.
  Future<void> refreshLaunchAtLogin() async {
    if (isClosed || _controlsLocked) return;
    _activity = BridgeControlActivity.configuringLaunchAtLogin;
    _rebuildMenu();
    try {
      await _loadLaunchAtLoginState();
    } finally {
      if (!isClosed) {
        _activity = BridgeControlActivity.idle;
        _rebuildMenu();
        if (_quitAfterActivity) {
          _quitAfterActivity = false;
          _quitWhenIdle();
        }
      }
    }
  }

  Future<void> _loadLaunchAtLoginState() async {
    try {
      _launchAtLoginEnabled = await _launchAtLogin.isEnabled();
    } on Object catch (error, stackTrace) {
      logw("Failed to read the desktop launch-at-login state", error, stackTrace);
    }
  }

  Future<void> _showWindowForUnavailableHiddenLaunch() async {
    if (_hiddenLaunch) {
      await showWindow();
    }
  }

  BridgeControlActivity get _presentationActivity =>
      _logoutStatus.locksBridgeControls ? BridgeControlActivity.signingOut : _activity;

  Future<void> toggleBridge() {
    final BridgeProcessDesiredState target = _toggleTarget(
      processState: _presentedProcessState,
      desiredState: _processService.desiredState,
    );
    return _setBridgeDesiredState(target: target);
  }

  /// Requests the supervised bridge to be On without applying toggle
  /// semantics. Used when only the local helper needs recovery.
  Future<void> startBridge() => _setBridgeDesiredState(target: BridgeProcessDesiredState.on);

  /// An explicit Stop must not become Start if the helper exits before dispatch.
  /// Another bridge that runs on this computer instead is ended too.
  Future<void> stopBridge() => _setBridgeDesiredState(target: BridgeProcessDesiredState.off);

  /// Recovers both desktop connection owners through their Layer-3 services.
  Future<void> recoverConnection() {
    if (_controlsLocked) {
      return Future<void>.value();
    }
    return Future.wait<void>([
      startBridge(),
      _relayConnectionService.recoverForAuthenticatedDestination(),
    ]);
  }

  Future<void> _setBridgeDesiredState({required BridgeProcessDesiredState target}) async {
    if (_controlsLocked) {
      return;
    }
    _otherBridgeRuns = target == BridgeProcessDesiredState.off && _presentedProcessState is BridgeProcessContention;
    _otherBridgeSurvived = false;
    _otherBridgeLookTimer?.cancel();
    bool survived = true;
    _activity = BridgeControlActivity.toggling;
    _rebuildMenu();
    try {
      await _otherBridgeLook;
      await _instanceService.writeBridgeDesiredState(state: target);
      await switch (target) {
        BridgeProcessDesiredState.on => _processService.start(),
        BridgeProcessDesiredState.off => _processService.stop(),
      };
      if (_otherBridgeRuns) {
        final OtherBridgesExitCode? result = await _processService.checkOtherBridges(end: true);
        _otherBridgeRuns = result != OtherBridgesExitCode.none;
        survived = result != OtherBridgesExitCode.running;
      }
      if (target == BridgeProcessDesiredState.off && !_otherBridgeRuns && !_logoutTracker.status.locksBridgeControls) {
        _otherBridgeLookTimer = Timer(otherBridgeLookDelay, () => _otherBridgeLook = _lookForOtherBridge());
      }
    } on Object catch (error, stackTrace) {
      logw("Desktop bridge lifecycle command failed", error, stackTrace);
    } finally {
      _otherBridgeSurvived = _otherBridgeRuns && survived;
      if (!isClosed) {
        _activity = BridgeControlActivity.idle;
        _rebuildMenu();
        if (_quitAfterActivity) {
          _quitAfterActivity = false;
          _quitWhenIdle();
        }
      }
    }
  }

  /// Ends nothing. A command given meanwhile waits for it, as a starting bridge
  /// would take it for another one, and makes its answer obsolete.
  Future<void> _lookForOtherBridge() async {
    try {
      final OtherBridgesExitCode? result = await _processService.checkOtherBridges(end: false);
      if (result == OtherBridgesExitCode.running &&
          !_controlsLocked &&
          _processService.desiredState == BridgeProcessDesiredState.off) {
        _otherBridgeRuns = true;
        _rebuildMenu();
      }
    } on Object catch (error, stackTrace) {
      logw("Failed to look for another bridge after turning this one off", error, stackTrace);
    }
  }

  Future<void> showWindow() async {
    try {
      await _windowHost.show();
    } on Object catch (error, stackTrace) {
      logw("Failed to show the desktop window", error, stackTrace);
    }
  }

  Future<void> hideWindow() async {
    try {
      await _windowHost.hide();
    } on Object catch (error, stackTrace) {
      logw("Failed to hide the desktop window", error, stackTrace);
    }
  }

  Future<void> takeOver() async {
    if (_controlsLocked || !_canTakeOver) {
      return;
    }
    _otherBridgeRuns = false;
    _otherBridgeSurvived = false;
    _otherBridgeLookTimer?.cancel();
    _activity = BridgeControlActivity.toggling;
    _rebuildMenu();
    try {
      await _otherBridgeLook;
      await _takeoverOrchestrator.takeOver();
      _otherBridgeSurvived = _processService.state is BridgeProcessContention;
      // The app may have stopped at the replaced bridge's refusal, which it
      // never retries on its own.
      unawaited(_relayConnectionService.recoverForAuthenticatedDestination());
    } on Object catch (error, stackTrace) {
      logw("Desktop bridge takeover command failed", error, stackTrace);
    } finally {
      if (!isClosed) {
        _activity = BridgeControlActivity.idle;
        _rebuildMenu();
        if (_quitAfterActivity) {
          _quitAfterActivity = false;
          _quitWhenIdle();
        }
      }
    }
  }

  Future<void> toggleLaunchAtLogin() => setLaunchAtLogin(enabled: !_launchAtLoginEnabled);

  Future<void> setLaunchAtLogin({required bool enabled}) async {
    if (_controlsLocked) {
      return;
    }
    _activity = BridgeControlActivity.configuringLaunchAtLogin;
    _rebuildMenu();
    try {
      if (enabled) {
        await _launchAtLogin.enable();
      } else {
        await _launchAtLogin.disable();
      }
      _launchAtLoginEnabled = enabled;
    } on Object catch (error, stackTrace) {
      logw("Launch-at-login command failed", error, stackTrace);
    } finally {
      if (!isClosed) {
        _activity = BridgeControlActivity.idle;
        _rebuildMenu();
        if (_quitAfterActivity) {
          _quitAfterActivity = false;
          _quitWhenIdle();
        }
      }
    }
  }

  /// Returns whether the logs folder opened.
  Future<bool> openLogs() async {
    try {
      final Uri uri = await _logRepository.logDirectoryUri;
      final bool opened = await _urlLauncher.launch(uri);
      if (!opened) {
        logw("The desktop could not open the logs directory");
      }
      return opened;
    } on Object catch (error, stackTrace) {
      logw("Failed to open the logs directory", error, stackTrace);
      return false;
    }
  }

  Future<void> quit() => _exit(intent: DesktopExitIntent.quit);

  /// What a restart would stop, each time the user has to confirm one; null
  /// when the bridge couldn't say, incomplete when one of its harnesses didn't.
  /// [restartToUpdate] is the yes.
  Stream<DesktopRestartQuestion> get restartQuestions => _restartQuestions.stream;

  /// Restarts at once when that loses nothing; otherwise, or when a restart
  /// already waits and could be cancelled, brings the window up and asks
  /// through [restartQuestions].
  Future<void> askToRestartToUpdate() async {
    if (_controlsLocked || _activity == BridgeControlActivity.checkingRestart) return;
    RestartImpact? impact = _nothingStops;
    bool impactIncomplete = false;
    WhenIdleRestart whenIdle = const WhenIdleRestart.notOffered();
    if (_processService.state is BridgeProcessRunning) {
      _activity = BridgeControlActivity.checkingRestart;
      _rebuildMenu();
      final wait = await _restartImpactService.read();
      impact = wait?.impact;
      impactIncomplete = wait?.activityUnavailable ?? false;
      whenIdle = _whenIdleOf(wait: wait);
      // Another action, such as Quit, went first.
      if (isClosed || _activity != BridgeControlActivity.checkingRestart) return;
      _activity = BridgeControlActivity.idle;
      _rebuildMenu();
      if (_controlsLocked) return;
    }
    final unsentFileCount = _restartImpactService.unsentFileCount;
    if (!(impact?.stopsNothing ?? false) ||
        impactIncomplete ||
        unsentFileCount > 0 ||
        _statusTracker.status.updateOffer is DesktopUpdateOfferRestartWhenIdle) {
      await showWindow();
      // The count travels with the question, so the answer binds it even if a
      // later ask changes what the next restart would stop.
      if (!isClosed) {
        _restartQuestions.add((
          impact: impact,
          impactIncomplete: impactIncomplete,
          unsentFileCount: unsentFileCount,
          whenIdle: whenIdle,
        ));
      }
      return;
    }
    await restartToUpdate(stoppingCommandCount: impact?.commandCount ?? 0);
  }

  /// A restart that waits for nothing would happen at once, and a bridge that
  /// can't say what it waits for can't be asked to wait. The supervised bridge
  /// ships with this app, so it always waits for what would be lost.
  static WhenIdleRestart _whenIdleOf({required RestartWait? wait}) => wait == null || wait.holdsNothing
      ? const WhenIdleRestart.notOffered()
      : WhenIdleRestart.untilNothingIsLost(quietPluginIds: wait.quietPluginIds);

  /// Restarts once nothing would be lost; the state's update offer then says
  /// what it waits for. False when controls are locked or the bridge isn't
  /// connected to be asked.
  bool restartWhenIdle() => !_controlsLocked && _restartImpactService.restartWhenIdle();

  /// False when controls are locked or the bridge isn't connected to be asked.
  bool cancelScheduledRestart() => !_controlsLocked && _restartImpactService.cancelScheduledRestart();

  /// Quits so the installed update starts in its place. [stoppingCommandCount]
  /// is the accepted restart question's command count, bound here so a later
  /// question can't change the number the restarting row and title then show.
  Future<void> restartToUpdate({int stoppingCommandCount = 0}) {
    _stoppingCommandCount = stoppingCommandCount;
    return _exit(intent: DesktopExitIntent.restartToUpdate);
  }

  Future<void> _exit({required DesktopExitIntent intent}) async {
    if (_controlsLocked) {
      return;
    }
    _activity = switch (intent) {
      DesktopExitIntent.quit => BridgeControlActivity.quitting,
      DesktopExitIntent.restartToUpdate => BridgeControlActivity.restartingToUpdate,
    };
    _rebuildMenu();
    _instanceService.cancelPendingBridgeRestore();
    _otherBridgeLookTimer?.cancel();
    // Stopping the helper must not rewrite the user's persisted On/Off
    // intent. An explicit Bridge Off action has already persisted Off; Quit
    // only stops the current process so a later launch can restore last-On.
    try {
      await _exitOrchestrator.prepareExit(intent: intent);
    } on Object catch (error, stackTrace) {
      logw("Desktop ${intent.name} stopped because preparing the exit failed", error, stackTrace);
      _markQuitFailed();
      return;
    }

    try {
      await _systemTray.dispose();
    } on Object catch (error, stackTrace) {
      logw("Failed to dispose the system tray during desktop quit", error, stackTrace);
    }
    try {
      await _windowBoundsService.dispose();
    } on Object catch (error, stackTrace) {
      logw("Failed to flush desktop window bounds during quit", error, stackTrace);
    }
    try {
      await _windowHost.dispose();
    } on Object catch (error, stackTrace) {
      logw("Failed to dispose the desktop window host during quit", error, stackTrace);
    }
    await flushLogs(timeout: const Duration(seconds: 2));
    _applicationTerminator.terminate();
  }

  void _markQuitFailed() {
    _applicationTerminator.cancelTermination();
    if (!isClosed) {
      _activity = BridgeControlActivity.idle;
      _rebuildMenu();
    }
  }

  /// The supervised bridge's state, or [BridgeProcessContention] while another
  /// one runs that should be off.
  BridgeProcessState get _presentedProcessState =>
      _otherBridgeRuns ? const BridgeProcessContention() : _processService.state;

  /// The helper going offline hides the background commands from us, so the
  /// cached count the title line and Settings row show while restarting must
  /// not keep claiming those commands are still stopping.
  void _onStatusChange() {
    final bool helperOnline = _statusTracker.status.helperOnline;
    if (_helperOnline && !helperOnline) {
      _stoppingCommandCount = 0;
    }
    _helperOnline = helperOnline;
    _rebuildMenu();
  }

  void _rebuildMenu({bool syncTray = true}) {
    if (isClosed) {
      return;
    }
    final BridgeProcessState processState = _presentedProcessState;
    if (processState is! BridgeProcessContention) _otherBridgeSurvived = false;
    final BridgeProcessDesiredState desiredState = _processService.desiredState;
    final BridgeControlStatus controlStatus = _statusTracker.status;
    final BridgeControlActivity activity = _presentationActivity;
    final _StatusText statusText = _otherBridgeRuns && activity == BridgeControlActivity.toggling
        ? (label: "Stopping", detail: null)
        : _statusText(processState: processState, status: controlStatus);
    final BridgeControlState nextState = BridgeControlState(
      trayAvailability: _trayAvailability,
      activity: activity,
      statusLabel: statusText.label,
      statusDetail: statusText.detail,
      processState: processState,
      desiredState: desiredState,
      toggleTarget: _toggleTarget(processState: processState, desiredState: desiredState),
      launchAtLoginEnabled: _launchAtLoginEnabled,
      controlStatus: controlStatus,
      updateState: _updateService.currentState,
      otherBridgeSurvived: _otherBridgeSurvived,
      stoppingCommandCount: _stoppingCommandCount,
    );
    emit(nextState);
    if (syncTray && _trayAvailability.isAvailable) {
      unawaited(_setMenu(menu: nextState.menu));
    }
  }

  Future<void> _setMenu({required SystemTrayMenu menu}) async {
    try {
      await _systemTray.setMenu(menu: menu);
    } on Object catch (error, stackTrace) {
      logw("Failed to update the system tray menu", error, stackTrace);
    }
  }

  bool get _canTakeOver => state.canTakeOver;

  static BridgeProcessDesiredState _toggleTarget({
    required BridgeProcessState processState,
    required BridgeProcessDesiredState desiredState,
  }) {
    // Off then ends the other bridge.
    if (processState is BridgeProcessContention) {
      return BridgeProcessDesiredState.off;
    }
    if ((processState is BridgeProcessStopped || processState is BridgeProcessStartFailed) &&
        desiredState == BridgeProcessDesiredState.on) {
      return BridgeProcessDesiredState.on;
    }
    if (processState is BridgeProcessRunning && desiredState == BridgeProcessDesiredState.off) {
      return BridgeProcessDesiredState.off;
    }
    return desiredState == BridgeProcessDesiredState.on ? BridgeProcessDesiredState.off : BridgeProcessDesiredState.on;
  }

  static _StatusText _statusText({required BridgeProcessState processState, required BridgeControlStatus status}) {
    return switch (processState) {
      BridgeProcessStopped() => (label: "Off", detail: null),
      BridgeProcessLoginRequired() => (label: "Login required", detail: null),
      BridgeProcessStarting() => (label: "Starting", detail: null),
      BridgeProcessStartFailed() => (label: "Repair required", detail: null),
      BridgeProcessRunning() => _runningStatusText(status: status),
      BridgeProcessStopping() => (label: "Stopping", detail: null),
      BridgeProcessContention() => (label: "Another bridge is running", detail: null),
      BridgeProcessCrashRetryScheduled(:final delay) => (label: "Restarting in ${delay.inSeconds}s", detail: null),
      BridgeProcessCrashGiveUp() => (label: "Stopped after repeated crashes", detail: null),
    };
  }

  static _StatusText _runningStatusText({required BridgeControlStatus status}) {
    if (!status.helperOnline) {
      return (label: "Connecting", detail: null);
    }
    return switch (status.startup) {
      ControlStartupState.unknown => (label: "Status unknown", detail: null),
      ControlStartupState.starting => (label: "Starting", detail: null),
      ControlStartupState.waitingForServer => (
        label: "Starting — waiting for server (retrying every minute)",
        detail: null,
      ),
      ControlStartupState.waitingForAuthentication => (
        label: "Starting — waiting for desktop authentication (retrying every minute)",
        detail: null,
      ),
      ControlStartupState.ready => switch (status.relay) {
        ControlRelayConnectionState.connected => _connectedStatusText(unhealthyPlugins: status.unhealthyPlugins),
        ControlRelayConnectionState.connecting => (label: "Connecting", detail: null),
        ControlRelayConnectionState.disconnected => (label: "Reconnecting", detail: null),
        ControlRelayConnectionState.takenOver => (label: "Relay taken over", detail: null),
      },
    };
  }

  /// Names the unhealthy plugins in the status, grouped under their state with
  /// the worst first ("Failed · Codex; Degraded · Pi"), and carries their
  /// hints as the detail, each prefixed with its plugin's name once several
  /// need attention.
  static _StatusText _connectedStatusText({required List<ControlUnhealthyPlugin> unhealthyPlugins}) {
    if (unhealthyPlugins.isEmpty) {
      return (label: "Connected", detail: null);
    }
    final groups = [
      for (final state in const [ControlUnhealthyPluginState.failed, ControlUnhealthyPluginState.degraded])
        if (unhealthyPlugins.where((plugin) => plugin.state == state).map((plugin) => plugin.displayName).toList()
            case final names when names.isNotEmpty)
          "${_unhealthyStateLabel(state)} · ${names.join(", ")}",
    ];
    final hints = [
      for (final plugin in unhealthyPlugins)
        if (plugin.actionHint case final hint?) unhealthyPlugins.length == 1 ? hint : "${plugin.displayName}: $hint",
    ];
    return (label: groups.join("; "), detail: hints.isEmpty ? null : hints.join("\n"));
  }

  static String _unhealthyStateLabel(ControlUnhealthyPluginState state) => switch (state) {
    ControlUnhealthyPluginState.failed => "Failed",
    ControlUnhealthyPluginState.degraded => "Degraded",
  };

  @override
  Future<void> close() async {
    _otherBridgeLookTimer?.cancel();
    await _updateSubscription?.cancel();
    await _restartRequestSubscription?.cancel();
    await _remoteRestartRequestSubscription?.cancel();
    await _restartQuestions.close();
    await _checkRequestSubscription?.cancel();
    await _focusRequestSubscription?.cancel();
    await _logoutSubscription?.cancel();
    await _windowSubscription?.cancel();
    await _commandSubscription?.cancel();
    await _statusSubscription?.cancel();
    await _processSubscription?.cancel();
    return await super.close();
  }
}
