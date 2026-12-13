import "package:freezed_annotation/freezed_annotation.dart";

part "notification_open_request.freezed.dart";

/// Product-neutral request to open a notification target.
///
/// Desktop requires [accountId] to match the active account. Mobile requests
/// leave it null and retain their push-registration ownership checks.
///
/// [bridgeId] names the computer the target lives on; mobile switches to it
/// before opening the target. It is null when the notification did not say,
/// and the target then opens on the current computer.
@immutable
class const NotificationOpenRequest({
  required final NotificationOpenTarget target,
  required final String? accountId,
  required final String? bridgeId,
});

/// What a notification opens.
@freezed
sealed class NotificationOpenTarget with _$NotificationOpenTarget {
  const factory session({
    required String projectId,
    required String sessionId,
    required String? sessionTitle,
  }) = NotificationOpenSession;

  /// The page of the agent that sent the notification.
  const factory agent({required String agentId}) = NotificationOpenAgent;

  /// Sesori's home, for a notification that names no session or agent, so its
  /// tap still answers.
  const factory home() = NotificationOpenHome;

  /// The session a notification's ids name, else the agent it names, else home.
  static NotificationOpenTarget of({
    required String? projectId,
    required String? sessionId,
    required String? sessionTitle,
    required String? agentId,
  }) => switch ((projectId, sessionId, agentId)) {
    (final projectId?, final sessionId?, _) => NotificationOpenTarget.session(
      projectId: projectId,
      sessionId: sessionId,
      sessionTitle: sessionTitle,
    ),
    (_, _, final agentId?) => NotificationOpenTarget.agent(agentId: agentId),
    _ => const NotificationOpenTarget.home(),
  };
}
