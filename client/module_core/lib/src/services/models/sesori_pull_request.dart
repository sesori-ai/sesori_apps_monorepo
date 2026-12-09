import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "pull_request_watch_stage.dart";

part "sesori_pull_request.freezed.dart";

/// A pull request that a Sesori profile's orchestrator or one of its agents
/// watches.
@Freezed()
sealed class SesoriPullRequest with _$SesoriPullRequest {
  const factory({required SessionPullRequestWatch watch, required SesoriPullRequestOwner owner}) = _SesoriPullRequest;
}

/// Who watches a pull request.
@Freezed()
sealed class SesoriPullRequestOwner with _$SesoriPullRequestOwner {
  /// The profile's orchestrator.
  const factory sesori() = SesoriPullRequestOwnerSesori;

  const factory agent({required String agentId, required String name}) = SesoriPullRequestOwnerAgent;
}

/// The groups Sesori lists pull requests under, in the order shown.
enum SesoriPullRequestGroup() {
  /// Ready, and no watch merges it, so the user does.
  needsYou,

  /// Open: waiting on checks or review, or with failing CI, a conflict or
  /// review comments the agent handles.
  inReview,

  /// Ready, and auto-merge will merge it.
  ready,
  merged;

  static SesoriPullRequestGroup of({required PullRequestWatchStatus status}) =>
      switch (PullRequestWatchStage.of(status: status)) {
        PullRequestWatchStage.toMerge => needsYou,
        PullRequestWatchStage.agentOnIt || PullRequestWatchStage.waiting => inReview,
        PullRequestWatchStage.mergesAutomatically => ready,
        PullRequestWatchStage.merged => merged,
      };
}

/// One group's pull requests.
final class const SesoriPullRequestSection({
  required final SesoriPullRequestGroup group,
  required final List<SesoriPullRequest> pullRequests,
});

/// [pullRequests] under their groups, leaving out empty ones. Merged pull
/// requests are newest first; the others by repository, then number.
List<SesoriPullRequestSection> sesoriPullRequestSections({required List<SesoriPullRequest> pullRequests}) {
  final sorted = [...pullRequests]..sort(_listOrder);
  return [
    for (final group in SesoriPullRequestGroup.values)
      if ([
            for (final pullRequest in sorted)
              if (SesoriPullRequestGroup.of(status: pullRequest.watch.status) == group) pullRequest,
          ]
          case final grouped when grouped.isNotEmpty)
        SesoriPullRequestSection(group: group, pullRequests: grouped),
  ];
}

int _listOrder(SesoriPullRequest a, SesoriPullRequest b) {
  // Groups first, so merged-by-date and by-repository orders never mix.
  final byGroup = SesoriPullRequestGroup.of(
    status: a.watch.status,
  ).index.compareTo(SesoriPullRequestGroup.of(status: b.watch.status).index);
  if (byGroup != 0) return byGroup;
  if ((a.watch.status, b.watch.status)
      case (
        PullRequestWatchStatusMerged(mergedAt: final aMergedAt),
        PullRequestWatchStatusMerged(mergedAt: final bMergedAt),
      )
      when aMergedAt != bMergedAt) {
    return bMergedAt.compareTo(aMergedAt);
  }
  final byRepository = a.watch.repository.compareTo(b.watch.repository);
  return byRepository != 0 ? byRepository : a.watch.number.compareTo(b.watch.number);
}
