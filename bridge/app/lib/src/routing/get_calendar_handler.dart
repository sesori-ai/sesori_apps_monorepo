import "package:sesori_shared/sesori_shared.dart";

import "../services/duty_service.dart";
import "request_handler.dart";

/// Handles `GET /calendar?profile=<id>`: one Sesori profile's duties and when
/// they fire over the next 14 days.
class GetCalendarHandler({required final DutyService _duties}) extends RequestHandlerBase {
  this : super(method: HttpMethod.get, path: "/calendar");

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
      body: await _duties.calendar(profileId: profileId),
    );
  }
}
