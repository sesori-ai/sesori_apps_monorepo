import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

/// What a restart of the bridge would stop right now. Bridges that predate
/// the route answer 404.
@lazySingleton
class RestartImpactApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<RestartImpact>> getImpact({required OnlyComputer computer}) =>
      _client.get("/restart-impact", fromJson: RestartImpact.fromJson, computer: computer);
}
