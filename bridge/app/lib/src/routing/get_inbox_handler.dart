import "package:sesori_shared/sesori_shared.dart";

import "../services/inbox_service.dart";
import "request_handler.dart";

/// Handles `GET /inbox?profile=<id>`: the question pages and To-dos Sesori
/// filed for the user in one profile.
class GetInboxHandler({required final InboxService _inbox}) extends RequestHandlerBase {
  this : super(method: HttpMethod.get, path: "/inbox");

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
      body: await _inbox.inbox(profileId: profileId),
    );
  }
}
