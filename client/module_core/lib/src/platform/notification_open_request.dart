import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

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

  /// The question page or To-do an Inbox notification is about, in profile
  /// [profileId].
  const factory inboxItem({
    required SesoriInboxItemKind kind,
    required String itemId,
    required String profileId,
  }) = NotificationOpenInboxItem;

  /// The Inbox of profile [profileId], or of the open one when null, for the
  /// entry Android folds several notifications into.
  const factory inbox({required String? profileId}) = NotificationOpenInbox;

  /// Sesori's home, for a notification that names no session, Inbox item or
  /// agent, so its tap still answers.
  const factory home() = NotificationOpenHome;

  /// The Inbox item a notification's fields name, or null when they name none,
  /// or one of a kind this app doesn't know.
  static NotificationOpenInboxItem? inboxItemOf({
    required String? itemId,
    required SesoriInboxItemKind? kind,
    required String? profileId,
  }) => switch ((itemId, kind, profileId)) {
    (final itemId?, final kind? && (SesoriInboxItemKind.page || SesoriInboxItemKind.todo), final profileId?) =>
      NotificationOpenInboxItem(kind: kind, itemId: itemId, profileId: profileId),
    (null, _, _) || (_, SesoriInboxItemKind.unknown || null, _) || (_, _, null) => null,
  };

  /// The session a notification's ids name, else its Inbox item, else the
  /// agent it names, else home.
  static NotificationOpenTarget of({
    required String? projectId,
    required String? sessionId,
    required String? sessionTitle,
    required NotificationOpenInboxItem? inboxItem,
    required String? agentId,
  }) => switch ((projectId, sessionId, inboxItem, agentId)) {
    (final projectId?, final sessionId?, _, _) => NotificationOpenTarget.session(
      projectId: projectId,
      sessionId: sessionId,
      sessionTitle: sessionTitle,
    ),
    (_, _, final inboxItem?, _) => inboxItem,
    (_, _, _, final agentId?) => NotificationOpenTarget.agent(agentId: agentId),
    _ => const NotificationOpenTarget.home(),
  };
}
