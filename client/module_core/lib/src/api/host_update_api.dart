import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/api_paths.dart";
import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

/// The routes through which a bridge checks for and installs its own update,
/// or asks Sesori Desktop to. Bridges that predate them answer a bare 404.
/// Its health read confirms which version a restarted bridge runs.
@lazySingleton
class HostUpdateApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<HostUpdateStatus>> getStatus() =>
      _client.get("/host-update", fromJson: HostUpdateStatus.fromJson, computer: const ConnectedComputer());

  /// Answers 202 with no body; the check's progress arrives as
  /// `hostUpdate.changed` events.
  Future<ApiResponse<SuccessEmptyResponse>> startCheck({required OnlyComputer computer}) =>
      _client.post("/host-update/check", body: null, fromJson: SuccessEmptyResponse.fromJson, computer: computer);

  /// Answers 202 with no body before a systemd-run bridge exits into its
  /// installed update, and 409 where it can't restart.
  Future<ApiResponse<SuccessEmptyResponse>> requestRestart({required OnlyComputer computer}) =>
      _client.post("/host-update/restart", body: null, fromJson: SuccessEmptyResponse.fromJson, computer: computer);

  /// The bridge's health, read now: the connection's own copy can be cached
  /// from before a restart.
  Future<ApiResponse<HealthResponse>> getHealth() =>
      _client.get(ApiPaths.health, fromJson: HealthResponse.fromJson, computer: const ConnectedComputer());
}
