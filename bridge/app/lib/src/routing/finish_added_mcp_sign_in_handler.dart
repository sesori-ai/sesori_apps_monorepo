import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../models/added_mcp_call.dart";
import "../repositories/mappers/added_mcp_server_mapper.dart";
import "../repositories/models/added_mcp_browser_sign_in.dart";
import "../repositories/models/added_mcp_server.dart";
import "../services/added_mcp_sign_in_service.dart";
import "request_handler.dart";

/// Handles `POST /added-mcp-servers/sign-in/finish`: signs in with what the
/// browser returned with, and stores the server when it then works.
class FinishAddedMcpSignInHandler({required final AddedMcpSignInService _signIns})
    extends BodyRequestHandler<FinishAddedMcpSignInRequest, FinishAddedMcpSignInResult> {
  this
    : super(
        method: HttpMethod.post,
        path: "/added-mcp-servers/sign-in/finish",
        fromJson: FinishAddedMcpSignInRequest.fromJson,
      );

  @override
  Future<FinishAddedMcpSignInResult> handle({
    required RelayRequest request,
    required FinishAddedMcpSignInRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.attemptId, label: "attempt id");
    try {
      final server = await _signIns.finish(attemptId: body.attemptId, returned: body.callbackUrl);
      return FinishAddedMcpSignInResult.signedIn(server: server.toSummary());
    } on AddedMcpRefusedException catch (error) {
      return FinishAddedMcpSignInResult.notSignedIn(problem: error.refusal.toAddProblem());
    } on AddedMcpSignInException catch (error) {
      Log.w("A sign-in to an MCP server failed: ${error.problem.name}");
      return FinishAddedMcpSignInResult.notSignedIn(problem: error.problem.toAddProblem());
    } on AddedMcpException catch (error) {
      Log.w("A sign-in to an MCP server failed: ${error.problem}");
      return FinishAddedMcpSignInResult.notSignedIn(problem: error.problem.toSignInProblem());
    }
  }
}
