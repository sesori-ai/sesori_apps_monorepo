import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

@immutable
class const PushNotificationMessage({
  required final Map<String, dynamic> data,
  required final String? title,
  required final String? body,
}) {
  /// The number of the notification this silent push takes back, or null for
  /// every other push and for a key that is no number, which no app can clear.
  int? get dismissedNotificationId => switch (NotificationData.fromJson(data).eventType) {
    NotificationEventType.notificationDismissed => int.tryParse(DismissNotificationRequest.fromJson(data).collapseKey),
    NotificationEventType.questionAsked ||
    NotificationEventType.permissionAsked ||
    NotificationEventType.installationUpdateAvailable ||
    NotificationEventType.scheduledTaskRunFailed ||
    NotificationEventType.inboxItem ||
    NotificationEventType.agentNotification ||
    NotificationEventType.unknown ||
    null => null,
  };
}
