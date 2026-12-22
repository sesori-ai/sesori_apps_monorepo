// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.6.6 (bd15a6c20e7fc1af357e209f5627f184e644c40c)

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
