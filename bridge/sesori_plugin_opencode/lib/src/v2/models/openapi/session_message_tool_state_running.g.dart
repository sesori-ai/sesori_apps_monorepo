// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.5.1 (d98c6c183c72d0f9aa66108721b2a27c04936df2)

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';
import 'session_message_tool_state.g.dart';

@immutable
class SessionMessageToolStateRunning implements SessionMessageToolState {
  const SessionMessageToolStateRunning({
    required this.input,
    required this.metadata,
    required this.data,
  });

  factory SessionMessageToolStateRunning.fromJson(Map<String, dynamic> json) {
    return SessionMessageToolStateRunning(
      input: json["input"] as Map<String, dynamic>,
      metadata: json["metadata"] as Map<String, dynamic>,
      data: json["data"] as Object?,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      "status": "running",
      "input": input,
      "metadata": metadata,
      "data": ?data,
    };
  }

  /// Returns a copy with non-null arguments replacing existing values.
  /// Nullable fields cannot be set to null through this helper; null means keep.
  SessionMessageToolStateRunning copyWith({
    Map<String, dynamic>? input,
    Map<String, dynamic>? metadata,
    Object? data,
  }) {
    return SessionMessageToolStateRunning(
      input: input ?? this.input,
      metadata: metadata ?? this.metadata,
      data: data ?? this.data,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionMessageToolStateRunning &&
          const DeepCollectionEquality().equals(other.input, input) &&
          const DeepCollectionEquality().equals(other.metadata, metadata) &&
          const DeepCollectionEquality().equals(other.data, data));

  @override
  int get hashCode => Object.hash(const DeepCollectionEquality().hash(input), const DeepCollectionEquality().hash(metadata), const DeepCollectionEquality().hash(data));

  final Map<String, dynamic> input;
  final Map<String, dynamic> metadata;
  final Object? data;
}
