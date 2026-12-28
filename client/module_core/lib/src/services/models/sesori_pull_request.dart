import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../utils/held_sections.dart";
import "pull_request_watch_stage.dart";

part "sesori_pull_request.freezed.dart";

/// A pull request that a Sesori profile's orchestrator or one of its agents
/// watches, through its session [sessionId] and any [otherSessionIds] of the
/// same owner that watch it too, such as Sesori's side chats.
@Freezed()
sealed class SesoriPullRequest with _$SesoriPullRequest {
  const factory({
    required SessionPullRequestWatch watch,
    required SesoriPullRequestOwner owner,
    required String sessionId,
    required List<String> otherSessionIds,
  }) = _SesoriPullRequest;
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
typedef SesoriPullRequestSection = HeldSection<SesoriPullRequestGroup, SesoriPullRequest>;

/// [pullRequests] under their groups, leaving out empty ones. Merged pull
/// requests are newest first; the others by repository, then number.
///
/// While a list stays open it passes the sections it [shown] last, so a pull
/// request keeps its group and place until the list regroups (see
/// [arrangeHeldSections]).
List<SesoriPullRequestSection> sesoriPullRequestSections({
  required List<SesoriPullRequest> pullRequests,
  required List<SesoriPullRequestSection>? shown,
}) => arrangeHeldSections(
  groups: SesoriPullRequestGroup.values,
  rows: pullRequests,
  shown: shown,
  keyOf: (pullRequest) => sesoriPullRequestKey(pullRequest: pullRequest),
  groupOf: _groupOf,
  order: _listOrder,
);

/// What tells a pull request apart in a list: who watches it, by the agent's
/// id rather than its name, which can change, and which pull request it is.
String sesoriPullRequestKey({required SesoriPullRequest pullRequest}) {
  final SesoriPullRequest(:watch, :owner) = pullRequest;
  final ownerKey = switch (owner) {
    SesoriPullRequestOwnerSesori() => "sesori",
    SesoriPullRequestOwnerAgent(:final agentId) => "agent-$agentId",
  };
  return "$ownerKey-${watch.repository}#${watch.number}";
}

/// Whether a pull request is out of place: under another group than its
/// status's, as one whose status changed while the list stayed open, or out
/// of its group's order, as one that joined the end. The list regroups once
/// left alone.
bool sesoriPullRequestsMisgrouped({required List<SesoriPullRequestSection> sections}) =>
    heldSectionsOutOfPlace(sections: sections, groupOf: _groupOf, order: _listOrder);

SesoriPullRequestGroup _groupOf(SesoriPullRequest pullRequest) =>
    SesoriPullRequestGroup.of(status: pullRequest.watch.status);

// ignore: no_slop_linter/prefer_required_named_parameters, a Comparator's signature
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
