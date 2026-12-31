import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../services/harness_account_service.dart";
import "request_handler.dart";

/// Handles `POST /plugin/:id/accounts`: starts signing a new account into a
/// harness. The account appears once its sign-in completes.
class PostHarnessAccountHandler({required final HarnessAccountService _harnessAccountService})
    extends RequestHandlerBase {
  this : super(method: HttpMethod.post, path: "/plugin/:id/accounts");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final pluginId = targetParams.pathParams["id"];
    if (pluginId == null) return buildErrorResponse(request: request, status: 400, message: "plugin id is required");
    final AddHarnessAccountRequest addRequest;
    try {
      addRequest = AddHarnessAccountRequest.fromJson(jsonDecodeMap(request.body ?? "{}"));
    } on Object catch (error, stackTrace) {
      Log.w("POST ${request.path}: invalid add account body", error, stackTrace);
      return buildErrorResponse(request: request, status: 400, message: "invalid add account body");
    }
    final label = addRequest.label?.trim();
    if (label != null && (label.isEmpty || label.length > AddHarnessAccountRequest.maxLabelLength)) {
      return buildErrorResponse(request: request, status: 400, message: "invalid account label");
    }
    return buildOkJsonResponse(
      request: request,
      body: await _harnessAccountService.addAccount(
        pluginId: pluginId,
        label: label,
        acceptsBrowserReturn: addRequest.acceptsBrowserReturn,
      ),
    );
  }
}

/// Handles `POST /plugin/:id/accounts/:accountId/authentication`: signs an
/// added account in again. It keeps its id, so its sessions stay on it.
class PostHarnessAccountAuthenticationHandler({required final HarnessAccountService _harnessAccountService})
    extends RequestHandlerBase {
  this : super(method: HttpMethod.post, path: "/plugin/:id/accounts/:accountId/authentication");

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
    final StartPluginAuthenticationRequest startRequest;
    try {
      startRequest = StartPluginAuthenticationRequest.fromJson(jsonDecodeMap(request.body ?? "{}"));
    } on Object catch (error, stackTrace) {
      Log.w("POST ${request.path}: invalid sign-in body", error, stackTrace);
      return buildErrorResponse(request: request, status: 400, message: "invalid sign-in body");
    }
    return buildOkJsonResponse(
      request: request,
      body: await _harnessAccountService.signInAgain(
        pluginId: pluginId,
        accountId: accountId,
        acceptsBrowserReturn: startRequest.acceptsBrowserReturn,
      ),
    );
  }
}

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

/// Handles `PATCH /plugin/:id/accounts/:accountId`: renames an added harness
/// account.
class PatchHarnessAccountHandler({required final HarnessAccountService _harnessAccountService})
    extends RequestHandlerBase {
  this : super(method: HttpMethod.patch, path: "/plugin/:id/accounts/:accountId");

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
    final String label;
    try {
      label = RenameHarnessAccountRequest.fromJson(jsonDecodeMap(request.body ?? "{}")).label.trim();
    } on Object catch (error, stackTrace) {
      Log.w("PATCH ${request.path}: invalid rename account body", error, stackTrace);
      return buildErrorResponse(request: request, status: 400, message: "invalid rename account body");
    }
    if (label.isEmpty || label.length > AddHarnessAccountRequest.maxLabelLength) {
      return buildErrorResponse(request: request, status: 400, message: "invalid account label");
    }
    await _harnessAccountService.renameAccount(pluginId: pluginId, accountId: accountId, label: label);
    return buildOkJsonResponse(request: request, body: const SuccessEmptyResponse());
  }
}

/// Handles `GET /plugin/:id/accounts/:accountId/sessions/count`: how many
/// sessions that are not archived run on an added harness account.
class GetHarnessAccountSessionCountHandler({required final HarnessAccountService _harnessAccountService})
    extends RequestHandlerBase {
  this : super(method: HttpMethod.get, path: "/plugin/:id/accounts/:accountId/sessions/count");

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
    final count = await _harnessAccountService.countUnarchivedSessions(pluginId: pluginId, accountId: accountId);
    return buildOkJsonResponse(
      request: request,
      body: HarnessAccountSessionCountResponse(count: count),
    );
  }
}
