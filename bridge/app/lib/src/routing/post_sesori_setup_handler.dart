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
      throw sesoriSetupRefusalResponse(request: request, reason: error.reason);
    }
    return await _setup.state();
  }
}

/// The plain error a refused setup or new profile answers with.
RelayResponse sesoriSetupRefusalResponse({required RelayRequest request, required SesoriSetupRefusal reason}) {
  final (status, message) = switch (reason) {
    SesoriSetupRefusal.alreadySetUp => (409, "Sesori is already set up"),
    SesoriSetupRefusal.notSetUp => (409, "Sesori is not set up yet"),
    SesoriSetupRefusal.blankName => (400, "the profile name is blank"),
    SesoriSetupRefusal.harnessNotEligible => (400, "this harness cannot run Sesori"),
    SesoriSetupRefusal.harnessUnavailable => (409, "this harness cannot start a session now"),
  };
  return RelayResponse(id: request.id, status: status, headers: {}, body: message);
}
