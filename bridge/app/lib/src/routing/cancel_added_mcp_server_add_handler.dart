import "package:sesori_shared/sesori_shared.dart";

import "../services/added_mcp_server_service.dart";
import "request_handler.dart";

/// Handles `POST /added-mcp-servers/add/cancel`: stops a try still running, so
/// it adds nothing.
class CancelAddedMcpServerAddHandler({required final AddedMcpServerService _servers})
    extends BodyRequestHandler<CancelAddedMcpServerAddRequest, SuccessEmptyResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/added-mcp-servers/add/cancel",
        fromJson: CancelAddedMcpServerAddRequest.fromJson,
      );

  @override
  Future<SuccessEmptyResponse> handle({
    required RelayRequest request,
    required CancelAddedMcpServerAddRequest body,
  }) async {
    _servers.cancelAdd(attemptId: body.attemptId);
    return const SuccessEmptyResponse();
  }
}
