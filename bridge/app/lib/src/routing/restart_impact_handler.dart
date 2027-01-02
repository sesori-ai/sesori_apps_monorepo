import "package:sesori_shared/sesori_shared.dart";

import "../services/restart_impact_service.dart";
import "request_handler.dart";

/// Handles `GET /restart-impact`: what a restart of the bridge would stop right
/// now. Answers 503 when a harness didn't say what it runs, so the client asks
/// before it restarts; bridges older than the route answer 404.
class GetRestartImpactHandler({required final RestartImpactService _service}) extends GetRequestHandler<RestartImpact> {
  this : super(path: "/restart-impact");

  @override
  Future<RestartImpact> handle({required RelayRequest request}) async =>
      await _service.impact() ??
      (throw buildErrorResponse(request: request, status: 503, message: "a harness did not say what it runs"));
}
