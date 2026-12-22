// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.6.6 (bd15a6c20e7fc1af357e209f5627f184e644c40c)

import 'package:json_annotation/json_annotation.dart';

enum ModelMaxTokensField {
  @JsonValue("max_completion_tokens")
  maxCompletionTokens,
  @JsonValue("max_tokens")
  maxTokens,

  /// Fallback for values introduced by newer OpenCode servers.
  /// Encodes back to the literal string `unknown`.
  unknown,
  ;

  static ModelMaxTokensField fromJson(String value) {
    switch (value) {
      case "max_completion_tokens":
        return ModelMaxTokensField.maxCompletionTokens;
      case "max_tokens":
        return ModelMaxTokensField.maxTokens;
      default:
        return ModelMaxTokensField.unknown;
    }
  }

  String toJson() {
    switch (this) {
      case ModelMaxTokensField.maxCompletionTokens:
        return "max_completion_tokens";
      case ModelMaxTokensField.maxTokens:
        return "max_tokens";
      case ModelMaxTokensField.unknown:
        return 'unknown';
    }
  }
}
