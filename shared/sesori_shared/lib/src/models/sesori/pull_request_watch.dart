import "package:freezed_annotation/freezed_annotation.dart";

part "pull_request_watch.freezed.dart";
part "pull_request_watch.g.dart";

/// A GitHub pull request the bridge's PR monitor watches for a root session.
@Freezed(fromJson: true, toJson: true)
sealed class SessionPullRequestWatch with _$SessionPullRequestWatch {
  const factory({
    /// `owner/repo`.
    required String repository,
    required int number,

    /// The PR's title at the watch's last report.
    required String title,
    required String url,

    /// Whether this session's watch merges the PR once it is ready.
    required bool autoMerge,
    required PullRequestWatchStatus status,
  }) = _SessionPullRequestWatch;

  factory fromJson(Map<String, dynamic> json) => _$SessionPullRequestWatchFromJson(json);
}

/// Where a watched PR stands, as far as the user is concerned.
@Freezed(unionKey: "kind", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class PullRequestWatchStatus with _$PullRequestWatchStatus {
  /// A kind this build does not know.
  const factory unknown() = PullRequestWatchStatusUnknown;

  /// The PR needs the user, for every reason in the non-empty [reasons].
  const factory needsYou({
    @JsonKey(unknownEnumValue: PullRequestWatchNeed.unknown) required List<PullRequestWatchNeed> reasons,
  }) = PullRequestWatchStatusNeedsYou;

  /// Open, with nothing for the user to do yet.
  const factory waiting() = PullRequestWatchStatusWaiting;

  /// Marked ready, and auto-merge will merge it.
  const factory ready() = PullRequestWatchStatusReady;

  /// Merged at [mergedAt], in UTC milliseconds; [autoMerged] when the
  /// bridge's own auto-merge merged it. It stays listed as long as its
  /// session; older bridges clear it at their local midnight.
  const factory merged({
    required int mergedAt,
    // COMPATIBILITY 2026-12-08 (v1.17.0): Bridges before auto-merged tracking omit it, which honestly reads as not merged by the bridge, so no mark. Remove the default once the minimum supported bridge always sends it.
    @Default(false) bool autoMerged,
  }) = PullRequestWatchStatusMerged;

  factory fromJson(Map<String, dynamic> json) => _$PullRequestWatchStatusFromJson(json);
}

/// Why a watched PR needs the user.
enum PullRequestWatchNeed() {
  /// A reason this build does not know.
  unknown,
  ciFailing,
  conflict,

  /// Review feedback has no marked Sesori reply yet.
  newReviewComments,

  /// Marked ready, but no watch merges it, so a human has to.
  readyWithoutAutoMerge,
}

/// `GET /pull-request-watches`: every PR this bridge watches, for any
/// session, merged ones included. `?profile=<id>` keeps only those of that
/// Sesori profile's orchestrator and agents.
@Freezed(fromJson: true, toJson: true)
sealed class PullRequestWatchListResponse with _$PullRequestWatchListResponse {
  const factory({required List<PullRequestWatchListItem> watches}) = _PullRequestWatchListResponse;

  factory fromJson(Map<String, dynamic> json) => _$PullRequestWatchListResponseFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class PullRequestWatchListItem with _$PullRequestWatchListItem {
  const factory({
    /// The root session that watches the PR.
    required String sessionId,
    required String? sessionTitle,
    required String projectId,
    required SessionPullRequestWatch watch,
  }) = _PullRequestWatchListItem;

  factory fromJson(Map<String, dynamic> json) => _$PullRequestWatchListItemFromJson(json);
}

/// Request body for `POST /session/pull-request-watch/stop`, which answers
/// with the updated session. The agent is not told. A watch that already
/// ended answers the same way.
@Freezed(fromJson: true, toJson: true)
sealed class StopPullRequestWatchRequest with _$StopPullRequestWatchRequest {
  const factory({
    /// The root session that watches the PR.
    required String sessionId,

    /// `owner/repo`.
    required String repository,
    required int number,
  }) = _StopPullRequestWatchRequest;

  factory fromJson(Map<String, dynamic> json) => _$StopPullRequestWatchRequestFromJson(json);
}

/// Request body for `POST /session/pull-request-watch/auto-merge`: turns
/// auto-merge on or off for one session's watch, and answers with the updated
/// session. The agent is not told. Turning it on for a PR that is already
/// ready merges it at once; when that merge fails, auto-merge stays off and
/// the answer is a 409 with a [PullRequestWatchMergeErrorResponse].
@Freezed(fromJson: true, toJson: true)
sealed class SetPullRequestWatchAutoMergeRequest with _$SetPullRequestWatchAutoMergeRequest {
  const factory({
    /// The root session that watches the PR.
    required String sessionId,

    /// `owner/repo`.
    required String repository,
    required int number,
    required bool enabled,
  }) = _SetPullRequestWatchAutoMergeRequest;

  factory fromJson(Map<String, dynamic> json) => _$SetPullRequestWatchAutoMergeRequestFromJson(json);
}

/// Why the merge made by turning auto-merge on for a ready PR did not happen.
enum PullRequestMergeFailureReason() {
  /// GitHub refused it, for example for a missing review or failing required
  /// checks.
  refused,

  /// New commits arrived since the PR was last checked.
  headMoved,

  /// GitHub gave no clear answer, so the merge may or may not have happened.
  unconfirmed,

  /// A reason this build does not know.
  unknown,
}

/// The 409 body of `POST /session/pull-request-watch/auto-merge` when the
/// merge failed and auto-merge stayed off.
@Freezed(fromJson: true, toJson: true)
sealed class PullRequestWatchMergeErrorResponse with _$PullRequestWatchMergeErrorResponse {
  const factory({
    @JsonKey(unknownEnumValue: PullRequestMergeFailureReason.unknown) required PullRequestMergeFailureReason reason,

    /// GitHub's own explanation of a [PullRequestMergeFailureReason.refused]
    /// merge; null otherwise.
    required String? detail,
  }) = _PullRequestWatchMergeErrorResponse;

  factory fromJson(Map<String, dynamic> json) => _$PullRequestWatchMergeErrorResponseFromJson(json);
}
