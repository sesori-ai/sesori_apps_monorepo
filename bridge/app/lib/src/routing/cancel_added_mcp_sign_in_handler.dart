import "package:sesori_shared/sesori_shared.dart";

import "../services/added_mcp_sign_in_service.dart";
import "request_handler.dart";

/// Handles `POST /added-mcp-servers/sign-in/cancel`: ends a sign-in, so it adds
/// nothing.
class CancelAddedMcpSignInHandler({required final AddedMcpSignInService _signIns})
    extends BodyRequestHandler<CancelAddedMcpSignInRequest, SuccessEmptyResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/added-mcp-servers/sign-in/cancel",
        fromJson: CancelAddedMcpSignInRequest.fromJson,
      );

  @override
  Future<SuccessEmptyResponse> handle({
    required RelayRequest request,
    required CancelAddedMcpSignInRequest body,
  }) async {
    _signIns.cancel(attemptId: body.attemptId);
    return const SuccessEmptyResponse();
  }
}
