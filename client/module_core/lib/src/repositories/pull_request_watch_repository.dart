import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/pull_request_watch_api.dart";

/// The pull requests a Sesori profile's orchestrator and agents watch.
@lazySingleton
class PullRequestWatchRepository({required final PullRequestWatchApi _api}) {
  /// The watches of Sesori profile [profileId]'s orchestrator and agents,
  /// merged ones included. Sesori 2.0 checks the bridge's version before it
  /// opens, so there is no outdated-bridge case.
  Future<ApiResponse<List<PullRequestWatchListItem>>> listProfileWatches({required String profileId}) async =>
      switch (await _api.listProfileWatches(profileId: profileId)) {
        SuccessResponse(:final data) => ApiResponse.success(data.watches),
        ErrorResponse(:final error) => ApiResponse.error(error),
      };
}
