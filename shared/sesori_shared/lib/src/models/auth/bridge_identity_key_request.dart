import "package:freezed_annotation/freezed_annotation.dart";

part "bridge_identity_key_request.freezed.dart";
part "bridge_identity_key_request.g.dart";

/// Request body for `PUT /auth/bridges/:bridgeId/identity-key`, which sets or
/// replaces a bridge's identity key. Key writes require the account's
/// [refreshToken], which the relay never sees; an access token is not enough.
/// [identityKey] is the bridge's Ed25519 public key as standard base64 of its
/// raw 32 bytes.
@Freezed(fromJson: true, toJson: true)
sealed class BridgeIdentityKeyRequest with _$BridgeIdentityKeyRequest {
  const factory({
    required String refreshToken,
    required String identityKey,
  }) = _BridgeIdentityKeyRequest;

  factory fromJson(Map<String, dynamic> json) => _$BridgeIdentityKeyRequestFromJson(json);
}
