import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show AuthUser;

import "../api/bridge_registration_record.dart";
import "../foundation/bridge_process_desired_state.dart";
import "../foundation/control_channel_server.dart";
import "../services/bridge_process_service.dart";
import "../services/control_command_service.dart";
import "../services/desktop_attention_service.dart";
import "../services/desktop_instance_service.dart";
import "../trackers/bridge_status_tracker.dart";
import "../trackers/desktop_logout_tracker.dart";

/// Result of the interim device-local desktop logout sequence.
enum DesktopLogoutOutcome() {
  completed,
  desiredStatePersistenceFailed,
  bridgeStopFailed,
  localSessionClearFailed,
}

/// Layer-4 owner of cross-service desktop logout ordering.
///
/// The supervised helper must unregister/stop while the GUI still has an
/// authenticated session. The GUI then retries deletion using its persisted
/// account-bound bridge registration before clearing local credentials; callers
/// remain unaware of the sequence.
@lazySingleton
class DesktopLogoutOrchestrator({
  required final BridgeProcessService processService,
  required final ControlCommandService controlCommandService,
  required final DesktopInstanceService instanceService,
  required final BridgeRepository bridgeRepository,
  required final BridgeStatusTracker statusTracker,
  required final DesktopLogoutTracker logoutTracker,
  required final ProductAnalyticsService productAnalyticsService,
  required final DesktopAttentionService attentionService,
  required final AuthSession authSession,
}) {
  static const Duration _bridgeDeletionTimeout = Duration(seconds: 10);

  final BridgeProcessService _processService = processService;
  final ControlCommandService _controlCommandService = controlCommandService;
  final DesktopInstanceService _instanceService = instanceService;
  final BridgeRepository _bridgeRepository = bridgeRepository;
  final BridgeStatusTracker _statusTracker = statusTracker;
  final DesktopLogoutTracker _logoutTracker = logoutTracker;
  final ProductAnalyticsService _productAnalyticsService = productAnalyticsService;
  final DesktopAttentionService _attentionService = attentionService;
  final AuthSession _authSession = authSession;
  Future<DesktopLogoutOutcome>? _activeLogout;

  Future<DesktopLogoutOutcome> logoutCurrentDevice() => _run(deletedAccountId: null);

  /// Ends what is left of an account the server deleted and this app has
  /// already signed out of: the supervised bridge and its registration here.
  /// Nothing about it stops at a failure, as there is no session to go back to.
  /// The bridge stays on for another account that signed in meanwhile.
  Future<void> finishAccountDeletion({required String userId}) async {
    if (_authSession.currentState case AuthAuthenticated(:final user) when user.id != userId) {
      return await _forgetRegisteredBridge(accountId: userId);
    }
    await _run(deletedAccountId: userId);
  }

  Future<DesktopLogoutOutcome> _run({required String? deletedAccountId}) {
    final Future<DesktopLogoutOutcome>? existing = _activeLogout;
    if (existing != null) {
      return existing;
    }
    _logoutTracker.markInProgress();
    final attentionCleanup = _suspendAndClearAttentionForLogout();
    final Future<DesktopLogoutOutcome> rawOperation = _performLogout(
      attentionCleanup: attentionCleanup,
      deletedAccountId: deletedAccountId,
    );
    final joinedOperation = _joinAttentionCleanup(
      logoutOperation: rawOperation,
      attentionCleanup: attentionCleanup,
    );
    final finalizedOperation = _finalizeAttentionAfterLogout(operation: joinedOperation);
    late final Future<DesktopLogoutOutcome> operation;
    operation = finalizedOperation.whenComplete(() {
      _logoutTracker.markIdle();
      if (identical(_activeLogout, operation)) {
        _activeLogout = null;
      }
    });
    _activeLogout = operation;
    return operation;
  }

  Future<DesktopLogoutOutcome> _joinAttentionCleanup({
    required Future<DesktopLogoutOutcome> logoutOperation,
    required Future<void> attentionCleanup,
  }) async {
    try {
      return await logoutOperation;
    } finally {
      // Early persistence/stop failures must not resume attention while the
      // service's asynchronous cancel-all operation is still completing.
      await attentionCleanup;
    }
  }

  Future<DesktopLogoutOutcome> _finalizeAttentionAfterLogout({
    required Future<DesktopLogoutOutcome> operation,
  }) async {
    try {
      final outcome = await operation;
      if (outcome == DesktopLogoutOutcome.completed) {
        _attentionService.completeSuccessfulLogout();
      } else {
        _attentionService.resumeAfterLogoutAttempt();
      }
      return outcome;
    } on Object {
      _attentionService.resumeAfterLogoutAttempt();
      rethrow;
    }
  }

  Future<DesktopLogoutOutcome> _performLogout({
    required Future<void> attentionCleanup,
    required String? deletedAccountId,
  }) async {
    _instanceService.cancelPendingBridgeRestore();
    try {
      await _instanceService.writeBridgeDesiredState(state: BridgeProcessDesiredState.off);
    } on Object catch (error, stackTrace) {
      logw("Desktop logout: bridge Off could not be persisted", error, stackTrace);
      if (deletedAccountId == null) return DesktopLogoutOutcome.desiredStatePersistenceFailed;
    }

    bool bridgeStopped = false;
    try {
      // Claim the stop before sending the command so an immediate helper exit
      // is marked expected. An ordinary stop already in flight owns its
      // shutdown request; sending unregister after it would dispose the
      // helper's token service too early.
      final BridgeProcessStopRequest stopRequest = _processService.requestStopForLogout();
      if (stopRequest.shouldSendUnregister) {
        bool unregisterDelivered = false;
        try {
          // The helper's own unregister path is deliberately unacknowledged
          // and best-effort. A missing socket is expected when the helper is
          // already dead; the GUI deletion below is the durable fallback.
          _controlCommandService.unregisterAndExit();
          unregisterDelivered = true;
        } on ControlHelperNotConnectedException catch (error, stackTrace) {
          logd("Supervised bridge is not connected for unregister; using GUI fallback", error, stackTrace);
        } on Object catch (error, stackTrace) {
          logw("Failed to send the supervised bridge unregister command", error, stackTrace);
        }
        if (!unregisterDelivered) {
          // Wake the same pending stop and let the process service send one
          // ordinary shutdown signal instead of waiting for the full grace
          // period as though a command had been delivered.
          await _processService.fallbackStopAfterUnregisterFailure();
        }
      } else {
        logd("Joining the existing ordinary bridge stop; unregister command not sent");
      }
      await stopRequest.completion;
      bridgeStopped = true;
    } on Object catch (error, stackTrace) {
      logw("Desktop logout: the supervised bridge could not stop", error, stackTrace);
    }

    if (deletedAccountId != null) {
      await _forgetRegisteredBridge(accountId: deletedAccountId);
      await attentionCleanup;
      return DesktopLogoutOutcome.completed;
    }

    // This attempt is intentionally independent of both the control command
    // and process teardown. The persisted id is what covers a dead helper and
    // a helper whose own network unregister timed out.
    await _deleteRegisteredBridge();

    if (!bridgeStopped) {
      // Preserve the pre-existing safety boundary: when a helper may still be
      // alive, do not clear the GUI's credentials out from under it.
      return DesktopLogoutOutcome.bridgeStopFailed;
    }

    try {
      await _productAnalyticsService.prepareForLogout();
    } on Object catch (error, stackTrace) {
      // Analytics preparation is best effort: it must not trap a user in the
      // signed-in state when preference persistence is unavailable.
      logw("Failed to prepare product analytics for desktop logout", error, stackTrace);
    }

    await attentionCleanup;

    try {
      await _authSession.logoutCurrentDevice();
      return DesktopLogoutOutcome.completed;
    } on Object catch (error, stackTrace) {
      await _resumeProductAnalyticsAfterFailedLogout();
      logw("Device-local sign-out failed", error, stackTrace);
      return DesktopLogoutOutcome.localSessionClearFailed;
    }
  }

  Future<void> _suspendAndClearAttentionForLogout() async {
    try {
      await _attentionService.suspendAndClearForLogout();
    } on Object catch (error, stackTrace) {
      // The attention owner normally absorbs native cleanup failures. Preserve
      // best-effort logout if an unexpected service-level failure escapes.
      logw("Failed to settle desktop attention before logout", error, stackTrace);
    }
  }

  Future<void> _resumeProductAnalyticsAfterFailedLogout() async {
    try {
      await _productAnalyticsService.resumeAfterFailedLogout();
    } on Object catch (error, stackTrace) {
      logw("Failed to resume product analytics after desktop logout failed", error, stackTrace);
    }
  }

  /// The server deleted the registration together with its account.
  Future<void> _forgetRegisteredBridge({required String accountId}) async {
    final BridgeRegistrationRecord? registration = _statusTracker.registeredBridge;
    // Another account's record stays, so its owner can still remove it.
    if (registration == null || registration.accountId != accountId) return;
    try {
      await _statusTracker.clearBridgeId(registration: registration);
    } on Object catch (error, stackTrace) {
      logw("Failed to clear the deleted account's desktop bridge id", error, stackTrace);
    }
  }

  Future<void> _deleteRegisteredBridge() async {
    final BridgeRegistrationRecord? registration = _statusTracker.registeredBridge;
    if (registration == null) {
      return;
    }

    final String? currentAccountId = await _resolveCurrentAccountId();
    if (currentAccountId != registration.accountId) {
      // The record may belong to an earlier account that logged out while
      // offline, or the locally valid token may not yet have a recoverable
      // user record. Never submit its id with an unverified bearer token, and
      // retain it so the owning account can retry later.
      logd("Skipping desktop bridge deletion because its owner is not verified as signed in");
      return;
    }

    final ApiResponse<void> response;
    try {
      response = await _bridgeRepository.deleteBridge(bridgeId: registration.bridgeId).timeout(_bridgeDeletionTimeout);
    } on Object catch (error, stackTrace) {
      logw("Failed to unregister the desktop bridge; continuing local logout", error, stackTrace);
      return;
    }

    switch (response) {
      case SuccessResponse():
        try {
          await _statusTracker.clearBridgeId(registration: registration);
        } on Object catch (error, stackTrace) {
          // The server-side registration is already gone. Retain the local id
          // for a future retry if its cleanup cannot be persisted now.
          logw("Failed to clear the persisted desktop bridge id", error, stackTrace);
        }
      case ErrorResponse(:final error):
        logw("Failed to unregister the desktop bridge; continuing local logout", error);
    }
  }

  Future<String?> _resolveCurrentAccountId() async {
    final AuthState authState = _authSession.currentState;
    if (authState case AuthAuthenticated(:final user)) {
      return user.id;
    }
    if (authState is! AuthInitial) {
      return null;
    }

    // AuthGate supports a token-only signed-in posture when the cached user
    // was unavailable. Ask the auth session to verify that token before using
    // the persisted registration owner for an authenticated DELETE.
    final AuthUser? recoveredUser;
    try {
      recoveredUser = await _authSession.getCurrentUser();
    } on Object catch (error, stackTrace) {
      logw("Failed to verify the current account before desktop bridge deletion", error, stackTrace);
      return null;
    }
    if (recoveredUser == null) {
      return null;
    }

    // A concurrent auth transition may have changed the account while the
    // verification request was in flight. Accept the token-only posture only
    // if it is still the initial state; any authenticated replacement must
    // match the verified user exactly.
    final AuthState latestState = _authSession.currentState;
    if (latestState case AuthAuthenticated(:final user)) {
      return user.id == recoveredUser.id ? recoveredUser.id : null;
    }
    return latestState is AuthInitial ? recoveredUser.id : null;
  }
}
