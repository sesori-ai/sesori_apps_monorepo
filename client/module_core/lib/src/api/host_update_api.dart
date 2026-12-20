import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "client/relay_http_client.dart";

/// The routes through which a bridge checks for and installs its own update,
/// or asks Sesori Desktop to. Bridges that predate them answer a bare 404.
@lazySingleton
class HostUpdateApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<HostUpdateStatus>> getStatus() => _client.get("/host-update", fromJson: HostUpdateStatus.fromJson);

  /// Answers 202 with no body; the check's progress arrives as
  /// `hostUpdate.changed` events.
  Future<ApiResponse<SuccessEmptyResponse>> startCheck() =>
      _client.post("/host-update/check", body: null, fromJson: SuccessEmptyResponse.fromJson);

  /// Answers 202 with no body before a systemd-run bridge exits into its
  /// installed update, and 409 where it can't restart.
  Future<ApiResponse<SuccessEmptyResponse>> requestRestart() =>
      _client.post("/host-update/restart", body: null, fromJson: SuccessEmptyResponse.fromJson);
}
