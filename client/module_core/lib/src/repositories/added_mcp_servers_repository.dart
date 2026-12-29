import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/added_mcp_servers_api.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";

/// What became of adding an MCP server.
sealed class const AddedMcpServerAddOutcome();

final class const AddedMcpServerAdded() extends AddedMcpServerAddOutcome;

final class const AddedMcpServerNotAdded({required final AddedMcpServerProblem problem})
    extends AddedMcpServerAddOutcome;

/// The bridge's answer was lost or not understood, so the server may have
/// been added.
final class const AddedMcpServerAddUnconfirmed() extends AddedMcpServerAddOutcome;

@lazySingleton
class AddedMcpServersRepository({required final AddedMcpServersApi _api}) {
  /// The servers of [profileId], oldest first, or null when they could not be
  /// read.
  Future<List<AddedMcpServerSummary>?> list({required String profileId}) async {
    switch (await _api.list(profileId: profileId)) {
      case SuccessResponse(:final data):
        return data.servers;
      case ErrorResponse(:final error):
        logw("Could not load the added MCP servers", error);
        return null;
    }
  }

  /// Has the bridge try the server and add it for every agent of [profileId].
  /// A null [key] is a server without a sign-in.
  Future<AddedMcpServerAddOutcome> add({
    required OnlyComputer computer,
    required String attemptId,
    required String profileId,
    required String name,
    required String address,
    required String? key,
  }) async {
    final response = await _api.add(
      request: AddAddedMcpServerRequest(
        attemptId: attemptId,
        profileId: profileId,
        name: name,
        address: address,
        key: key,
      ),
      computer: computer,
    );
    switch (response) {
      case SuccessResponse(data: AddAddedMcpServerAdded()):
        return const AddedMcpServerAdded();
      case SuccessResponse(data: AddAddedMcpServerNotAdded(:final problem)):
        return AddedMcpServerNotAdded(problem: problem);
      case SuccessResponse(data: AddAddedMcpServerUnknown()):
        logw("The bridge answered adding an MCP server in a way this app doesn't know");
        return const AddedMcpServerAddUnconfirmed();
      case ErrorResponse(:final NonSuccessCodeError error):
        logw("The bridge refused to add an MCP server", error);
        return const AddedMcpServerNotAdded(problem: AddedMcpServerProblem.unknown);
      case ErrorResponse(:final error):
        logw("Adding an MCP server was not confirmed", error);
        return const AddedMcpServerAddUnconfirmed();
    }
  }

  /// Stops the try [attemptId]. One the bridge can't be told of ends there on
  /// its own.
  Future<void> cancelAdd({required OnlyComputer computer, required String attemptId}) async {
    if (await _api.cancelAdd(
          request: CancelAddedMcpServerAddRequest(attemptId: attemptId),
          computer: computer,
        )
        case ErrorResponse(
          :final error,
        )) {
      logw("Could not stop adding an MCP server", error);
    }
  }

  /// Whether the bridge removed the server, or already had.
  Future<bool> remove({required OnlyComputer computer, required String serverId}) async {
    switch (await _api.remove(
      request: RemoveAddedMcpServerRequest(serverId: serverId),
      computer: computer,
    )) {
      case SuccessResponse():
        return true;
      case ErrorResponse(:final error):
        logw("Could not remove an added MCP server", error);
        return false;
    }
  }
}
