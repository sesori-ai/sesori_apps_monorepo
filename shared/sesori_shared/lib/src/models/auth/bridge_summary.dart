import "package:freezed_annotation/freezed_annotation.dart";

import "../sesori/health_response.dart" show BridgeKind;

part "bridge_summary.freezed.dart";
part "bridge_summary.g.dart";

/// A bridge registered with the auth server, as returned by the
/// `/auth/bridges` endpoints and the `bridges` field of `/auth/me`.
@Freezed(fromJson: true, toJson: true)
sealed class BridgeSummary with _$BridgeSummary {
  const factory({
    required String id,

    /// The display name: the user's nickname when set, otherwise [hostname].
    required String name,

    /// The name the computer registered with.
    required String hostname,
    @JsonKey(unknownEnumValue: BridgePlatform.unknown) required BridgePlatform platform,
    required BridgeRegistrationStatus status,
    required DateTime addedAt,
    required DateTime? lastSeenAt,

    /// How the bridge was installed, which decides how the user starts it.
    /// Null when unknown: the bridge registered before kind existed, the
    /// server predates the field, or it reports a kind this client does not
    /// know yet.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) required BridgeKind? kind,

    /// The bridge's Ed25519 identity public key (standard base64 of the raw 32
    /// bytes) from the auth server's key directory. Null when the bridge has
    /// not registered one yet, or the server predates the key directory.
    required String? identityKey,

    /// Whether an app may accept an unsigned legacy `ready` from this bridge.
    /// The server sets it only for a keyless record created before the key
    /// directory existed, and it only ever goes from true to false.
    // COMPATIBILITY 2026-12-14 (v2.0.0): auth servers before the key directory omit this field. None of their
    // records has an identity key, so every bridge they list may still answer with the legacy handshake, and
    // absence means true. Make it required once every deployed auth server sends it.
    @Default(true) bool legacyHandshakeAllowed,
  }) = _BridgeSummary;

  factory fromJson(Map<String, dynamic> json) => _$BridgeSummaryFromJson(json);
}

/// The operating system a bridge registered from.
enum BridgePlatform() {
  macos,
  windows,
  linux,

  /// A platform a newer server reports that this client does not know yet.
  unknown,
}

/// The connectivity the relay last reported to the auth server for a bridge.
/// Named apart from the relay socket's own bridge status.
enum BridgeRegistrationStatus() {
  active,
  inactive,
}
