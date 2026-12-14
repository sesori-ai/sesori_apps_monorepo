import "package:freezed_annotation/freezed_annotation.dart";

part "device_keys_response.freezed.dart";
part "device_keys_response.g.dart";

/// Response of `GET /auth/device-keys`: the account's enrolled app device keys
/// and whether bridges must refuse the unsigned legacy key exchange.
@Freezed(fromJson: true, toJson: true)
sealed class DeviceKeysResponse with _$DeviceKeysResponse {
  const factory({
    required List<DeviceKeySummary> deviceKeys,
    required bool legacyClientsRefused,
  }) = _DeviceKeysResponse;

  factory fromJson(Map<String, dynamic> json) => _$DeviceKeysResponseFromJson(json);
}

/// One enrolled app device key: an Ed25519 public key as standard base64 of
/// its raw 32 bytes.
@Freezed(fromJson: true, toJson: true)
sealed class DeviceKeySummary with _$DeviceKeySummary {
  const factory({
    required String publicKey,
    required DateTime createdAt,
  }) = _DeviceKeySummary;

  factory fromJson(Map<String, dynamic> json) => _$DeviceKeySummaryFromJson(json);
}
