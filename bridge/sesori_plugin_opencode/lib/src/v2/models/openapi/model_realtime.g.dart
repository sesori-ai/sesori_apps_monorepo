// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.6.6 (bd15a6c20e7fc1af357e209f5627f184e644c40c)

import 'package:collection/collection.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:meta/meta.dart';
import 'model_realtime_auth.g.dart';

@immutable
class ModelRealtime {
  const ModelRealtime({
    required this.protocol,
    required this.transports,
    required this.auth,
  });

  factory ModelRealtime.fromJson(Map<String, dynamic> json) {
    return ModelRealtime(
      protocol: json["protocol"] as String,
      transports: (json["transports"] as List<dynamic>?)?.map((e) => ModelRealtimeTransportsItem.fromJson(e as String)).toList(),
      auth: json["auth"] == null ? null : ModelRealtimeAuth.fromJson(json["auth"] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      "protocol": protocol,
      "transports": ?transports?.map((e) => e.toJson()).toList(),
      "auth": ?auth?.toJson(),
    };
  }

  /// Returns a copy with non-null arguments replacing existing values.
  /// Nullable fields cannot be set to null through this helper; null means keep.
  ModelRealtime copyWith({
    String? protocol,
    List<ModelRealtimeTransportsItem>? transports,
    ModelRealtimeAuth? auth,
  }) {
    return ModelRealtime(
      protocol: protocol ?? this.protocol,
      transports: transports ?? this.transports,
      auth: auth ?? this.auth,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ModelRealtime &&
          other.protocol == protocol &&
          const DeepCollectionEquality().equals(other.transports, transports) &&
          other.auth == auth);

  @override
  int get hashCode => Object.hash(protocol, const DeepCollectionEquality().hash(transports), auth);

  final String protocol;
  final List<ModelRealtimeTransportsItem>? transports;
  final ModelRealtimeAuth? auth;
}

enum ModelRealtimeTransportsItem {
  @JsonValue("webrtc")
  webrtc,
  @JsonValue("websocket")
  websocket,

  /// Fallback for values introduced by newer OpenCode servers.
  /// Encodes back to the literal string `unknown`.
  unknown,
  ;

  static ModelRealtimeTransportsItem fromJson(String value) {
    switch (value) {
      case "webrtc":
        return ModelRealtimeTransportsItem.webrtc;
      case "websocket":
        return ModelRealtimeTransportsItem.websocket;
      default:
        return ModelRealtimeTransportsItem.unknown;
    }
  }

  String toJson() {
    switch (this) {
      case ModelRealtimeTransportsItem.webrtc:
        return "webrtc";
      case ModelRealtimeTransportsItem.websocket:
        return "websocket";
      case ModelRealtimeTransportsItem.unknown:
        return 'unknown';
    }
  }
}
