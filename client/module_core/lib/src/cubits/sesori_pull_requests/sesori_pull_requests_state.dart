import "package:freezed_annotation/freezed_annotation.dart";

import "../../services/models/sesori_pull_request.dart";

part "sesori_pull_requests_state.freezed.dart";

/// The pull requests the open profile's orchestrator and agents watch.
@Freezed()
sealed class SesoriPullRequestsState with _$SesoriPullRequestsState {
  const factory loading() = SesoriPullRequestsLoading;

  /// The first load failed; a list already shown stays through later
  /// failures.
  const factory loadFailed() = SesoriPullRequestsLoadFailed;

  /// Merged ones included, so an empty list means the profile has never
  /// had a watched pull request that is still kept.
  const factory loaded({required List<SesoriPullRequest> pullRequests}) = SesoriPullRequestsLoaded;
}
