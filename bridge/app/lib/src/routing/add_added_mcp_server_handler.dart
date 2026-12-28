import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../models/added_mcp_call.dart";
import "../repositories/mappers/added_mcp_server_mapper.dart";
import "../repositories/models/added_mcp_server.dart";
import "../services/added_mcp_server_service.dart";
import "request_handler.dart";

/// Handles `POST /added-mcp-servers/add`: tries an MCP server and adds it for
/// every agent of a profile, or answers why not.
class AddAddedMcpServerHandler({required final AddedMcpServerService _servers})
    extends BodyRequestHandler<AddAddedMcpServerRequest, AddAddedMcpServerResult> {
  this
    : super(
        method: HttpMethod.post,
        path: "/added-mcp-servers/add",
        fromJson: AddAddedMcpServerRequest.fromJson,
      );

  @override
  Future<AddAddedMcpServerResult> handle({
    required RelayRequest request,
    required AddAddedMcpServerRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.attemptId, label: "attempt id");
    requireNonEmpty(request: request, value: body.profileId, label: "profile id");
    final key = body.key;
    try {
      final server = await _servers.add(
        attemptId: body.attemptId,
        profileId: body.profileId,
        name: body.name,
        address: body.address,
        signIn: key == null ? const AddedMcpNewNoSignIn() : AddedMcpServerService.bearerSignIn(typed: key),
        access: const AddedMcpAllAgents(),
        purpose: null,
        claimRequest: null,
      );
      return AddAddedMcpServerResult.added(server: server.toSummary());
    } on AddedMcpRefusedException catch (error) {
      return AddAddedMcpServerResult.notAdded(problem: error.refusal.toAddProblem());
    } on AddedMcpException catch (error) {
      Log.w("An MCP server was not added: ${error.problem}");
      return AddAddedMcpServerResult.notAdded(problem: error.problem.toAddProblem(hasKey: key != null));
    }
  }
}
