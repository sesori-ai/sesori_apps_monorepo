import "package:freezed_annotation/freezed_annotation.dart";

part "dismiss_notification_request.freezed.dart";

part "dismiss_notification_request.g.dart";

/// `POST /notifications/dismiss` on the auth server: takes the push sent with
/// [collapseKey] back on every device of the user.
@Freezed(fromJson: true, toJson: true)
sealed class DismissNotificationRequest with _$DismissNotificationRequest {
  const factory({
    required String collapseKey,
  }) = _DismissNotificationRequest;

  factory fromJson(Map<String, dynamic> json) => _$DismissNotificationRequestFromJson(json);
}
