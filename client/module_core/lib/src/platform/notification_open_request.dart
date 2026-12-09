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

/// The session a notification opens.
@freezed
sealed class NotificationOpenTarget with _$NotificationOpenTarget {
  const factory({
    required String projectId,
    required String sessionId,
    required String? sessionTitle,
  }) = _NotificationOpenTarget;

  /// The session a notification's ids name, or null when it names none.
  static NotificationOpenTarget? of({
    required String? projectId,
    required String? sessionId,
    required String? sessionTitle,
  }) => switch ((projectId, sessionId)) {
    (final projectId?, final sessionId?) => NotificationOpenTarget(
      projectId: projectId,
      sessionId: sessionId,
      sessionTitle: sessionTitle,
    ),
    _ => null,
  };
}
