import "dart:async";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/bridge_process_desired_state.dart";
import "../services/bridge_process_service.dart";
import "../services/bridge_process_state.dart";
import "../services/control_command_service.dart";
import "../services/desktop_instance_service.dart";
import "../trackers/bridge_prompt_tracker.dart";
import "../trackers/bridge_status_tracker.dart";
import "../trackers/desktop_logout_tracker.dart";

/// Layer-4 owner of the explicit desktop bridge takeover action.
///
/// A takeover is a deliberate stop-and-respawn. While the fresh helper is
/// negotiating local single-bridge ownership, this coordinator accepts its
/// replacement prompts. On an ordinary start it declines them at once, so the
/// helper reports the other bridge instead of waiting for an answer nobody is
/// shown. The persisted desired state is
/// set to On before teardown so a failed or completed takeover remains
/// recoverable on the next app launch.
@lazySingleton
class DesktopBridgeTakeoverOrchestrator.forTesting({
  required final BridgeProcessService _processService,
  required final ControlCommandService _controlCommandService,
  required final DesktopInstanceService _instanceService,
  required final BridgePromptTracker _promptTracker,
  required final BridgeStatusTracker _statusTracker,
  required final DesktopLogoutTracker _logoutTracker,
  required final Duration _startupObservationTimeout,
}) {
  new({
    required BridgeProcessService processService,
    required ControlCommandService controlCommandService,
    required DesktopInstanceService instanceService,
    required BridgePromptTracker promptTracker,
    required BridgeStatusTracker statusTracker,
    required DesktopLogoutTracker logoutTracker,
  }) : this.forTesting(
         processService: processService,
         controlCommandService: controlCommandService,
         instanceService: instanceService,
         promptTracker: promptTracker,
         statusTracker: statusTracker,
         logoutTracker: logoutTracker,
         startupObservationTimeout: const Duration(minutes: 2),
       );

  @visibleForTesting
  this {
    _promptSubscription = _promptTracker.promptsStream.listen((prompts) => _answerReplacementPrompt(prompts: prompts));
  }

  late final StreamSubscription<List<ControlPromptRequest>> _promptSubscription;
  Future<void>? _activeTakeover;
  bool _acceptsReplacement = false;

  /// Starts one explicit takeover operation. Concurrent callers join the same
  /// stop-and-respawn rather than issuing competing lifecycle commands.
  Future<void> takeOver() {
    final Future<void>? existing = _activeTakeover;
    if (existing != null) {
      return existing;
    }
    final Future<void> rawOperation = _performTakeover();
    late final Future<void> operation;
    operation = rawOperation.whenComplete(() {
      if (identical(_activeTakeover, operation)) {
        _activeTakeover = null;
      }
    });
    _activeTakeover = operation;
    return operation;
  }

  Future<void> _performTakeover() async {
    if (_logoutInProgress) {
      return;
    }
    // Persist the user's intent before stopping anything. A failed write leaves
    // the current helper untouched and gives the caller a retryable failure.
    await _instanceService.writeBridgeDesiredState(state: BridgeProcessDesiredState.on);
    if (_logoutInProgress) {
      return;
    }
    await _processService.stop();
    // Logout may join this ordinary stop. Its persisted Off and credential
    // clearing must win instead of this continuation respawning a helper.
    if (_logoutInProgress) {
      return;
    }
    await _startReplacing(settled: _statusTracker.registrationEvents);
  }

  /// Ends another bridge that runs on this computer and leaves the supervised
  /// one off, also after an app restart. Returns whether the other one is gone.
  ///
  /// Only a starting helper looks for other bridges and can end them, so one is
  /// started and stopped again as soon as it is past that point.
  Future<bool> stopOther() async {
    if (_logoutInProgress) {
      return false;
    }
    await _instanceService.writeBridgeDesiredState(state: BridgeProcessDesiredState.off);
    if (_logoutInProgress) {
      return false;
    }
    final Stream<void> gone = _statusTracker.statusStream
        .skip(1)
        .where((status) => BridgeProcessService.foundNoOtherBridge(startup: status.startup));
    try {
      return await _startReplacing(settled: gone);
    } finally {
      await _processService.stop();
    }
  }

  /// Starts a helper that may replace another bridge, until [settled] emits.
  /// Returns whether it did, rather than the start ending some other way.
  Future<bool> _startReplacing({required Stream<void> settled}) async {
    // Prompts belong to a helper connection. Clear any prompt left by the
    // displaced helper before accepting any so takeover can never answer an
    // old replacement request.
    _promptTracker.clear();

    final Completer<bool> startupSettled = Completer<bool>();
    void settleStartup({required bool reached}) {
      if (!startupSettled.isCompleted) {
        startupSettled.complete(reached);
      }
    }

    final CompositeSubscription subscriptions = CompositeSubscription();
    settled.listen((_) => settleStartup(reached: true)).addTo(subscriptions);
    _logoutTracker.statuses
        .where((status) => status.locksBridgeControls)
        .listen((_) => settleStartup(reached: false))
        .addTo(subscriptions);

    _acceptsReplacement = true;
    try {
      // Ignore the replayed snapshot from before. Only states emitted after
      // this subscription belong to the fresh start and may settle its window.
      _processService.states
          .skip(1)
          .listen((state) {
            if (_isTerminalBeforeRegistration(state: state)) {
              settleStartup(reached: false);
            }
          })
          .addTo(subscriptions);
      await _processService.start();
      try {
        return await startupSettled.future.timeout(_startupObservationTimeout);
      } on TimeoutException catch (error, stackTrace) {
        // The helper owns its own bounded prompt timeout and retry policy. The
        // GUI only needs to stop approving prompts once this observation window
        // ends; the process service remains the lifecycle authority.
        logw("The desktop bridge did not settle before the observation deadline", error, stackTrace);
        return false;
      }
    } finally {
      _acceptsReplacement = false;
      await subscriptions.cancel();
    }
  }

  @disposeMethod
  Future<void> dispose() => _promptSubscription.cancel();

  bool get _logoutInProgress => _logoutTracker.status.locksBridgeControls;

  /// The bridge's prompts carry no kind: every one is taken for the replacement
  /// question. A new kind has to say so on the wire, or it gets the same no.
  void _answerReplacementPrompt({required List<ControlPromptRequest> prompts}) {
    for (final ControlPromptRequest prompt in prompts) {
      if (!_promptTracker.prompts.any((pending) => identical(pending, prompt))) {
        continue;
      }
      try {
        _controlCommandService.answerPrompt(prompt: prompt, accepted: _acceptsReplacement && !_logoutInProgress);
      } on Object catch (error, stackTrace) {
        logw("Failed to answer the desktop bridge replacement prompt", error, stackTrace);
      }
      return;
    }
  }

  static bool _isTerminalBeforeRegistration({required BridgeProcessState state}) {
    return switch (state) {
      BridgeProcessStopped() ||
      BridgeProcessStartFailed() ||
      BridgeProcessLoginRequired() ||
      BridgeProcessContention() ||
      BridgeProcessCrashGiveUp() => true,
      BridgeProcessStarting() ||
      BridgeProcessRunning() ||
      BridgeProcessStopping() ||
      BridgeProcessCrashRetryScheduled() => false,
    };
  }
}
