import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "client/relay_http_client.dart";

/// The secrets the bridge keeps for agents, without their values.
@lazySingleton
class SecretsApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<SesoriSecretList>> list() => _client.get("/secrets", fromJson: SesoriSecretList.fromJson);

  Future<ApiResponse<SuccessEmptyResponse>> remove({required RemoveSecretRequest request}) =>
      _client.post("/secrets/remove", fromJson: SuccessEmptyResponse.fromJson, body: request);

  Future<ApiResponse<SuccessEmptyResponse>> update({required UpdateSecretRequest request}) =>
      _client.post("/secrets/update", fromJson: SuccessEmptyResponse.fromJson, body: request);

  Future<ApiResponse<SuccessEmptyResponse>> setAlwaysAllowed({required SetSecretAlwaysAllowedRequest request}) =>
      _client.post("/secrets/always-allow", fromJson: SuccessEmptyResponse.fromJson, body: request);
}
