import "dart:async";

import "package:bloc/bloc.dart";

import "../../capabilities/server_connection/request_computer.dart";
import "../../foundation/identity/added_mcp_attempt_id.dart";
import "../../repositories/added_mcp_servers_repository.dart";
import "../../repositories/inbox_repository.dart";
import "../../repositories/models/mcp_server_setup_outcome.dart";
import "mcp_server_setup_state.dart";

/// The user's answer to one MCP server setup request, while its page is open.
/// The key is only passed on: neither the state nor this cubit keeps it.
class McpServerSetupCubit({
  required final InboxRepository _inbox,
  required final AddedMcpServersRepository _servers,

  /// The computer the request came from: a typed key reaches no other.
  required final OnlyComputer _computer,
  required final String _todoId,
}) extends Cubit<McpServerSetupState> {
  /// Bumped by every answer and by Cancel, so only the running one lands.
  int _attempt = 0;

  this : super(const McpServerSetupEditing(failure: null));

  /// Has the computer try the server, and add or change it when that worked.
  Future<void> allow({required String? note, required String? key}) {
    final attemptId = generateAddedMcpAttemptId();
    return _answer(
      sending: McpServerSetupTrying(attemptId: attemptId),
      send: () =>
          _inbox.allowSetup(computer: _computer, todoId: _todoId, note: note, key: key, attemptId: attemptId),
      failureOf: ({required outcome}) => switch (outcome) {
        McpServerSetupTryFailed(:final problem) => McpServerSetupRefused(problem: problem),
        McpServerSetupUnconfirmed() => const McpServerSetupAllowUnconfirmed(),
      },
    );
  }

  Future<void> decline({required String? note}) => _answer(
    sending: const McpServerSetupDeclining(),
    send: () => _inbox.declineSetup(computer: _computer, todoId: _todoId, note: note),
    failureOf: ({required outcome}) => const McpServerSetupDeclineFailed(),
  );

  Future<void> _answer({
    required McpServerSetupState sending,
    required Future<McpServerSetupOutcome> Function() send,
    required McpServerSetupFailure Function({required McpServerSetupNotCounted outcome}) failureOf,
  }) async {
    if (state is! McpServerSetupEditing) return;
    final attempt = ++_attempt;
    emit(sending);
    final outcome = await send();
    if (isClosed || attempt != _attempt) return;
    emit(switch (outcome) {
      McpServerSetupAnswered() => const McpServerSetupDone(),
      McpServerSetupNotOpen() => const McpServerSetupClosed(),
      final McpServerSetupNotCounted outcome => McpServerSetupEditing(failure: failureOf(outcome: outcome)),
    });
  }

  /// Stops the try still running, so it changes nothing. When it had just
  /// ended, the Inbox shows the request as allowed.
  void cancel() {
    if (state case McpServerSetupTrying(:final attemptId)) {
      _attempt++;
      emit(const McpServerSetupEditing(failure: null));
      unawaited(_servers.cancelAdd(computer: _computer, attemptId: attemptId));
    }
  }

  @override
  Future<void> close() async {
    if (!isClosed) cancel();
    await super.close();
  }
}
