import "package:sesori_shared/sesori_shared.dart";

import "../services/sesori_setup_service.dart";
import "request_handler.dart";
import "sesori_setup_refusal_response.dart";

/// Handles `POST /sesori/setup`: sets Sesori up on a harness and returns the
/// new [SesoriState].
class PostSesoriSetupHandler({required final SesoriSetupService _setup})
    extends BodyRequestHandler<SesoriSetupRequest, SesoriState> {
  this
    : super(
        method: HttpMethod.post,
        path: "/sesori/setup",
        fromJson: SesoriSetupRequest.fromJson,
      );

  @override
  Future<SesoriState> handle({required RelayRequest request, required SesoriSetupRequest body}) async {
    try {
      await _setup.setUp(profileName: body.profileName, pluginId: body.pluginId, accountId: body.accountId);
    } on SesoriSetupRefusedException catch (error) {
      throw sesoriSetupRefusalResponse(request: request, reason: error.reason);
    }
    return await _setup.state();
  }
}
