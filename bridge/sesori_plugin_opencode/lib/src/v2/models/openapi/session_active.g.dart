// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.6.6 (bd15a6c20e7fc1af357e209f5627f184e644c40c)

import 'package:meta/meta.dart';

@immutable
class SessionActive {
  const SessionActive({
    required this.type,
  });

  factory SessionActive.fromJson(Map<String, dynamic> json) {
    return SessionActive(
      type: json["type"] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      "type": type,
    };
  }

  /// Returns a copy with non-null arguments replacing existing values.
  /// Nullable fields cannot be set to null through this helper; null means keep.
  SessionActive copyWith({
    String? type,
  }) {
    return SessionActive(
      type: type ?? this.type,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionActive &&
          other.type == type);

  @override
  int get hashCode => type.hashCode;

  final String type;
}
