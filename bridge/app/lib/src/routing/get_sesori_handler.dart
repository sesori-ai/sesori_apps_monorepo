import "package:sesori_shared/sesori_shared.dart";

import "../services/sesori_setup_service.dart";
import "request_handler.dart";

/// Handles `GET /sesori`: the Sesori profiles and the harnesses an
/// orchestrator can run on.
class GetSesoriHandler({required final SesoriSetupService _setup}) extends GetRequestHandler<SesoriState> {
  this : super(path: "/sesori");

  @override
  Future<SesoriState> handle({required RelayRequest request}) => _setup.state();
}
