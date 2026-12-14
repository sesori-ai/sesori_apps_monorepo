import "package:sesori_shared/sesori_shared.dart";

import "../services/sesori_setup_service.dart";
import "request_handler.dart";
import "sesori_setup_refusal_response.dart";

/// Handles `POST /sesori/profiles`: adds an empty profile, with its own
/// orchestrator on the harness asked for, to a computer where Sesori is set
/// up, and returns it.
class PostSesoriProfileHandler({required final SesoriSetupService _setup})
    extends BodyRequestHandler<SesoriSetupRequest, SesoriProfileSummary> {
  this
    : super(
        method: HttpMethod.post,
        path: "/sesori/profiles",
        fromJson: SesoriSetupRequest.fromJson,
      );

  @override
  Future<SesoriProfileSummary> handle({required RelayRequest request, required SesoriSetupRequest body}) async {
    try {
      return await _setup.addProfile(
        profileName: body.profileName,
        pluginId: body.pluginId,
        accountId: body.accountId,
      );
    } on SesoriSetupRefusedException catch (error) {
      throw sesoriSetupRefusalResponse(request: request, reason: error.reason);
    }
  }
}
