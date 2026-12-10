import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "pull_request_auto_merge_source.dart";
import "pull_request_baseline.dart";
import "pull_request_readiness_grant.dart";

part "stored_pull_request_watch.freezed.dart";
part "stored_pull_request_watch.g.dart";

/// One session's watch of one PR, as stored to resume after a restart.
@freezed
sealed class StoredPullRequestWatch with _$StoredPullRequestWatch {
  const factory({
    required String owner,
    required String repo,
    required int number,

    /// The PR's title at the last report, for lists.
    required String title,
    required bool autoMerge,

    /// Where [autoMerge] came from.
    // COMPATIBILITY 2026-12-10 (v2.0.0): watches saved before this field lack it.
    // Once every saved watch has been rewritten with the field, remove the JSON default, the
    // PullRequestAutoMergeSource.unrecorded value and its case in PullRequestReportBuilder.
    @JsonKey(defaultValue: PullRequestAutoMergeSource.unrecorded) required PullRequestAutoMergeSource autoMergeSource,

    /// This watch's own required reviewers, set with `watch_pr`; null follows
    /// the settings' default, as watches saved before the field do.
    required List<String>? requiredReviewers,

    /// What the last report to this session covered.
    required PullRequestBaseline baseline,
    required DateTime lastReportAt,

    /// What the app shows for the watch, as of the PR's last poll. A merged
    /// watch stops polling once its last report is sent, and stays as long
    /// as its session.
    required PullRequestWatchStatus status,

    /// The PR's readiness grant as of its last poll; every watch of the PR
    /// holds the same one.
    required PullRequestReadinessGrant? readinessGrant,

    /// The head at which `unmark_pr_ready` holds the PR's readiness off, as
    /// of its last poll; every watch of the PR holds the same one. Watches
    /// saved before the field have no hold.
    required String? readinessHeldAtHead,

    /// An unmark holds readiness off at whatever head the next poll sees,
    /// because reading the head at unmark failed; [readinessHeldAtHead] is
    /// null meanwhile.
    @JsonKey(defaultValue: false) required bool readinessHoldUnbound,
  }) = _StoredPullRequestWatch;

  factory fromJson(Map<String, dynamic> json) => _$StoredPullRequestWatchFromJson(json);
}
