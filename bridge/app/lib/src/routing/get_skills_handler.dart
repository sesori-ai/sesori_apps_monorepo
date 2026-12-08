import "package:sesori_shared/sesori_shared.dart";

import "../services/learning_service.dart";
import "request_handler.dart";

/// Handles `GET /skills?profile=<id>`: every skill of one Sesori profile.
class GetSkillsHandler({required final LearningService _learning}) extends RequestHandlerBase {
  this : super(method: HttpMethod.get, path: "/skills");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final profileId = targetParams.queryParams["profile"];
    if (profileId == null || profileId.isEmpty) {
      return buildErrorResponse(request: request, status: 400, message: "Bad Request: missing profile");
    }
    return buildOkJsonResponse(
      request: request,
      body: await _learning.skillList(profileId: profileId),
    );
  }
}
