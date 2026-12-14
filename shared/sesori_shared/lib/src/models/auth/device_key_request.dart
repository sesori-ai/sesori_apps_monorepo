import "package:freezed_annotation/freezed_annotation.dart";

part "device_key_request.freezed.dart";
part "device_key_request.g.dart";

/// Request body for `POST /auth/device-keys` (enroll) and
/// `POST /auth/device-keys/delete` (remove). Key writes require the account's
/// [refreshToken], which the relay never sees; an access token is not enough.
/// [publicKey] is the app's Ed25519 device public key as standard base64 of its
/// raw 32 bytes.
@Freezed(fromJson: true, toJson: true)
sealed class DeviceKeyRequest with _$DeviceKeyRequest {
  const factory({
    required String refreshToken,
    required String publicKey,
  }) = _DeviceKeyRequest;

  factory fromJson(Map<String, dynamic> json) => _$DeviceKeyRequestFromJson(json);
}
