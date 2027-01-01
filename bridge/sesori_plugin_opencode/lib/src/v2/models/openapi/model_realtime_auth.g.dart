// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.7.0 (0bca64a044e2313bc4120aabb9b7eef995dcee1c)

import 'package:json_annotation/json_annotation.dart';

enum ModelRealtimeAuth {
  @JsonValue("ephemeral")
  ephemeral,
  @JsonValue("none")
  none,
  @JsonValue("direct")
  direct,

  /// Fallback for values introduced by newer OpenCode servers.
  /// Encodes back to the literal string `unknown`.
  unknown,
  ;

  static ModelRealtimeAuth fromJson(String value) {
    switch (value) {
      case "ephemeral":
        return ModelRealtimeAuth.ephemeral;
      case "none":
        return ModelRealtimeAuth.none;
      case "direct":
        return ModelRealtimeAuth.direct;
      default:
        return ModelRealtimeAuth.unknown;
    }
  }

  String toJson() {
    switch (this) {
      case ModelRealtimeAuth.ephemeral:
        return "ephemeral";
      case ModelRealtimeAuth.none:
        return "none";
      case ModelRealtimeAuth.direct:
        return "direct";
      case ModelRealtimeAuth.unknown:
        return 'unknown';
    }
  }
}
