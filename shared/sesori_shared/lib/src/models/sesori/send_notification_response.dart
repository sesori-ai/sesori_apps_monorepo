import "package:freezed_annotation/freezed_annotation.dart";

part "send_notification_response.freezed.dart";

part "send_notification_response.g.dart";

/// The auth server's reply to `POST /notifications/send`: whether the push
/// reached a device and, if not, why.
@Freezed(fromJson: true, toJson: true)
sealed class SendNotificationResponse with _$SendNotificationResponse {
  const factory({
    /// How many devices the push service accepted the push for.
    required int devicesNotified,
    @JsonKey(unknownEnumValue: NotificationSendOutcome.unknown) required NotificationSendOutcome outcome,
  }) = _SendNotificationResponse;

  factory fromJson(Map<String, dynamic> json) => _$SendNotificationResponseFromJson(json);
}

/// What the auth server knows about one push, first match wins: no device
/// registered, every device turned this push off in its settings, the push
/// service accepted none, every accepting device has notifications denied
/// in the OS, or none was seen in the last 30 days. [sent] means the push
/// service accepted it, not that the user saw it.
enum NotificationSendOutcome() {
  @JsonValue("sent")
  sent,
  @JsonValue("no_device")
  noDevice,
  @JsonValue("turned_off")
  turnedOff,
  @JsonValue("push_error")
  pushError,
  @JsonValue("permission_denied")
  permissionDenied,
  @JsonValue("inactive_devices")
  inactiveDevices,
  // Forward-compatible fallback for outcomes added by newer auth servers.
  @JsonValue("unknown")
  unknown,
}
