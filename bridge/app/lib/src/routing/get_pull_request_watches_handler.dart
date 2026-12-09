import "package:sesori_shared/sesori_shared.dart";

import "../services/session_view_service.dart";
import "request_handler.dart";

/// Handles `GET /pull-request-watches`: every PR this bridge watches, for
/// any session, merged ones included. With `?profile=<id>`, only those
/// watched by that Sesori profile's orchestrator and agents.
class GetPullRequestWatchesHandler({required final SessionViewService _sessionViews}) extends RequestHandlerBase {
  this : super(method: HttpMethod.get, path: "/pull-request-watches");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final profileId = targetParams.queryParams["profile"];
    if (profileId != null && profileId.isEmpty) {
      return buildErrorResponse(request: request, status: 400, message: "Bad Request: empty profile");
    }
    return buildOkJsonResponse(
      request: request,
      body: await _sessionViews.pullRequestWatches(profileId: profileId),
    );
  }
}
