// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.4.4 (5b84793faccfc258d866080ae3d9bdc3586c6ae9)

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

@immutable
class SessionMessageNative {
  const SessionMessageNative({required this.json});
  factory SessionMessageNative.fromJson(Map<String, dynamic> json) {
    return SessionMessageNative(json: json);
  }
  Map<String, dynamic> toJson() => json;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionMessageNative &&
          const DeepCollectionEquality().equals(other.json, json));

  @override
  int get hashCode => const DeepCollectionEquality().hash(json);

  final Map<String, dynamic> json;
}
