import "package:sesori_shared/sesori_shared.dart";

import "../services/sesori_setup_service.dart";
import "request_handler.dart";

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
      await _setup.setUp(profileName: body.profileName, pluginId: body.pluginId);
    } on SesoriSetupRefusedException catch (error) {
      throw switch (error.reason) {
        SesoriSetupRefusal.alreadySetUp => buildErrorResponse(
          request: request,
          status: 409,
          message: "Sesori is already set up",
        ),
        SesoriSetupRefusal.blankName => buildErrorResponse(
          request: request,
          status: 400,
          message: "the profile name is blank",
        ),
        SesoriSetupRefusal.harnessNotEligible => buildErrorResponse(
          request: request,
          status: 400,
          message: "this harness cannot run Sesori",
        ),
        SesoriSetupRefusal.harnessUnavailable => buildErrorResponse(
          request: request,
          status: 409,
          message: "this harness cannot start a session now",
        ),
      };
    }
    return await _setup.state();
  }
}
