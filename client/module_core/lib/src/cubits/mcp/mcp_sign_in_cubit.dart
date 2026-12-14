import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../repositories/models/mcp_authentication_response.dart";
import "../../repositories/models/session_process_start_result.dart";
import "../../repositories/session_repository.dart";
import "../../services/mcp_authentication_service.dart";
import "../../services/models/mcp_authentication_client_state.dart";
import "mcp_sign_in_state.dart";

/// Signs [serverKey] in, in the inventory [inventory] names, from the user's
/// tap on its To-do: starts the agent's session, which may have stopped while
/// idle, then the sign-in, and opens the sign-in page once it is ready. It
/// takes over a sign-in of the same server already running, and ignores one
/// that ended before. Closing it stops watching, not the sign-in; only
/// [cancel] stops that.
class McpSignInCubit({
  required final McpAuthenticationService _authentication,
  required final SessionRepository _sessions,
  required final McpInventoryRequest inventory,
  required final String serverKey,
}) extends Cubit<McpSignInState> {
  this : super(const McpSignInPreparing()) {
    _subscription = _authentication.states.listen((state) => _onAuthentication(authentication: state));
    unawaited(_begin());
  }
  late final StreamSubscription<McpAuthenticationClientState> _subscription;

  var _phase = _Phase.preparingSession;

  /// Whether the sign-in page still opens by itself at its first challenge.
  var _opensBrowser = true;

  /// The attempt on this server that ended before this sign-in began.
  String? _endedAttemptId;

  McpServerTarget get _target => McpServerTarget(scope: inventory.scope, serverKey: serverKey);

  /// Signs in again after the sign-in stopped or failed.
  Future<void> retry() async {
    switch (state) {
      case McpSignInStopped() || McpSignInFailed() || McpSignInSessionRefused():
        await _begin();
      case McpSignInPreparing() || McpSignInApproving() || McpSignInFinishing() || McpSignInConnected():
        return;
    }
  }

  /// Opens the sign-in page again, as the user asked.
  Future<void> openBrowser() => _authentication.openBrowser();

  /// Stops the sign-in: before it starts on the computer, it never does.
  Future<void> cancel() async {
    _phase = _Phase.halted;
    await _authentication.cancel();
  }

  Future<void> _begin() async {
    _opensBrowser = true;
    _endedAttemptId = null;
    _phase = _Phase.preparingSession;
    emit(const McpSignInPreparing());
    final current = _authentication.currentState;
    final existing = _ownAttempt(state: current);
    // A sign-in of this server already running is the one to finish.
    if (existing != null && _running(state: _observed(state: current))) {
      _phase = _Phase.signingIn;
      _onAuthentication(authentication: current);
      return;
    }
    _endedAttemptId = existing?.attemptId;
    final session = switch (inventory.scope) {
      McpSessionScope(:final sessionId) => await _sessions.startSessionProcess(sessionId: sessionId),
      McpHarnessScope() || McpProjectScope() => const SessionProcessStartReady(),
    };
    if (isClosed || _phase != _Phase.preparingSession) return;
    switch (session) {
      case SessionProcessStartReady():
        break;
      case SessionProcessStartRefused(:final message?) when message.trim().isNotEmpty:
        _phase = _Phase.halted;
        emit(McpSignInSessionRefused(message: message.trim()));
        return;
      case SessionProcessStartRefused() || SessionProcessStartFailure():
        _phase = _Phase.halted;
        emit(const McpSignInFailed(problem: McpSignInProblem.sessionNotStarted));
        return;
    }
    // Until the start answers, its pending state and any earlier answer say
    // nothing about this sign-in; only its own attempt does.
    _phase = _Phase.startingSignIn;
    await _authentication.start(
      request: McpAuthenticationStartRequest(pluginId: inventory.pluginId, target: _target),
    );
    if (isClosed || _phase != _Phase.startingSignIn) return;
    _phase = _Phase.signingIn;
    _onAuthentication(authentication: _authentication.currentState);
  }

  void _onAuthentication({required McpAuthenticationClientState authentication}) {
    if (isClosed) return;
    final next = switch (_phase) {
      _Phase.preparingSession || _Phase.halted => null,
      _Phase.startingSignIn => _ownState(authentication: authentication) ?? const McpSignInPreparing(),
      _Phase.signingIn => _ownState(authentication: authentication) ?? _otherState(authentication: authentication),
    };
    if (next == null) return;
    if (next is McpSignInApproving && next.browser == McpSignInBrowser.closed && _opensBrowser) {
      _opensBrowser = false;
      unawaited(_authentication.openBrowser());
    }
    if (next is McpSignInStopped || next is McpSignInFailed || next is McpSignInConnected) _phase = _Phase.halted;
    emit(next);
  }

  /// This sign-in's state from its own attempt, or null without one.
  McpSignInState? _ownState({required McpAuthenticationClientState authentication}) {
    final observation = authentication.observation;
    if (observation is! McpAuthenticationObserved || _ownAttempt(state: authentication) == null) return null;
    return switch (observation.state) {
      McpAuthenticationStarting() => const McpSignInPreparing(),
      McpAuthenticationCallbackChallenge() => McpSignInApproving(
        browser: switch (authentication.browser) {
          McpAuthenticationBrowserIdle() => McpSignInBrowser.closed,
          McpAuthenticationBrowserOpening() => McpSignInBrowser.opening,
          McpAuthenticationBrowserWaiting() => McpSignInBrowser.open,
          McpAuthenticationBrowserBlocked() => McpSignInBrowser.blocked,
          McpAuthenticationBrowserFailed() => McpSignInBrowser.failed,
        },
      ),
      McpAuthenticationSettling() => const McpSignInFinishing(),
      McpAuthenticationCompleted() => const McpSignInConnected(),
      McpAuthenticationCancelled() => const McpSignInStopped(reason: McpSignInStopReason.cancelled),
      McpAuthenticationFailed(:final reason) => switch (reason) {
        McpAuthenticationFailureReason.declined => const McpSignInStopped(reason: McpSignInStopReason.declined),
        McpAuthenticationFailureReason.expired => const McpSignInStopped(reason: McpSignInStopReason.expired),
        McpAuthenticationFailureReason.nativeTrustRequired ||
        McpAuthenticationFailureReason.nativeFailure ||
        McpAuthenticationFailureReason.interrupted ||
        McpAuthenticationFailureReason.unknown => const McpSignInFailed(problem: McpSignInProblem.failedOnComputer),
      },
      McpAuthenticationIdle() || McpAuthenticationUnknown() => null,
    };
  }

  /// This sign-in's state once its start answered without an attempt of its
  /// own: why it did not start, or still waiting.
  McpSignInState _otherState({required McpAuthenticationClientState authentication}) {
    if (authentication.request case McpAuthenticationRequestRejected(:final response)) {
      return McpSignInFailed(problem: _problem(response: response));
    }
    if (authentication.request is McpAuthenticationRequestPending) return const McpSignInPreparing();
    return switch (authentication.observation) {
      McpAuthenticationOffline() => const McpSignInFailed(problem: McpSignInProblem.offline),
      McpAuthenticationIdentityUnavailable() => const McpSignInFailed(problem: McpSignInProblem.unknown),
      McpAuthenticationReadFailure(:final response) => McpSignInFailed(problem: _problem(response: response)),
      McpAuthenticationObserved(:final state) when _running(state: state) => const McpSignInFailed(
        problem: McpSignInProblem.otherSignInRunning,
      ),
      // An uncertain start recovers through the next read.
      McpAuthenticationLoading() || McpAuthenticationObserved() => const McpSignInPreparing(),
    };
  }

  /// The attempt on this server, unless it ended before this sign-in began.
  McpAuthenticationAttempt? _ownAttempt({required McpAuthenticationClientState state}) {
    final observation = state.observation;
    if (observation is! McpAuthenticationObserved) return null;
    final attempt = mcpAuthenticationAttempt(state: observation.state);
    if (attempt == null ||
        attempt.attemptId == _endedAttemptId ||
        attempt.pluginId != inventory.pluginId ||
        attempt.target != _target) {
      return null;
    }
    return attempt;
  }

  McpAuthenticationState? _observed({required McpAuthenticationClientState state}) => switch (state.observation) {
    McpAuthenticationObserved(:final state) => state,
    McpAuthenticationOffline() ||
    McpAuthenticationLoading() ||
    McpAuthenticationIdentityUnavailable() ||
    McpAuthenticationReadFailure() => null,
  };

  bool _running({required McpAuthenticationState? state}) =>
      state is McpAuthenticationStarting ||
      state is McpAuthenticationCallbackChallenge ||
      state is McpAuthenticationSettling;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}

enum _Phase() {
  /// Starting the agent's session.
  preparingSession,

  /// The sign-in's start is on its way.
  startingSignIn,
  signingIn,

  /// Settled, cancelled or refused: nothing more to follow.
  halted,
}

McpSignInProblem _problem({required McpAuthenticationResponse response}) => switch (response) {
  McpAuthenticationRouteMissing() => McpSignInProblem.bridgeTooOld,
  McpAuthenticationRequestFailed() => McpSignInProblem.offline,
  McpAuthenticationReceived(:final result) => switch (result) {
    McpAuthenticationBusy() => McpSignInProblem.otherSignInRunning,
    McpAuthenticationUnavailable(:final reason) => switch (reason) {
      McpAuthenticationUnavailableReason.targetNotFound => McpSignInProblem.serverNotFound,
      McpAuthenticationUnavailableReason.liveSessionRequired => McpSignInProblem.sessionNotStarted,
      McpAuthenticationUnavailableReason.unsupportedHarness ||
      McpAuthenticationUnavailableReason.unsupportedScope ||
      McpAuthenticationUnavailableReason.notSupported ||
      McpAuthenticationUnavailableReason.notImplemented ||
      McpAuthenticationUnavailableReason.nativeConfigurationRequired ||
      McpAuthenticationUnavailableReason.pluginInactive => McpSignInProblem.notSupported,
      McpAuthenticationUnavailableReason.attemptNotFound ||
      McpAuthenticationUnavailableReason.callbackRejected ||
      McpAuthenticationUnavailableReason.nativeCancellationUnavailable ||
      McpAuthenticationUnavailableReason.unknown => McpSignInProblem.unknown,
    },
    McpAuthenticationStateResult() || McpAuthenticationResultUnknown() => McpSignInProblem.unknown,
  },
};
