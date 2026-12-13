import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../foundation/models/notification_permission.dart";

part "register_fid_request.freezed.dart";
part "register_fid_request.g.dart";

/// Registers this installation's Firebase Installation ID for push delivery.
@Freezed(fromJson: true, toJson: true)
sealed class RegisterFidRequest with _$RegisterFidRequest {
  const factory({
    required String fid,
    required DevicePlatform platform,
    // The server uses it to remove this device's older FCM registration-token
    // rows, so the pre-FID token stops duplicating pushes.
    required String deviceId,
    // Lets the server tell a send that reached no one who can see it apart from
    // a delivered one.
    required NotificationPermission notificationPermission,
  }) = _RegisterFidRequest;

  factory fromJson(Map<String, dynamic> json) => _$RegisterFidRequestFromJson(json);
}
