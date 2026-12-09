import "package:freezed_annotation/freezed_annotation.dart";

import "../../services/models/sesori_pull_request.dart";

part "sesori_pull_requests_state.freezed.dart";

/// The pull requests the open profile's orchestrator and agents watch.
@Freezed()
sealed class SesoriPullRequestsState with _$SesoriPullRequestsState {
  /// [showedTab] carries over what the list before showed, so a reload
  /// or a profile switch doesn't flicker the PRs tab away and back.
  const factory loading({required bool showedTab}) = SesoriPullRequestsLoading;

  /// The first load failed; a list already shown stays through later
  /// failures. [showedTab] carries over like [loading]'s, so a profile
  /// never seen with pull requests doesn't get the tab from a failure.
  const factory loadFailed({required bool showedTab}) = SesoriPullRequestsLoadFailed;

  /// Merged ones included, so an empty list means the profile has never
  /// had a watched pull request that is still kept.
  const factory loaded({required List<SesoriPullRequest> pullRequests}) = SesoriPullRequestsLoaded;
}

extension SesoriPullRequestsTab on SesoriPullRequestsState {
  /// Whether home offers a PRs tab: once the profile has pull requests.
  /// Loading and failing keep what showed before, so a failure leaves the
  /// tab, and its Retry, only where it already was.
  bool get showsTab => switch (this) {
    SesoriPullRequestsLoading(:final showedTab) || SesoriPullRequestsLoadFailed(:final showedTab) => showedTab,
    SesoriPullRequestsLoaded(:final pullRequests) => pullRequests.isNotEmpty,
  };
}
