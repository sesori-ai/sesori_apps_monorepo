import "package:freezed_annotation/freezed_annotation.dart";

part "claude_token_usage_dto.freezed.dart";
part "claude_token_usage_dto.g.dart";

/// Token counts of a `result` frame. Its input excludes both cache counts, and
/// its output includes thinking.
///
/// The turn's `usage` spells them snake_case and each `modelUsage` entry spells
/// them camelCase, so each count reads whichever is present. Verified against
/// Claude CLI 2.1.354.
@Freezed(fromJson: true, toJson: false)
sealed class ClaudeTokenUsageDto with _$ClaudeTokenUsageDto {
  const factory({
    @JsonKey(readValue: _readInput, fromJson: _intOrNull) required int? inputTokens,
    @JsonKey(readValue: _readCacheRead, fromJson: _intOrNull) required int? cacheReadTokens,
    @JsonKey(readValue: _readCacheCreation, fromJson: _intOrNull) required int? cacheCreationTokens,
    @JsonKey(readValue: _readOutput, fromJson: _intOrNull) required int? outputTokens,
  }) = _ClaudeTokenUsageDto;

  factory fromJson(Map<String, dynamic> json) => _$ClaudeTokenUsageDtoFromJson(json);

  /// Null when [json] is not an object.
  static ClaudeTokenUsageDto? fromJsonOrNull({required Object? json}) =>
      json is Map ? ClaudeTokenUsageDto.fromJson(json.cast<String, dynamic>()) : null;
}

// ignore: no_slop_linter/prefer_required_named_parameters, json_serializable readValue signature
Object? _readInput(Map<dynamic, dynamic> json, String _) => json["inputTokens"] ?? json["input_tokens"];

// ignore: no_slop_linter/prefer_required_named_parameters, json_serializable readValue signature
Object? _readCacheRead(Map<dynamic, dynamic> json, String _) =>
    json["cacheReadInputTokens"] ?? json["cache_read_input_tokens"];

// ignore: no_slop_linter/prefer_required_named_parameters, json_serializable readValue signature
Object? _readCacheCreation(Map<dynamic, dynamic> json, String _) =>
    json["cacheCreationInputTokens"] ?? json["cache_creation_input_tokens"];

// ignore: no_slop_linter/prefer_required_named_parameters, json_serializable readValue signature
Object? _readOutput(Map<dynamic, dynamic> json, String _) => json["outputTokens"] ?? json["output_tokens"];

int? _intOrNull(Object? value) => value is num ? value.toInt() : null;
