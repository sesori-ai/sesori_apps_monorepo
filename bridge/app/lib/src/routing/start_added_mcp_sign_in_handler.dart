import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../models/added_mcp_call.dart";
import "../repositories/mappers/added_mcp_server_mapper.dart";
import "../repositories/models/added_mcp_browser_sign_in.dart";
import "../repositories/models/added_mcp_server.dart";
import "../services/added_mcp_sign_in_service.dart";
import "request_handler.dart";

/// Handles `POST /added-mcp-servers/sign-in/start`: answers the page on which
/// the user signs in to an MCP server, or why there is none.
class StartAddedMcpSignInHandler({required final AddedMcpSignInService _signIns})
    extends BodyRequestHandler<StartAddedMcpSignInRequest, StartAddedMcpSignInResult> {
  this
    : super(
        method: HttpMethod.post,
        path: "/added-mcp-servers/sign-in/start",
        fromJson: StartAddedMcpSignInRequest.fromJson,
      );

  @override
  Future<StartAddedMcpSignInResult> handle({
    required RelayRequest request,
    required StartAddedMcpSignInRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.attemptId, label: "attempt id");
    final purpose = switch (body.target) {
      AddedMcpSignInNewServer(:final profileId, :final name, :final address) => AddedMcpSignInToAdd(
        profileId: requireNonEmpty(request: request, value: profileId, label: "profile id"),
        name: name,
        address: address,
      ),
      AddedMcpSignInAddedServer(:final serverId) => AddedMcpSignInToAdded(
        serverId: requireNonEmpty(request: request, value: serverId, label: "server id"),
      ),
      AddedMcpSignInSetupRequest(:final todoId, :final note) => AddedMcpSignInToSetUp(
        todoId: requireNonEmpty(request: request, value: todoId, label: "To-do id"),
        note: note,
      ),
      AddedMcpSignInTargetUnknown() => throw buildErrorResponse(
        request: request,
        status: 400,
        message: "unknown target",
      ),
    };
    try {
      final (:serverHost, :page, :returnAddress) = await _signIns.start(attemptId: body.attemptId, purpose: purpose);
      return StartAddedMcpSignInResult.started(
        serverHost: serverHost,
        authorizationUrl: "$page",
        expectedCallbackUrl: "$returnAddress",
      );
    } on AddedMcpRefusedException catch (error) {
      return StartAddedMcpSignInResult.notStarted(problem: error.refusal.toAddProblem());
    } on AddedMcpSignInException catch (error) {
      Log.w("A sign-in to an MCP server did not start: ${error.problem.name}");
      return StartAddedMcpSignInResult.notStarted(problem: error.problem.toAddProblem());
    } on AddedMcpException catch (error) {
      Log.w("A sign-in to an MCP server did not start: ${error.problem}");
      return StartAddedMcpSignInResult.notStarted(problem: error.problem.toSignInStartProblem());
    }
  }
}
