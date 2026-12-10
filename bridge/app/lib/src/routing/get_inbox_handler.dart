import "package:sesori_shared/sesori_shared.dart";

import "../services/inbox_service.dart";
import "inbox_settled_limit.dart";
import "request_handler.dart";

/// Handles `GET /inbox?profile=<id>&settledLimit=<n>`: the question pages and
/// To-dos Sesori filed for the user in one profile, with the newest
/// `settledLimit` settled items of each kind (50 when omitted).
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
    final settledLimit = parseInboxSettledLimit(raw: targetParams.queryParams["settledLimit"]);
    if (settledLimit == null) return buildErrorResponse(request: request, status: 400, message: inboxLimitError);
    return buildOkJsonResponse(
      request: request,
      body: await _inbox.inbox(profileId: profileId, settledLimit: settledLimit),
    );
  }
}
