import "package:freezed_annotation/freezed_annotation.dart";

part "pull_request_readiness_hold.freezed.dart";
part "pull_request_readiness_hold.g.dart";

/// How `unmark_pr_ready` holds automatic readiness off. A new head after the
/// held one, or `mark_pr_ready`, ends the hold. Stored with each watch.
@Freezed(unionKey: "kind")
sealed class PullRequestReadinessHold with _$PullRequestReadinessHold {
  /// The head read at unmark failed: holds at any head until the next poll
  /// binds it to the head that poll sees.
  const factory unbound() = PullRequestReadinessHoldUnbound;

  /// Holds while the PR stays on [sha].
  const factory atHead({required String sha}) = PullRequestReadinessHoldAtHead;

  factory fromJson(Map<String, dynamic> json) => _$PullRequestReadinessHoldFromJson(json);
}
