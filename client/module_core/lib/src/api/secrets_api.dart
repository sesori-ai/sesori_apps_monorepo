import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

/// The secrets the bridge keeps for agents, without their values.
@lazySingleton
class SecretsApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<SesoriSecretList>> list() =>
      _client.get("/secrets", fromJson: SesoriSecretList.fromJson, computer: const ConnectedComputer());

  Future<ApiResponse<SuccessEmptyResponse>> remove({
    required OnlyComputer computer,
    required RemoveSecretRequest request,
  }) => _client.post("/secrets/remove", fromJson: SuccessEmptyResponse.fromJson, body: request, computer: computer);

  Future<ApiResponse<SuccessEmptyResponse>> update({
    required OnlyComputer computer,
    required UpdateSecretRequest request,
  }) => _client.post("/secrets/update", fromJson: SuccessEmptyResponse.fromJson, body: request, computer: computer);

  Future<ApiResponse<SuccessEmptyResponse>> setAlwaysAllowed({
    required OnlyComputer computer,
    required SetSecretAlwaysAllowedRequest request,
  }) =>
      _client.post("/secrets/always-allow", fromJson: SuccessEmptyResponse.fromJson, body: request, computer: computer);

  // COMPATIBILITY 2026-12-31 (v2.0.3): bridges up to 2.0.3 lack this route, and list secrets without a permission.
  Future<ApiResponse<SuccessEmptyResponse>> allowForTime({
    required OnlyComputer computer,
    required AllowSecretForTimeRequest request,
  }) => _client.post(
    "/secrets/allow-for-time",
    fromJson: SuccessEmptyResponse.fromJson,
    body: request,
    computer: computer,
  );
}
