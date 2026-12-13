import "package:freezed_annotation/freezed_annotation.dart";

import "../../../sesori_shared.dart";

part "send_notification_payload.freezed.dart";

part "send_notification_payload.g.dart";

@Freezed(fromJson: true, toJson: true)
sealed class SendNotificationPayload with _$SendNotificationPayload {
  const factory({
    required NotificationCategory category,
    required String title,
    required String body,
    required String? collapseKey,
    required NotificationData? data,
    // The item's priority, which the auth server filters each device's push by.
    // Set only for [NotificationCategory.sesoriInbox], which requires it.
    required SesoriInboxPriority? priority,
  }) = _SendNotificationPayload;

  factory fromJson(Map<String, dynamic> json) => _$SendNotificationPayloadFromJson(json);
}
