// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.7.0 (0bca64a044e2313bc4120aabb9b7eef995dcee1c)

import 'package:json_annotation/json_annotation.dart';

enum ModelToolUpdate {
  @JsonValue("add")
  add,
  @JsonValue("remove")
  remove,
  @JsonValue("replace")
  replace,

  /// Fallback for values introduced by newer OpenCode servers.
  /// Encodes back to the literal string `unknown`.
  unknown,
  ;

  static ModelToolUpdate fromJson(String value) {
    switch (value) {
      case "add":
        return ModelToolUpdate.add;
      case "remove":
        return ModelToolUpdate.remove;
      case "replace":
        return ModelToolUpdate.replace;
      default:
        return ModelToolUpdate.unknown;
    }
  }

  String toJson() {
    switch (this) {
      case ModelToolUpdate.add:
        return "add";
      case ModelToolUpdate.remove:
        return "remove";
      case ModelToolUpdate.replace:
        return "replace";
      case ModelToolUpdate.unknown:
        return 'unknown';
    }
  }
}
