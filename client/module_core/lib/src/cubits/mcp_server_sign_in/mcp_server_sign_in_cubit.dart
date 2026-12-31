import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/request_computer.dart";
import "../../foundation/identity/added_mcp_attempt_id.dart";
import "../../services/added_mcp_sign_in_service.dart";
import "../../services/models/added_mcp_sign_in_outcome.dart";
import "mcp_server_sign_in_state.dart";

/// Signs the user in again to one added MCP server, while its sheet is open.
class McpServerSignInCubit({
  required final OnlyComputer _computer,
  required final AddedMcpSignInService _signIns,
  required final String _serverId,
}) extends Cubit<McpServerSignInState> {
  this : super(const McpServerSignInReady(failure: null));

  Future<void> signIn() async {
    if (state is! McpServerSignInReady) return;
    final attemptId = generateAddedMcpAttemptId();
    emit(McpServerSignInRunning(attemptId: attemptId, phase: null));
    final outcome = await _signIns.signIn(
      computer: _computer,
      attemptId: attemptId,
      target: AddedMcpSignInTarget.addedServer(serverId: _serverId),
      onPhase: ({required phase}) {
        if (!isClosed) emit(McpServerSignInRunning(attemptId: attemptId, phase: phase));
      },
    );
    if (isClosed) return;
    if (state case McpServerSignInRunning(attemptId: final current) when current == attemptId) {
      emit(switch (outcome) {
        AddedMcpSignInDone() => const McpServerSignInDone(),
        AddedMcpSignInCancelled() => const McpServerSignInReady(failure: null),
        final AddedMcpSignInFailure failure => McpServerSignInReady(failure: failure),
      });
    }
  }

  /// Opens the sign-in page, also again for a user who closed it.
  void openPage() {
    if (state case McpServerSignInRunning(:final attemptId)) {
      unawaited(_signIns.openPage(attemptId: attemptId));
    }
  }

  /// Stops the sign-in still running; the server keeps the state it had.
  void cancel() {
    if (state case McpServerSignInRunning(:final attemptId)) {
      emit(const McpServerSignInReady(failure: null));
      unawaited(_signIns.cancel(attemptId: attemptId));
    }
  }

  @override
  Future<void> close() async {
    if (!isClosed) cancel();
    await super.close();
  }
}
