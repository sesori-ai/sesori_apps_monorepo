import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "client/relay_http_client.dart";

@lazySingleton
class PluginApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<PluginListResponse>> listPlugins() {
    return _client.get("/plugin", fromJson: PluginListResponse.fromJson);
  }

  Future<ApiResponse<PluginManagementResponse>> getManagement() {
    return _client.get("/plugin/management", fromJson: PluginManagementResponse.fromJson);
  }

  Future<ApiResponse<PluginManagementResponse>> command({
    required String pluginId,
    required PluginLifecycleCommandRequest request,
  }) {
    return _client.post(
      "/plugin/${Uri.encodeComponent(pluginId)}/command",
      body: request.toJson(),
      fromJson: PluginManagementResponse.fromJson,
    );
  }

  Future<ApiResponse<PluginManagementResponse>> updateIdleTimeout({
    required PluginIdleTimeoutUpdateRequest request,
  }) {
    return _client.patch(
      "/plugin/idle-timeout",
      body: request.toJson(),
      fromJson: PluginManagementResponse.fromJson,
    );
  }

  Future<ApiResponse<PluginAuthenticationChallengeResponse>> startAuthentication({required String pluginId}) {
    return _client.post(
      "/plugin/${Uri.encodeComponent(pluginId)}/authentication",
      body: const SuccessEmptyResponse().toJson(),
      fromJson: PluginAuthenticationChallengeResponse.fromJson,
      // Preparation and backend startup can consume the two-minute operation
      // budget. Leave relay headroom because this timer starts before the bridge's.
      timeout: const Duration(minutes: 2, seconds: 30),
    );
  }

  /// Adds an account and starts its sign-in; the challenge then runs through
  /// the plugin's usual authentication routes.
  Future<ApiResponse<PluginAuthenticationChallengeResponse>> addAccount({
    required String pluginId,
    required AddHarnessAccountRequest request,
  }) {
    return _client.post(
      "/plugin/${Uri.encodeComponent(pluginId)}/accounts",
      body: request.toJson(),
      fromJson: PluginAuthenticationChallengeResponse.fromJson,
      timeout: const Duration(minutes: 2, seconds: 30),
    );
  }

  Future<ApiResponse<PluginAuthenticationChallengeResponse>> signInAccountAgain({
    required String pluginId,
    required String accountId,
  }) {
    return _client.post(
      "/plugin/${Uri.encodeComponent(pluginId)}/accounts/${Uri.encodeComponent(accountId)}/authentication",
      body: const SuccessEmptyResponse().toJson(),
      fromJson: PluginAuthenticationChallengeResponse.fromJson,
      timeout: const Duration(minutes: 2, seconds: 30),
    );
  }

  Future<ApiResponse<SuccessEmptyResponse>> renameAccount({
    required String pluginId,
    required String accountId,
    required RenameHarnessAccountRequest request,
  }) {
    return _client.patch(
      "/plugin/${Uri.encodeComponent(pluginId)}/accounts/${Uri.encodeComponent(accountId)}",
      body: request.toJson(),
      fromJson: SuccessEmptyResponse.fromJson,
    );
  }

  Future<ApiResponse<SuccessEmptyResponse>> removeAccount({required String pluginId, required String accountId}) {
    return _client.delete(
      "/plugin/${Uri.encodeComponent(pluginId)}/accounts/${Uri.encodeComponent(accountId)}",
      fromJson: SuccessEmptyResponse.fromJson,
    );
  }

  Future<ApiResponse<HarnessAccountSessionCountResponse>> countAccountSessions({
    required String pluginId,
    required String accountId,
  }) {
    return _client.get(
      "/plugin/${Uri.encodeComponent(pluginId)}/accounts/${Uri.encodeComponent(accountId)}/sessions/count",
      fromJson: HarnessAccountSessionCountResponse.fromJson,
    );
  }

  Future<ApiResponse<SuccessEmptyResponse>> submitAuthenticationRedirect({
    required String pluginId,
    required PluginAuthenticationRedirectRequest request,
  }) {
    return _client.post(
      "/plugin/${Uri.encodeComponent(pluginId)}/authentication/redirect",
      body: request.toJson(),
      fromJson: SuccessEmptyResponse.fromJson,
    );
  }

  Future<ApiResponse<SuccessEmptyResponse>> submitAuthenticationCode({
    required String pluginId,
    required PluginAuthenticationCodeRequest request,
  }) {
    return _client.post(
      "/plugin/${Uri.encodeComponent(pluginId)}/authentication/code",
      body: request.toJson(),
      fromJson: SuccessEmptyResponse.fromJson,
    );
  }

  Future<ApiResponse<SuccessEmptyResponse>> cancelAuthentication({required String pluginId}) {
    return _client.delete(
      "/plugin/${Uri.encodeComponent(pluginId)}/authentication",
      fromJson: SuccessEmptyResponse.fromJson,
    );
  }

  Future<ApiResponse<SuccessEmptyResponse>> startCatalogImport({required String pluginId}) {
    return _client.post(
      "/plugin/import",
      body: CatalogImportRequest(pluginId: pluginId).toJson(),
      fromJson: SuccessEmptyResponse.fromJson,
    );
  }

  Future<ApiResponse<CatalogImportStatusesResponse>> getCatalogImportStatuses() {
    return _client.get("/plugin/import", fromJson: CatalogImportStatusesResponse.fromJson);
  }
}
