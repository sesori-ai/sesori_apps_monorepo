import "dart:async";
import "dart:math";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart"
    show BridgeSupervisedExitCode, ControlStartupState, OtherBridgesExitCode, bridgeDataFromNewerVersionMessage;

import "../foundation/bridge_process_desired_state.dart";
import "../foundation/control_channel_server.dart";
import "../foundation/platform/bridge_executable_path_resolver.dart";
import "../repositories/bridge_process_repository.dart";
import "../trackers/bridge_process_log_tracker.dart";
import "../trackers/bridge_status_tracker.dart";
import "bridge_process_state.dart";

/// Reports a lifecycle warning without coupling tests to the global logger.
@visibleForTesting
typedef BridgeProcessWarningReporter = void Function({
  required String message,
  required Object error,
  required StackTrace stackTrace,
});

enum BridgeProcessStopMode() {
  ordinary,
  unregister,
}

/// The stop operation selected by the logout orchestrator.
///
/// A pre-existing ordinary stop owns its shutdown request, so logout must not
/// send `unregister_and_exit` after joining it. A newly claimed unregister stop
/// reserves the no-competing-shutdown path until its command is delivered (or
/// explicitly falls back).
@immutable
class const BridgeProcessStopRequest({
  required final BridgeProcessStopMode mode,
  required final Future<void> completion,
}) {
  bool get shouldSendUnregister => mode == BridgeProcessStopMode.unregister;
}

/// Layer-3 owner of authenticated helper spawn, restart policy, and teardown.
///
/// It coordinates only lower layers: the process repository owns every raw
/// process operation and the atomic expected-stop marker; the log tracker owns
/// child-pipe draining; the control server owns the per-spawn secret and
/// socket; the process repository owns the launch-environment boundary. Manual
/// lifecycle actions supersede delayed policy work, so an old
/// retry can never create a second helper after Off or an explicit retry.
@lazySingleton
class BridgeProcessService.forTesting({
  required final BridgeProcessRepository _repository,
  required final BridgeProcessLogTracker _logTracker,
  required final BridgeStatusTracker _statusTracker,
  required final ControlChannelServer _controlChannelServer,
  required final AuthSession _authSession,
  required final BridgeExecutablePathResolver _executablePathResolver,
  required final List<Duration> _crashBackoffDelays,
  required final List<Duration> _contentionBackoffDelays,
  required final Duration _stableRuntime,
  required final DateTime Function() _now,
  required final BridgeProcessWarningReporter _reportWarning,
}) {
  new({
    required BridgeProcessRepository repository,
    required BridgeProcessLogTracker logTracker,
    required BridgeStatusTracker statusTracker,
    required ControlChannelServer controlChannelServer,
    required AuthSession authSession,
    required BridgeExecutablePathResolver executablePathResolver,
  }) : this.forTesting(
         repository: repository,
         logTracker: logTracker,
         statusTracker: statusTracker,
         controlChannelServer: controlChannelServer,
         authSession: authSession,
         executablePathResolver: executablePathResolver,
         crashBackoffDelays: defaultCrashBackoffDelays,
         contentionBackoffDelays: defaultContentionBackoffDelays,
         stableRuntime: defaultStableRuntime,
         now: DateTime.now,
         reportWarning: _logWarning,
       );

  @visibleForTesting
  this
    : assert(!_stableRuntime.isNegative, "stableRuntime must not be negative"),
      assert(
        !_crashBackoffDelays.any((delay) => delay.isNegative),
        "crashBackoffDelays must not contain negative durations",
      ),
      assert(_contentionBackoffDelays.isNotEmpty, "contentionBackoffDelays must not be empty") {
    _lastObservedAuthState = _authSession.currentState;
    _exitSubscription = _repository.exits.listen(
      _onExit,
      // ignore: no_slop_linter/prefer_required_named_parameters, Stream.listen error callbacks are positional
      onError: (Object error, StackTrace stackTrace) => _onExitError(error: error, stackTrace: stackTrace),
    );
    _authSubscription = _authSession.authStateStream.listen(
      (state) => _onAuthStateChanged(state: state),
    );
    _helperStatusSubscription = _statusTracker.statusStream
        .map((status) => status.helperOnline)
        .distinct()
        .listen((connected) => _onHelperConnectionChanged(connected: connected));
    _noOtherBridgeSubscription = _statusTracker.statusStream
        .map((status) => _foundNoOtherBridge(startup: status.startup))
        .distinct()
        .where((found) => found)
        .listen((_) => _onNoOtherBridge());
  }

  static const List<Duration> defaultCrashBackoffDelays = <Duration>[
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 4),
    Duration(seconds: 8),
    Duration(seconds: 16),
  ];

  /// Waits between checks whether another bridge is gone. The last one repeats
  /// for as long as the bridge should be on.
  static const List<Duration> defaultContentionBackoffDelays = <Duration>[
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 20),
    Duration(seconds: 40),
    Duration(seconds: 90),
  ];
  static const Duration defaultStableRuntime = Duration(minutes: 5);

  final BehaviorSubject<BridgeProcessState> _states = BehaviorSubject<BridgeProcessState>.seeded(
    const BridgeProcessStopped(),
  );
  final StreamController<void> _newStarts = StreamController<void>.broadcast();
  late final StreamSubscription<BridgeProcessExit> _exitSubscription;
  late final StreamSubscription<AuthState> _authSubscription;
  late final StreamSubscription<bool> _helperStatusSubscription;
  late final StreamSubscription<bool> _noOtherBridgeSubscription;

  Future<void>? _startFuture;
  Future<void>? _stopFuture;
  BridgeProcessStopMode? _stopMode;
  Future<void>? _exitCleanup;
  Timer? _retryTimer;
  int _crashCount = 0;
  int _contentionCount = 0;

  /// Whether the current start is an automatic check for the other bridge. The
  /// published state stays [BridgeProcessContention] until its helper found no other
  /// bridge.
  bool _recheckingContention = false;

  /// The state of the current start, also while a check keeps it unpublished.
  BridgeProcessState _lifecycleState = const BridgeProcessStopped();
  int _lifecycleGeneration = 0;
  int _successfulAuthenticationGeneration = 0;
  int _authenticationGenerationAtSpawn = 0;
  late AuthState _lastObservedAuthState;
  BridgeProcessExit? _pendingStartupExit;
  int? _activePid;
  bool _newStartReported = false;
  DateTime? _healthySince;
  bool _stableRuntimeReached = false;
  _BridgeStartupExitClaim _startupExitClaim = _BridgeStartupExitClaim.none;
  bool _disposed = false;
  BridgeProcessDesiredState _desiredState = BridgeProcessDesiredState.off;

  ValueStream<BridgeProcessState> get states => _states.stream;

  BridgeProcessState get state => _states.value;

  /// Emits once per bridge process, when it is published as running while the
  /// bridge should be on. A stop that failed leaves the same process running, so
  /// it does not emit again.
  Stream<void> get newStarts => _newStarts.stream;

  BridgeProcessDesiredState get desiredState => _desiredState;

  /// Requests On now. A signed-out request remains desired On and resumes only
  /// after the auth session emits a successful sign-in.
  Future<void> start() {
    _ensureNotDisposed();
    _beginManualAction(desiredState: BridgeProcessDesiredState.on);
    return _requestStart();
  }

  /// Requests Off, cancels any delayed retry, and expected-stops the child.
  ///
  /// An unregister-owned stop remains the sole teardown owner when one is
  /// already in flight; the logout orchestrator explicitly requests the
  /// ordinary fallback only when command delivery fails.
  Future<void> stop() {
    _ensureNotDisposed();
    _beginManualAction(desiredState: BridgeProcessDesiredState.off);
    return _requestStop(requestShutdown: true);
  }

  /// Whether other bridges run on this computer and, only with [end], ends
  /// them first. Null when that can't be told. Only while this one is off, as
  /// it would count as another.
  Future<OtherBridgesExitCode?> checkOtherBridges({required bool end}) =>
      _repository.checkOtherBridges(executable: _executablePathResolver.resolve(), end: end);

  /// Claims the helper stop for the coordinated logout sequence.
  ///
  /// The returned mode tells the caller whether it owns delivery of
  /// `unregister_and_exit`. If an ordinary stop already owns the child, logout
  /// joins that operation and must not send a late unregister command.
  BridgeProcessStopRequest requestStopForLogout() {
    _ensureNotDisposed();
    _beginManualAction(desiredState: BridgeProcessDesiredState.off);
    final Future<void>? existing = _stopFuture;
    if (existing != null) {
      return BridgeProcessStopRequest(
        mode: _stopMode ?? BridgeProcessStopMode.ordinary,
        completion: existing,
      );
    }
    final Future<void> operation = _requestStop(requestShutdown: false);
    return BridgeProcessStopRequest(
      mode: BridgeProcessStopMode.unregister,
      completion: operation,
    );
  }

  /// Switches an unregister-owned stop to the ordinary expected-stop fallback
  /// after its command could not be delivered.
  Future<void> fallbackStopAfterUnregisterFailure() {
    _ensureNotDisposed();
    _beginManualAction(desiredState: BridgeProcessDesiredState.off);
    final Future<void>? existing = _stopFuture;
    if (existing == null) {
      return _requestStop(requestShutdown: true);
    }
    if (_stopMode == BridgeProcessStopMode.unregister) {
      _stopMode = BridgeProcessStopMode.ordinary;
      _repository.requestExpectedShutdown();
    }
    return existing;
  }

  void _beginManualAction({required BridgeProcessDesiredState desiredState}) {
    _lifecycleGeneration++;
    _desiredState = desiredState;
    _crashCount = 0;
    _contentionCount = 0;
    _recheckingContention = false;
    _cancelRetry();
  }

  Future<void> _requestStart() {
    final Future<void>? existing = _startFuture;
    if (existing != null) {
      return existing;
    }
    final Future<void> rawOperation = _start();
    late final Future<void> operation;
    operation = rawOperation.whenComplete(() {
      if (identical(_startFuture, operation)) {
        _startFuture = null;
      }
    });
    _startFuture = operation;
    return operation;
  }

  Future<void> _start() async {
    final Future<void>? pendingStop = _stopFuture;
    if (pendingStop != null) {
      await pendingStop;
    }
    final Future<void>? pendingExitCleanup = _exitCleanup;
    if (pendingExitCleanup != null) {
      await pendingExitCleanup;
    }

    if (_desiredState == BridgeProcessDesiredState.off || _disposed) {
      _publish(const BridgeProcessStopped());
      return;
    }
    final int? activePid = _activePid;
    if (activePid != null) {
      _publish(BridgeProcessRunning(pid: activePid));
      return;
    }
    if (_authSession.currentState is! AuthAuthenticated) {
      _publish(const BridgeProcessLoginRequired());
      return;
    }

    _pendingStartupExit = null;
    _startupExitClaim = _BridgeStartupExitClaim.none;
    _publish(const BridgeProcessStarting());
    bool controlStartAttempted = false;
    bool childCreated = false;
    int? spawnedPid;
    try {
      controlStartAttempted = true;
      await _controlChannelServer.start();
      _throwIfStartCancelled();

      final Map<String, String> environment = await _repository.resolveEnvironment();
      _throwIfStartCancelled();
      final BridgeProcessStreams streams = await _repository.spawn(
        executable: _executablePathResolver.resolve(),
        arguments: <String>["--control-url", _controlChannelServer.url.toString()],
        workingDirectory: null,
        environment: environment,
      );
      childCreated = true;
      spawnedPid = streams.pid;
      _activePid = streams.pid;
      _newStartReported = false;
      _authenticationGenerationAtSpawn = _successfulAuthenticationGeneration;
      _healthySince = null;
      _stableRuntimeReached = false;
      final BridgeProcessExit? pendingStartupExit = _pendingStartupExit;
      _pendingStartupExit = null;
      if (pendingStartupExit?.pid == streams.pid) {
        _beginExitCleanup(exit: pendingStartupExit);
        throw BridgeProcessExitedDuringStartException(
          pid: streams.pid,
          innerCause: null,
        );
      }
      _throwIfStartCannotContinue(pid: streams.pid);

      await _logTracker.attach(stdout: streams.stdout, stderr: streams.stderr);
      _throwIfStartCannotContinue(pid: streams.pid);
      streams.stdin.writeln(_controlChannelServer.secret);
      await streams.stdin.flush();
      _throwIfStartCannotContinue(pid: streams.pid);

      _publish(BridgeProcessRunning(pid: streams.pid));
    } on _BridgeProcessStartCancelled {
      await _cleanUpFailedStart(
        controlStartAttempted: controlStartAttempted,
        childCreated: childCreated,
      );
      _publish(_stateAfterStartCleanup());
    } on BridgeProcessExitedDuringStartException {
      await _cleanUpFailedStart(
        controlStartAttempted: controlStartAttempted,
        childCreated: childCreated,
      );
      _pendingStartupExit = null;
      if (!_startupExitClaim.ownsRecovery) {
        _scheduleCrashRetry(
          exitCode: null,
          generation: _lifecycleGeneration,
          source: _BridgeCrashSource.automaticStart,
        );
      }
      // A claimed repository exit already owns its deliberate/crash policy;
      // otherwise the startup fallback above prevents desired On from stalling.
      rethrow;
    } on Object catch (error, stackTrace) {
      await _cleanUpFailedStart(
        controlStartAttempted: controlStartAttempted,
        childCreated: childCreated,
      );
      final int? pid = spawnedPid;
      if (_startupExitClaim.ownsRecovery && pid != null) {
        throw BridgeProcessExitedDuringStartException(
          pid: pid,
          innerCause: AsyncError(error, stackTrace),
        );
      }
      final BridgeProcessState cleanupState = _stateAfterStartCleanup();
      _publish(
        cleanupState is BridgeProcessStopped && error is BridgeExecutableResolutionException
            ? BridgeProcessStartFailed(message: error.userMessage)
            : cleanupState,
      );
      rethrow;
    }
  }

  BridgeProcessState _stateAfterStartCleanup() {
    if (!_repository.isRunning) {
      return const BridgeProcessStopped();
    }
    final int? pid = _repository.activePid;
    if (pid == null) {
      throw StateError("BridgeProcessRepository reported a running process without a PID");
    }
    return BridgeProcessStopping(pid: pid);
  }

  void _throwIfStartCancelled() {
    if (_desiredState == BridgeProcessDesiredState.off || _disposed) {
      throw const _BridgeProcessStartCancelled();
    }
  }

  void _throwIfStartCannotContinue({required int pid}) {
    _throwIfStartCancelled();
    if (_activePid != pid || !_repository.isRunning) {
      throw BridgeProcessExitedDuringStartException(
        pid: pid,
        innerCause: null,
      );
    }
  }

  Future<void> _requestStop({required bool requestShutdown}) {
    final Future<void>? existing = _stopFuture;
    if (existing != null) {
      return existing;
    }
    _stopMode = requestShutdown ? BridgeProcessStopMode.ordinary : BridgeProcessStopMode.unregister;
    final Future<void> operation = _stop();
    _stopFuture = operation;
    unawaited(_clearStopWhenComplete(operation: operation));
    return operation;
  }

  Future<void> _clearStopWhenComplete({required Future<void> operation}) async {
    try {
      await operation;
    } on Object {
      // The original future retains the error for its caller. This observer
      // only releases the serialized-operation slot.
    } finally {
      if (identical(_stopFuture, operation)) {
        _stopFuture = null;
        _stopMode = null;
      }
    }
  }

  Future<void> _stop() async {
    final Future<void>? pendingStart = _startFuture;
    if (pendingStart != null) {
      try {
        await pendingStart;
      } on Object {
        // Startup already rolled back its own partial resources. Stop still
        // completes the desired-Off transition.
      }
    }

    final int? pid = _activePid ?? _repository.activePid;
    if (pid != null) {
      _publish(BridgeProcessStopping(pid: pid));
    }
    try {
      if (_stopMode == BridgeProcessStopMode.unregister) {
        await _repository.stopExpectedAfterCommand();
      } else {
        await _repository.stopExpected();
      }
    } on Object {
      if (_repository.isRunning) {
        final int? recoveredPid = _repository.activePid ?? pid;
        if (recoveredPid != null) {
          _publish(BridgeProcessRunning(pid: recoveredPid));
        }
      }
      rethrow;
    }

    _activePid = null;
    _clearRunHealth();
    final Future<void>? pendingExitCleanup = _exitCleanup;
    if (pendingExitCleanup != null) {
      await pendingExitCleanup;
    }
    await _controlChannelServer.stop();
    _publish(const BridgeProcessStopped());
  }

  void _onExit(BridgeProcessExit exit) {
    if (_activePid != exit.pid) {
      if (_activePid == null && _lifecycleState is BridgeProcessStarting) {
        _pendingStartupExit = exit;
      }
      return;
    }
    _beginExitCleanup(exit: exit);
  }

  void _onExitError({required Object error, required StackTrace stackTrace}) {
    _reportWarning(
      message: "Bridge process exit observation failed",
      error: error,
      stackTrace: stackTrace,
    );
    if (_activePid == null) {
      return;
    }
    _beginExitCleanup(exit: null);
  }

  void _beginExitCleanup({required BridgeProcessExit? exit}) {
    if (_lifecycleState is BridgeProcessStarting) {
      _startupExitClaim = exit?.expected ?? false
          ? _BridgeStartupExitClaim.expected
          : _BridgeStartupExitClaim.unexpected;
    }
    _activePid = null;
    final bool stableRun = _wasStableRun();
    final int authenticationGenerationAtSpawn = _authenticationGenerationAtSpawn;
    _clearRunHealth();
    final int generation = _lifecycleGeneration;
    final Future<void> cleanup = _stopControlServerAfterExit();
    _exitCleanup = cleanup;
    unawaited(
      _finishExitCleanup(
        cleanup: cleanup,
        exit: exit,
        stableRun: stableRun,
        generation: generation,
        authenticationGenerationAtSpawn: authenticationGenerationAtSpawn,
      ),
    );
  }

  Future<void> _finishExitCleanup({
    required Future<void> cleanup,
    required BridgeProcessExit? exit,
    required bool stableRun,
    required int generation,
    required int authenticationGenerationAtSpawn,
  }) async {
    await cleanup;
    if (identical(_exitCleanup, cleanup)) {
      _exitCleanup = null;
    }
    if (_disposed || generation != _lifecycleGeneration) {
      return;
    }
    _applyExitPolicy(
      exit: exit,
      stableRun: stableRun,
      generation: generation,
      authenticationGenerationAtSpawn: authenticationGenerationAtSpawn,
    );
  }

  Future<void> _stopControlServerAfterExit() async {
    try {
      await _controlChannelServer.stop();
    } on Object catch (error, stackTrace) {
      _reportWarning(
        message: "Failed to stop the bridge control server after process exit",
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void _applyExitPolicy({
    required BridgeProcessExit? exit,
    required bool stableRun,
    required int generation,
    required int authenticationGenerationAtSpawn,
  }) {
    if (stableRun) {
      _crashCount = 0;
    }
    if (_desiredState == BridgeProcessDesiredState.off ||
        ((exit?.expected ?? false) && _startupExitClaim == _BridgeStartupExitClaim.expected)) {
      _publish(const BridgeProcessStopped());
      return;
    }

    final int? exitCode = exit?.exitCode;
    if (exitCode == null) {
      _scheduleCrashRetry(
        exitCode: null,
        generation: generation,
        source: _BridgeCrashSource.exitObservation,
      );
      return;
    }

    switch (BridgeSupervisedExitCode.fromCode(code: exitCode)) {
      case BridgeSupervisedExitCode.cleanStop:
        if (exit?.expected ?? false) {
          _restartAutomaticallyAfterCurrentStart(
            generation: generation,
            context: "Bridge restart after a superseded expected stop",
          );
          return;
        }
        _desiredState = BridgeProcessDesiredState.off;
        _crashCount = 0;
        _publish(const BridgeProcessStopped());
        return;
      case BridgeSupervisedExitCode.authRequired:
        _crashCount = 0;
        _publish(const BridgeProcessLoginRequired());
        if (_authSession.currentState is AuthAuthenticated &&
            _successfulAuthenticationGeneration > authenticationGenerationAtSpawn) {
          _restartAutomaticallyAfterCurrentStart(
            generation: generation,
            context: "Bridge start after authentication completed while the prior helper was exiting",
          );
        }
        return;
      case BridgeSupervisedExitCode.bridgeContention:
        _crashCount = 0;
        _scheduleContentionRecheck(generation: generation);
        return;
      case BridgeSupervisedExitCode.dataFromNewerVersion:
        // Starting again can't help until the newest version is installed.
        _crashCount = 0;
        _publish(const BridgeProcessStartFailed(message: bridgeDataFromNewerVersionMessage));
        return;
      case BridgeSupervisedExitCode.controlChannelLost || null:
        _scheduleCrashRetry(
          exitCode: exitCode,
          generation: generation,
          source: _BridgeCrashSource.processExit,
        );
        return;
    }
  }

  void _scheduleCrashRetry({
    required int? exitCode,
    required int generation,
    required _BridgeCrashSource source,
  }) {
    if (_disposed || generation != _lifecycleGeneration || _desiredState == BridgeProcessDesiredState.off) {
      return;
    }
    _crashCount++;
    if (_crashCount > _crashBackoffDelays.length) {
      _publish(
        BridgeProcessCrashGiveUp(
          exitCode: exitCode,
          crashCount: _crashCount,
        ),
      );
      return;
    }

    final Duration delay = _crashBackoffDelays[_crashCount - 1];
    _publish(
      BridgeProcessCrashRetryScheduled(
        exitCode: exitCode,
        crashCount: _crashCount,
        delay: delay,
      ),
    );
    _scheduleAutomaticStart(
      delay: delay,
      generation: generation,
      context: source.retryContext,
      recheckingContention: false,
    );
  }

  /// Starts a helper again later, which finds out whether the other bridge is
  /// gone. While it is not, the helper exits again and leaves it alone.
  void _scheduleContentionRecheck({required int generation}) {
    final int index = min(_contentionCount, _contentionBackoffDelays.length - 1);
    _contentionCount++;
    _publish(const BridgeProcessContention());
    _scheduleAutomaticStart(
      delay: _contentionBackoffDelays[index],
      generation: generation,
      context: "Bridge start while checking whether another bridge is gone",
      recheckingContention: true,
    );
  }

  void _scheduleAutomaticStart({
    required Duration delay,
    required int generation,
    required String context,
    required bool recheckingContention,
  }) {
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (_disposed || generation != _lifecycleGeneration || _desiredState == BridgeProcessDesiredState.off) {
        return;
      }
      _recheckingContention = recheckingContention;
      _restartAutomatically(generation: generation, context: context);
    });
  }

  void _restartAutomaticallyAfterCurrentStart({required int generation, required String context}) {
    final Future<void>? currentStart = _startFuture;
    if (currentStart == null) {
      _restartAutomatically(generation: generation, context: context);
      return;
    }
    unawaited(
      _restartWhenCurrentStartCompletes(
        currentStart: currentStart,
        generation: generation,
        context: context,
      ),
    );
  }

  Future<void> _restartWhenCurrentStartCompletes({
    required Future<void> currentStart,
    required int generation,
    required String context,
  }) async {
    try {
      await currentStart;
    } on Object {
      // The start's caller retains its outcome. Restart intent is independent
      // and must wait until that serialized-operation slot has been released.
    }
    _restartAutomatically(generation: generation, context: context);
  }

  void _restartAutomatically({required int generation, required String context}) {
    if (_disposed || generation != _lifecycleGeneration || _desiredState == BridgeProcessDesiredState.off) {
      return;
    }
    unawaited(
      _observeAutomaticStart(
        operation: _requestStart(),
        generation: generation,
        context: context,
      ),
    );
  }

  Future<void> _observeAutomaticStart({
    required Future<void> operation,
    required int generation,
    required String context,
  }) async {
    try {
      await operation;
    } on BridgeProcessExitedDuringStartException catch (error) {
      final AsyncError? innerCause = error.innerCause;
      if (innerCause != null) {
        _reportWarning(
          message: "Bridge startup failed after its process exit was already claimed",
          error: innerCause.error,
          stackTrace: innerCause.stackTrace,
        );
      }
      // The repository exit stream already owns this child and schedules its
      // one policy action. Counting the same early exit here would consume two
      // crash-budget entries and leave two retry timers.
      return;
    } on Object catch (error, stackTrace) {
      _reportWarning(message: context, error: error, stackTrace: stackTrace);
      // Executable repair guidance must not be replaced by crash backoff.
      if (error is! BridgeExecutableResolutionException && !_repository.isRunning && _activePid == null) {
        _scheduleCrashRetry(
          exitCode: null,
          generation: generation,
          source: _BridgeCrashSource.automaticStart,
        );
      }
    }
  }

  void _onAuthStateChanged({required AuthState state}) {
    final bool wasAuthenticated = _lastObservedAuthState is AuthAuthenticated;
    _lastObservedAuthState = state;
    if (state is AuthAuthenticated && !wasAuthenticated) {
      _successfulAuthenticationGeneration++;
    }
    if (state is! AuthAuthenticated ||
        _disposed ||
        _desiredState == BridgeProcessDesiredState.off ||
        this.state is! BridgeProcessLoginRequired) {
      return;
    }
    _crashCount = 0;
    _restartAutomaticallyAfterCurrentStart(
      generation: _lifecycleGeneration,
      context: "Bridge start after successful authentication",
    );
  }

  void _onHelperConnectionChanged({required bool connected}) {
    if (!connected) {
      _stableRuntimeReached = _stableRuntimeReached || _currentHealthyIntervalIsStable();
      _healthySince = null;
      return;
    }
    if (_activePid != null) {
      _healthySince ??= _now();
    }
  }

  /// Whether a helper in [startup] is past its check for another bridge. Before
  /// that check it only waits for this app's token; the server comes after it.
  static bool _foundNoOtherBridge({required ControlStartupState startup}) => switch (startup) {
    ControlStartupState.waitingForServer || ControlStartupState.ready => true,
    ControlStartupState.unknown ||
    ControlStartupState.starting ||
    ControlStartupState.waitingForAuthentication => false,
  };

  void _onNoOtherBridge() {
    _contentionCount = 0;
    if (_recheckingContention) {
      _recheckingContention = false;
      _publish(_lifecycleState);
    }
  }

  bool _wasStableRun() => _stableRuntimeReached || _currentHealthyIntervalIsStable();

  bool _currentHealthyIntervalIsStable() {
    final DateTime? healthySince = _healthySince;
    if (healthySince == null) {
      return false;
    }
    final Duration healthyRuntime = _now().difference(healthySince);
    return !healthyRuntime.isNegative && healthyRuntime >= _stableRuntime;
  }

  void _clearRunHealth() {
    _authenticationGenerationAtSpawn = 0;
    _healthySince = null;
    _stableRuntimeReached = false;
  }

  void _cancelRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  Future<void> _cleanUpFailedStart({
    required bool controlStartAttempted,
    required bool childCreated,
  }) async {
    if (childCreated) {
      try {
        await _repository.stopExpected();
      } on Object catch (error, stackTrace) {
        _reportWarning(
          message: "Failed to stop a partially started bridge process",
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    if (controlStartAttempted) {
      try {
        await _controlChannelServer.stop();
      } on Object catch (error, stackTrace) {
        _reportWarning(
          message: "Failed to stop the control server after bridge startup failed",
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    if (!_repository.isRunning) {
      _activePid = null;
      _clearRunHealth();
    }
  }

  void _publish(BridgeProcessState state) {
    _lifecycleState = state;
    if (_recheckingContention && (state is BridgeProcessStarting || state is BridgeProcessRunning)) {
      return;
    }
    _recheckingContention = false;
    if (!_states.isClosed) {
      _states.add(state);
    }
    if (state is BridgeProcessRunning && _desiredState == BridgeProcessDesiredState.on && !_newStartReported) {
      _newStartReported = true;
      _newStarts.add(null);
    }
  }

  void _ensureNotDisposed() {
    if (_disposed) {
      throw StateError("BridgeProcessService is disposed");
    }
  }

  static void _logWarning({
    required String message,
    required Object error,
    required StackTrace stackTrace,
  }) => logw(message, error, stackTrace);

  @disposeMethod
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    try {
      await stop();
    } finally {
      _disposed = true;
      _cancelRetry();
      try {
        await _controlChannelServer.stop();
      } on Object catch (error, stackTrace) {
        // Disposal must preserve a stopExpected failure while still revoking
        // the authenticated local socket as best effort.
        _reportWarning(
          message: "Failed to stop the bridge control server during disposal",
          error: error,
          stackTrace: stackTrace,
        );
      }
      await _authSubscription.cancel();
      await _helperStatusSubscription.cancel();
      await _noOtherBridgeSubscription.cancel();
      await _exitSubscription.cancel();
      await _newStarts.close();
      await _states.close();
    }
  }
}

final class const _BridgeProcessStartCancelled() implements Exception;

enum _BridgeStartupExitClaim({required final bool ownsRecovery}) {
  none(ownsRecovery: false),
  expected(ownsRecovery: false),
  unexpected(ownsRecovery: true),
}

enum _BridgeCrashSource({required final String retryContext}) {
  processExit(retryContext: "Bridge restart after unexpected exit"),
  exitObservation(retryContext: "Bridge restart after exit observer error"),
  automaticStart(retryContext: "Bridge retry after automatic startup failure"),
}
