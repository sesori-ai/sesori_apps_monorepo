import "dart:async";

import "package:bloc/bloc.dart";

import "../../capabilities/server_connection/request_computer.dart";
import "../../foundation/identity/added_mcp_attempt_id.dart";
import "../../repositories/added_mcp_servers_repository.dart";
import "add_mcp_server_state.dart";

/// Adds one MCP server for every agent of a profile. The key is only passed
/// on, never kept here.
class AddMcpServerCubit({
  required final OnlyComputer _computer,
  required final AddedMcpServersRepository _repository,
  required final String _profileId,
}) extends Cubit<AddMcpServerState> {
  this : super(const AddMcpServerEditing(failure: null));

  /// Has the computer try the server and add it when that worked. A null
  /// [key] is a server without a sign-in.
  Future<void> add({required String name, required String address, required String? key}) async {
    if (state is! AddMcpServerEditing) return;
    final attemptId = generateAddedMcpAttemptId();
    emit(AddMcpServerTrying(attemptId: attemptId));
    final outcome = await _repository.add(
      attemptId: attemptId,
      profileId: _profileId,
      name: name,
      address: address,
      key: key,
      computer: _computer,
    );
    if (isClosed) return;
    // A try the user stopped changes nothing anymore.
    if (state case AddMcpServerTrying(attemptId: final current) when current == attemptId) {
      emit(switch (outcome) {
        AddedMcpServerAdded() => const AddMcpServerDone(),
        AddedMcpServerNotAdded(:final problem) => AddMcpServerEditing(
          failure: AddMcpServerRefused(problem: problem, name: name),
        ),
        AddedMcpServerAddUnconfirmed() => const AddMcpServerEditing(failure: AddMcpServerUnconfirmed()),
      });
    }
  }

  /// Stops the try still running, so it adds nothing.
  void cancel() {
    if (state case AddMcpServerTrying(:final attemptId)) {
      emit(const AddMcpServerEditing(failure: null));
      unawaited(_repository.cancelAdd(attemptId: attemptId, computer: _computer));
    }
  }

  @override
  Future<void> close() async {
    if (!isClosed) cancel();
    await super.close();
  }
}
