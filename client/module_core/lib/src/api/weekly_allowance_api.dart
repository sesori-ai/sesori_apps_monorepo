import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

/// The weekly plan allowances of the harnesses running on the computer.
@lazySingleton
class WeeklyAllowanceApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<WeeklyAllowanceListResponse>> list() => _client.get(
    "/weekly-allowances",
    fromJson: WeeklyAllowanceListResponse.fromJson,
    computer: const ConnectedComputer(),
  );
}
