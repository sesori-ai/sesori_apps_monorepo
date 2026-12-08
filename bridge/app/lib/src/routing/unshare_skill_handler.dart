import "package:sesori_shared/sesori_shared.dart";

import "../services/learning_service.dart";
import "request_handler.dart";

/// Handles `POST /skills/:id/unshare?profile=<id>`: the user's Undo of
/// Sesori sharing a skill with everyone. Answers with the skill as it is
/// now.
class UnshareSkillHandler({required final LearningService _learning}) extends RequestHandlerBase {
  this : super(method: HttpMethod.post, path: "/skills/:id/unshare");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final skillId = targetParams.pathParams["id"];
    final profileId = targetParams.queryParams["profile"];
    if (skillId == null || profileId == null || profileId.isEmpty) {
      return buildErrorResponse(request: request, status: 400, message: "Bad Request: missing skill or profile");
    }
    final skill = await _learning.unshare(profileId: profileId, skillId: skillId);
    if (skill == null) return buildErrorResponse(request: request, status: 404, message: "skill not found");
    return buildOkJsonResponse(request: request, body: skill);
  }
}
