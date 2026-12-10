import "package:sesori_shared/sesori_shared.dart";

import "../services/inbox_service.dart";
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

const String inboxLimitError = "Bad Request: limit must be between 1 and ${InboxService.maxSettledLimit}";

/// A settled-item limit from a query parameter: [InboxService.maxSettledLimit]
/// when it is omitted, null when it is not a number from 1 to that maximum.
int? parseInboxSettledLimit({required String? raw}) {
  if (raw == null) return InboxService.maxSettledLimit;
  return switch (int.tryParse(raw)) {
    final limit? when limit >= 1 && limit <= InboxService.maxSettledLimit => limit,
    _ => null,
  };
}
