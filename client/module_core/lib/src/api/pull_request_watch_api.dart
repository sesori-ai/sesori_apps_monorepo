import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

/// The bridge's list of watched pull requests.
@lazySingleton
class PullRequestWatchApi({required final RelayHttpApiClient _client}) {
  /// Only the watches of Sesori profile [profileId]'s orchestrator and agents.
  Future<ApiResponse<PullRequestWatchListResponse>> listProfileWatches({required String profileId}) => _client.get(
    "/pull-request-watches",
    fromJson: PullRequestWatchListResponse.fromJson,
    queryParameters: {"profile": profileId},
    computer: const ConnectedComputer(),
  );
}
