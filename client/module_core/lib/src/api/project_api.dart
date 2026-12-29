import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

@lazySingleton
class ProjectApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<Projects>> listProjects() {
    // Heavy users have hundreds of projects; decode off the UI isolate.
    return _client.getDecodedInBackground(
      path: "/projects",
      fromJson: Projects.fromJson,
      computer: const ConnectedComputer(),
    );
  }
}
