import "package:sesori_shared/sesori_shared.dart";

import "notification_canceller.dart";
import "notification_open_request.dart";

abstract interface class LocalNotificationClient() implements NotificationCanceller {
  Future<void> initialize();

  Future<NotificationOpenRequest?> getInitialNotificationOpen();

  Stream<NotificationOpenRequest> get notificationOpenedStream;

  /// Shows a banner. [notificationId] is the number its push was sent under,
  /// null when there is no push or it doesn't say; only an [inboxItem]'s banner uses it.
  Future<void> show({
    required String title,
    required String body,
    required NotificationCategory category,
    required String? sessionId,
    required String? projectId,
    required String? sessionTitle,
    required String? accountId,
    required String? bridgeId,
    required String? agentId,
    required NotificationOpenInboxItem? inboxItem,
    required int? notificationId,
  });

  /// Releases platform-client resources and open-event subscriptions.
  Future<void> dispose();
}
