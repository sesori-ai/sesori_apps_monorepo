import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../repositories/models/session_process_start_result.dart";
import "../repositories/session_repository.dart";
import "mcp_authentication_service.dart";
import "models/mcp_authentication_client_state.dart";
import "models/mcp_sign_in_start.dart";

/// Signs one MCP server in from the user's tap: starts the agent's session,
/// which may have stopped while idle, then the sign-in. A sign-in of the same
/// server already running is taken over instead of started again.
@lazySingleton
class McpSignInService({
  required final McpAuthenticationService _authentication,
  required final SessionRepository _sessions,
  required final ConnectionService _connectionService,
}) {
  Future<McpSignInStart> signIn({
    required McpInventoryRequest inventory,
    required String serverKey,
  }) async {
    final computer = _connectionService.currentComputer;
    final target = McpServerTarget(scope: inventory.scope, serverKey: serverKey);
    final observed = switch (_authentication.currentState.observation) {
      McpAuthenticationObserved(:final state) => state,
      McpAuthenticationOffline() ||
      McpAuthenticationLoading() ||
      McpAuthenticationIdentityUnavailable() ||
      McpAuthenticationReadFailure() => null,
    };
    final previous = switch (observed) {
      final state? => switch (mcpAuthenticationAttempt(state: state)) {
        final attempt? when attempt.pluginId == inventory.pluginId && attempt.target == target => attempt,
        _ => null,
      },
      null => null,
    };
    if (previous != null && observed != null && mcpAuthenticationRunning(state: observed)) {
      return McpSignInTracking(pluginId: inventory.pluginId, target: target, endedAttemptId: null);
    }
    final session = switch (inventory.scope) {
      McpSessionScope(:final sessionId) => await _sessions.startSessionProcess(
        computer: computer,
        sessionId: sessionId,
      ),
      McpHarnessScope() || McpProjectScope() => const SessionProcessStartReady(),
    };
    if (_connectionService.currentComputer.bridgeId != computer.bridgeId) return const McpSignInComputerLeft();
    switch (session) {
      case SessionProcessStartReady():
        break;
      case SessionProcessStartRefused(:final message?) when message.trim().isNotEmpty:
        return McpSignInSessionNotStarted(message: message.trim());
      case SessionProcessStartRefused() || SessionProcessStartFailure():
        return const McpSignInSessionNotStarted(message: null);
    }
    await _authentication.start(
      request: McpAuthenticationStartRequest(pluginId: inventory.pluginId, target: target),
    );
    return McpSignInTracking(
      pluginId: inventory.pluginId,
      target: target,
      endedAttemptId: previous?.attemptId,
    );
  }
}
