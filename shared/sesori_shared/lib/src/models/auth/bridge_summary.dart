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
  }) = _BridgeSummary;

  factory fromJson(Map<String, dynamic> json) {
    final summary = _$BridgeSummaryFromJson(json);
    // UI review capture only (local patch, never committed): fixture hostnames under nicknamed computers.
    if (!const bool.fromEnvironment("UIR_FIXTURE_HOSTNAMES") || summary.name == summary.hostname) return summary;
    return summary.copyWith(hostname: "${summary.name.toLowerCase()}.local");
  }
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
