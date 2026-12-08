import "package:sesori_shared/sesori_shared.dart";

import "../services/sesori_setup_service.dart";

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
