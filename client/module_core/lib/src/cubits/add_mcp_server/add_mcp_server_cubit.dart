import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/request_computer.dart";
import "../../foundation/identity/added_mcp_attempt_id.dart";
import "../../repositories/added_mcp_servers_repository.dart";
import "../../services/added_mcp_sign_in_service.dart";
import "../../services/models/added_mcp_sign_in_outcome.dart";
import "add_mcp_server_state.dart";

/// Adds one MCP server for every agent of a profile. The key is only passed
/// on, never kept here.
class AddMcpServerCubit({
  required final OnlyComputer _computer,
  required final AddedMcpServersRepository _repository,
  required final AddedMcpSignInService _signIns,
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

  /// Has the user sign in to the server in the browser, and adds it then.
  Future<void> signIn({required String name, required String address}) async {
    if (state is! AddMcpServerEditing) return;
    final attemptId = generateAddedMcpAttemptId();
    emit(AddMcpServerSigningIn(attemptId: attemptId, phase: null));
    final outcome = await _signIns.signIn(
      computer: _computer,
      attemptId: attemptId,
      target: AddedMcpSignInTarget.newServer(profileId: _profileId, name: name, address: address),
      onPhase: ({required phase}) {
        if (!isClosed) emit(AddMcpServerSigningIn(attemptId: attemptId, phase: phase));
      },
    );
    if (isClosed) return;
    if (state case AddMcpServerSigningIn(attemptId: final current) when current == attemptId) {
      emit(switch (outcome) {
        AddedMcpSignInDone() => const AddMcpServerDone(),
        AddedMcpSignInCancelled() => const AddMcpServerEditing(failure: null),
        final AddedMcpSignInFailure failure => AddMcpServerEditing(
          failure: AddMcpServerSignInFailed(failure: failure, name: name),
        ),
      });
    }
  }

  /// Opens the sign-in page, also again for a user who closed it.
  void openPage() {
    if (state case AddMcpServerSigningIn(:final attemptId)) {
      unawaited(_signIns.openPage(attemptId: attemptId));
    }
  }

  /// Stops the try or sign-in still running, so it adds nothing.
  void cancel() {
    switch (state) {
      case AddMcpServerTrying(:final attemptId):
        emit(const AddMcpServerEditing(failure: null));
        unawaited(_repository.cancelAdd(attemptId: attemptId, computer: _computer));
      case AddMcpServerSigningIn(:final attemptId):
        emit(const AddMcpServerEditing(failure: null));
        unawaited(_signIns.cancel(attemptId: attemptId));
      case AddMcpServerEditing() || AddMcpServerDone():
        break;
    }
  }

  @override
  Future<void> close() async {
    if (!isClosed) cancel();
    await super.close();
  }
}
