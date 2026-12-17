// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.6.6 (bd15a6c20e7fc1af357e209f5627f184e644c40c)

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

@immutable
class SessionMetadata {
  const SessionMetadata({required this.json});
  factory SessionMetadata.fromJson(Map<String, dynamic> json) {
    return SessionMetadata(json: json);
  }
  Map<String, dynamic> toJson() => json;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionMetadata &&
          const DeepCollectionEquality().equals(other.json, json));

  @override
  int get hashCode => const DeepCollectionEquality().hash(json);

  final Map<String, dynamic> json;
}
