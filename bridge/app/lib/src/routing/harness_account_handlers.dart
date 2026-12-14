import "package:sesori_shared/sesori_shared.dart";

import "../services/harness_account_service.dart";
import "request_handler.dart";

/// Handles `DELETE /plugin/:id/accounts/:accountId`: removes an added harness
/// account. Its sessions fall back to the computer's own login.
class DeleteHarnessAccountHandler({required final HarnessAccountService _harnessAccountService})
    extends RequestHandlerBase {
  this : super(method: HttpMethod.delete, path: "/plugin/:id/accounts/:accountId");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final pluginId = targetParams.pathParams["id"];
    final accountId = targetParams.pathParams["accountId"];
    if (pluginId == null || accountId == null) {
      return buildErrorResponse(request: request, status: 400, message: "plugin id and account id are required");
    }
    await _harnessAccountService.removeAccount(pluginId: pluginId, accountId: accountId);
    return buildOkJsonResponse(request: request, body: const SuccessEmptyResponse());
  }
}
