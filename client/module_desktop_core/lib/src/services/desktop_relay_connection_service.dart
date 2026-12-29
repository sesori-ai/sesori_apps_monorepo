import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../trackers/bridge_status_tracker.dart";

/// Layer-3 owner of the desktop destination's auth-to-relay startup handoff.
///
/// [ConnectionService] normally starts from an `AuthAuthenticated` emission.
/// A token-only local restore deliberately keeps the auth session in
/// `AuthInitial` while the desktop gate is already provisionally signed in, so
/// the signed-in destination needs an explicit lifecycle handoff. Keeping that
/// policy here prevents the presentation-only connection overlay cubit from
/// issuing transport commands.
@lazySingleton
class DesktopRelayConnectionService({
  required AuthSession authSession,
  required ConnectionService connectionService,
  required BridgeStatusTracker statusTracker,
}) {
  static const Duration _reconnectTimeout = Duration(seconds: 15);

  final AuthSession _authSession = authSession;
  final ConnectionService _connectionService = connectionService;
  final BridgeStatusTracker _statusTracker = statusTracker;

  /// Starts the relay connection once the signed-in desktop destination is
  /// visible. The auth-state check makes a destination transition racing a
  /// logout harmless, while allowing the provisional token-only state.
  Future<void> connectForAuthenticatedDestination() async {
    if (!await _hasAuthenticatedDestination()) {
      return;
    }
    await _connectionService.connectWithFreshAuthToken();
  }

  /// Re-establishes the authenticated desktop relay after supervised-helper
  /// recovery without exposing transport-state branching to the product shell.
  Future<void> recoverForAuthenticatedDestination() async {
    if (!await _hasAuthenticatedDestination()) {
      return;
    }
    if (_connectionService.currentStatus is ConnectionDisconnected) {
      await _connectionService.connectWithFreshAuthToken();
      return;
    }
    await _connectionService.reconnectAndAwaitOutcome(timeout: _reconnectTimeout);
  }

  /// Reconnects an app that stopped at a refusal on this computer, once this
  /// computer's own bridge is back. A connection to another computer keeps its
  /// refusal, which only the user retries.
  Future<void> recoverFromRefusal() async {
    // Checked again after the sign-in check, as the target can change meanwhile.
    if (!_wasRefusedOnThisComputer || !await _hasAuthenticatedDestination() || !_wasRefusedOnThisComputer) {
      return;
    }
    await _connectionService.reconnectAndAwaitOutcome(timeout: _reconnectTimeout);
  }

  /// A refused connection without a target doesn't count: the relay picked the
  /// computer, which can be another one. The app moves to this computer by
  /// itself once its bridge registers with a new id.
  bool get _wasRefusedOnThisComputer => switch (_connectionService.currentStatus) {
    ConnectionLost(:final reason, :final config) =>
      reason != ConnectionLostReason.dropped &&
          config.bridgeId != null &&
          config.bridgeId == _statusTracker.status.bridgeId,
    ConnectionDisconnected() || ConnectionConnected() || ConnectionReconnecting() || ConnectionBridgeOffline() => false,
  };

  Future<bool> _hasAuthenticatedDestination() async {
    switch (_authSession.currentState) {
      case AuthAuthenticated():
        return true;
      case AuthInitial():
        final bool hasLocalSession;
        try {
          hasLocalSession = await _authSession.hasLocallyValidSession();
        } on Object catch (error, stackTrace) {
          logw("Failed to verify the provisional desktop session before relay startup", error, stackTrace);
          return false;
        }
        if (!hasLocalSession) {
          return false;
        }
        return switch (_authSession.currentState) {
          AuthInitial() || AuthAuthenticated() => true,
          AuthUnauthenticated() || AuthAuthenticating() || AuthFailed() => false,
        };
      case AuthUnauthenticated() || AuthAuthenticating() || AuthFailed():
        return false;
    }
  }
}
