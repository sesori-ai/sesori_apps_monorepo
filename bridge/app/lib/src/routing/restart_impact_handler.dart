import "package:sesori_shared/sesori_shared.dart";

import "../services/restart_impact_service.dart";
import "request_handler.dart";

/// Handles `GET /restart-impact`: what a restart of the bridge would stop right
/// now. Bridges older than it answer 404.
class GetRestartImpactHandler({required final RestartImpactService _service}) extends GetRequestHandler<RestartImpact> {
  this : super(path: "/restart-impact");

  @override
  Future<RestartImpact> handle({required RelayRequest request}) => _service.impact();
}
