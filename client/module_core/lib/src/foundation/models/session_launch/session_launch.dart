import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../composer/new_session_submission_snapshot.dart";
import "launch_follow_up.dart";
import "session_launch_composer.dart";

part "session_launch.freezed.dart";

/// A new session the user has sent, from Send until nothing is owed for it.
///
/// Sealed rather than one class with a nullable session, so a launch that
/// already has its session can never also look pending, and a launch whose
/// first message was consumed can never still look claimable.
///
/// Every variant carries [followUps], the messages sent after the first one,
/// in the order they were pressed, and [followUpIds], every promptId the
/// launch ever minted for one. [followUps] shrinks as they are delivered and
/// handed over; [followUpIds] never does.
///
/// The two pending variants also carry what the launching row and a failure
/// after leaving show once the first message is released: `title`, the first
/// line of that message (null for an attachment-only start), and
/// `projectName`, the project as the composer named it (null when it had no
/// name). `bridgeId` is the computer the session is made on, the only one its
/// follow-ups are for.
@Freezed()
sealed class SessionLaunch with _$SessionLaunch {
  /// The bridge has not answered yet and the composing route still holds the
  /// first message.
  const factory pending({
    required String launchId,
    required String projectId,
    required String pluginId,
    required String? bridgeId,
    required DateTime startedAt,
    required Set<String> followUpIds,
    required List<LaunchFollowUp> followUps,
    required String? title,
    required String? projectName,
    required NewSessionSubmissionSnapshot submission,
  }) = PendingSessionLaunch;

  /// The bridge has not answered yet and the composing route released the
  /// first message (Back mid-create): no composer can restore it, and the
  /// session, once created, has nothing to hand over.
  const factory pendingReleased({
    required String launchId,
    required String projectId,
    required String pluginId,
    required String? bridgeId,
    required DateTime startedAt,
    required Set<String> followUpIds,
    required List<LaunchFollowUp> followUps,
    required String? title,
    required String? projectName,
  }) = ReleasedPendingSessionLaunch;

  /// The bridge answered with [session]; the first message waits for the
  /// session screen to take it over.
  const factory created({
    required String launchId,
    required String projectId,
    required String pluginId,
    required String? bridgeId,
    required DateTime startedAt,
    required Set<String> followUpIds,
    required List<LaunchFollowUp> followUps,
    required Session session,
    required NewSessionSubmissionSnapshot submission,

    /// Null until the composing route hands its composer over, which it does
    /// as it learns the session exists.
    required SessionLaunchComposer? composer,
  }) = CreatedSessionLaunch;

  /// The handoff was taken or released; the launch is retained only while a
  /// follow-up is still owed. It has no submission at all.
  const factory reconciling({
    required String launchId,
    required String projectId,
    required String pluginId,
    required String? bridgeId,
    required DateTime startedAt,
    required Set<String> followUpIds,
    required List<LaunchFollowUp> followUps,
    required Session session,
  }) = ReconcilingSessionLaunch;
}
