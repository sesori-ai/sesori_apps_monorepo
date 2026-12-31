import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../repositories/models/mcp_authentication_response.dart";
import "../../services/mcp_authentication_service.dart";
import "../../services/mcp_sign_in_service.dart";
import "../../services/models/mcp_authentication_client_state.dart";
import "../../services/models/mcp_sign_in_start.dart";
import "../../services/plugin_authentication_browser_service.dart";
import "mcp_sign_in_state.dart";

/// How long an answered start may stay without an attempt on the computer: as
/// long as one read of the computer may take.
const _attemptTimeout = Duration(seconds: 30);

/// Follows the sign-in of [serverKey], in the inventory [inventory] names,
/// that the user started from its To-do, and opens the sign-in page once it
/// is ready. Closing it stops watching, not the sign-in; only [cancel] stops
/// that.
class McpSignInCubit({
  required final McpAuthenticationService _authentication,
  required final McpSignInService _signIns,
  required final McpInventoryRequest inventory,
  required final String serverKey,
}) extends Cubit<McpSignInState> {
  this : super(const McpSignInPreparing()) {
    _authentication.sheetOpened();
    unawaited(_begin());
  }
  StreamSubscription<McpAuthenticationClientState>? _subscription;
  Timer? _attemptWait;

  /// The sign-in followed, once its start answered, until it settles.
  McpSignInTracking? _tracking;

  /// The first attempt seen for this sign-in. Another one on the same server, such as one started on another device,
  /// is neither followed nor cancelled.
  String? _attemptId;

  /// Whether the user cancelled; a start still on its way is then stopped.
  var _cancelled = false;

  /// Whether the sign-in page still opens by itself at its first challenge.
  var _opensBrowser = true;

  /// What the app last read from the computer when the start answered. An
  /// uncertain start waits for a newer read to tell whether it started.
  McpAuthenticationObservation? _observedAtStart;

  /// Whether [cancel] can stop this sign-in. Some harnesses only end their
  /// sign-in on their own; before the start answered, cancel stops it then.
  bool get canCancel {
    final tracking = _tracking;
    if (tracking == null) return true;
    final attempt = _ownAttempt(authentication: _authentication.currentState, tracking: tracking);
    return attempt?.cancellation != McpAuthenticationCancellation.nativeSettlement;
  }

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
    _cancelled = true;
    final tracking = _tracking;
    _tracking = null;
    if (tracking != null) await _cancelOwn(tracking: tracking);
  }

  Future<void> _cancelOwn({required McpSignInTracking tracking}) async {
    final attempt = _ownAttempt(authentication: _authentication.currentState, tracking: tracking);
    if (attempt != null) await _authentication.cancel();
  }

  McpAuthenticationAttempt? _ownAttempt({
    required McpAuthenticationClientState authentication,
    required McpSignInTracking tracking,
  }) {
    final attempt = tracking.attemptIn(state: authentication);
    return _attemptId == null || attempt?.attemptId == _attemptId ? attempt : null;
  }

  Future<void> _begin() async {
    _cancelled = false;
    _opensBrowser = true;
    _attemptWait?.cancel();
    _tracking = null;
    _attemptId = null;
    emit(const McpSignInPreparing());
    final start = await _signIns.signIn(inventory: inventory, serverKey: serverKey);
    if (_cancelled) {
      if (start is McpSignInTracking) await _cancelOwn(tracking: start);
      return;
    }
    if (isClosed) return;
    switch (start) {
      case McpSignInSessionNotStarted(:final message?):
        emit(McpSignInSessionRefused(message: message));
      case McpSignInSessionNotStarted():
        emit(const McpSignInFailed(problem: McpSignInProblem.sessionNotStarted));
      case McpSignInComputerLeft():
        emit(const McpSignInFailed(problem: McpSignInProblem.computerLeft));
      case McpSignInTracking():
        _tracking = start;
        _observedAtStart = _authentication.currentState.observation;
        // A new subscription starts at the current state. One from before could still deliver older states, which look
        // as if the computer had forgotten this sign-in.
        unawaited(_subscription?.cancel());
        _subscription = _authentication.states.listen((state) => _onAuthentication(authentication: state));
        _attemptWait = Timer(_attemptTimeout, _endWithoutAttempt);
    }
  }

  /// The computer can forget a sign-in before any read showed it here, and then nothing else ends it.
  void _endWithoutAttempt() {
    if (_tracking == null || _attemptId != null) return;
    _tracking = null;
    emit(const McpSignInFailed(problem: McpSignInProblem.failedOnComputer));
  }

  void _onAuthentication({required McpAuthenticationClientState authentication}) {
    final tracking = _tracking;
    if (isClosed || tracking == null) return;
    _attemptId ??= tracking.attemptIn(state: authentication)?.attemptId;
    final next =
        _ownState(authentication: authentication, tracking: tracking) ?? _otherState(authentication: authentication);
    if (next is McpSignInApproving && next.browser == McpSignInBrowser.closed && _opensBrowser) {
      _opensBrowser = false;
      unawaited(_authentication.openBrowser());
    }
    if (next is McpSignInStopped || next is McpSignInFailed || next is McpSignInConnected) _tracking = null;
    emit(next);
  }

  /// This sign-in's state from its own attempt, or null without one.
  McpSignInState? _ownState({
    required McpAuthenticationClientState authentication,
    required McpSignInTracking tracking,
  }) {
    final observation = authentication.observation;
    if (observation is! McpAuthenticationObserved) return null;
    if (_ownAttempt(authentication: authentication, tracking: tracking) == null) return null;
    return switch (observation.state) {
      McpAuthenticationStarting() => const McpSignInPreparing(),
      McpAuthenticationCallbackChallenge() => switch (authentication.browser) {
        McpAuthenticationBrowserReturned(:final computerAway) => McpSignInFinishing(computerAway: computerAway),
        McpAuthenticationBrowserReturnLost() => const McpSignInFailed(problem: McpSignInProblem.failedOnComputer),
        McpAuthenticationBrowserIdle() ||
        McpAuthenticationBrowserOpening() ||
        McpAuthenticationBrowserWaiting() ||
        McpAuthenticationBrowserBlocked() ||
        McpAuthenticationBrowserFailed() => McpSignInApproving(browser: _sheetBrowser(browser: authentication.browser)),
      },
      McpAuthenticationSettling() => McpSignInFinishing(
        computerAway: switch (authentication.browser) {
          McpAuthenticationBrowserReturned(:final computerAway) => computerAway,
          McpAuthenticationBrowserIdle() ||
          McpAuthenticationBrowserOpening() ||
          McpAuthenticationBrowserWaiting() ||
          McpAuthenticationBrowserReturnLost() ||
          McpAuthenticationBrowserBlocked() ||
          McpAuthenticationBrowserFailed() => false,
        },
      ),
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
      McpAuthenticationObserved(:final state) when mcpAuthenticationRunning(state: state) => const McpSignInFailed(
        problem: McpSignInProblem.otherSignInRunning,
      ),
      // The computer no longer knows the sign-in it waited for, such as after its bridge restarted.
      McpAuthenticationObserved() when _attemptId != null => const McpSignInFailed(
        problem: McpSignInProblem.failedOnComputer,
      ),
      // The start may not have reached the computer; a newer read without it means it did not.
      final McpAuthenticationObserved observed
          when authentication.request is McpAuthenticationRequestUncertain && !identical(observed, _observedAtStart) =>
        const McpSignInFailed(problem: McpSignInProblem.offline),
      McpAuthenticationLoading() || McpAuthenticationObserved() => const McpSignInPreparing(),
    };
  }

  @override
  Future<void> close() async {
    if (!isClosed) _authentication.sheetClosed();
    _attemptWait?.cancel();
    await _subscription?.cancel();
    await super.close();
  }
}

McpSignInBrowser _sheetBrowser({required McpAuthenticationBrowserState browser}) => switch (browser) {
  McpAuthenticationBrowserIdle() => McpSignInBrowser.closed,
  McpAuthenticationBrowserOpening() => McpSignInBrowser.opening,
  McpAuthenticationBrowserWaiting() || McpAuthenticationBrowserReturned() => McpSignInBrowser.open,
  McpAuthenticationBrowserReturnLost() => McpSignInBrowser.failed,
  McpAuthenticationBrowserBlocked() => McpSignInBrowser.blocked,
  McpAuthenticationBrowserFailed(:final failure) => switch (failure.innerError) {
    PluginAuthenticationListenerLostException() => McpSignInBrowser.lost,
    _ => McpSignInBrowser.failed,
  },
};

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
