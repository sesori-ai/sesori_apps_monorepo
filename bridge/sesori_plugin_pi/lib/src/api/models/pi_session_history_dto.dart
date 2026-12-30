import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../../models/pi_assistant_stop_reason.dart";
import "../../models/pi_thinking_level.dart";

part "pi_session_history_dto.freezed.dart";
part "pi_session_history_dto.g.dart";

@Freezed(fromJson: true, toJson: false, toStringOverride: false)
sealed class PiSessionEntriesDto with _$PiSessionEntriesDto {
  const factory({
    required List<PiSessionEntryDto> entries,
    required String? leafId,
  }) = _PiSessionEntriesDto;

  factory fromJson(Map<String, dynamic> json) => _$PiSessionEntriesDtoFromJson(json);
}

@Freezed(
  fromJson: true,
  toJson: false,
  toStringOverride: false,
  unionKey: "type",
  unionValueCase: FreezedUnionCase.none,
  fallbackUnion: "unknown",
)
sealed class PiSessionEntryDto with _$PiSessionEntryDto {
  @FreezedUnionValue("message")
  const factory message({
    required String id,
    required String? parentId,
    required DateTime timestamp,
    required PiAgentMessageDto message,
  }) = PiMessageEntryDto;

  @FreezedUnionValue("thinking_level_change")
  const factory thinkingLevelChange({
    required String id,
    required String? parentId,
    required DateTime timestamp,
    @JsonKey(fromJson: _thinkingLevelOrNull) required PiThinkingLevel? thinkingLevel,
  }) = PiThinkingLevelChangeEntryDto;

  @FreezedUnionValue("model_change")
  const factory modelChange({
    required String id,
    required String? parentId,
    required DateTime timestamp,
  }) = PiModelChangeEntryDto;

  @FreezedUnionValue("compaction")
  const factory compaction({
    required String id,
    required String? parentId,
    required DateTime timestamp,
    @JsonKey(fromJson: _nonEmptyStringOrNull) required String? summary,
  }) = PiCompactionEntryDto;

  @FreezedUnionValue("branch_summary")
  const factory branchSummary({
    required String id,
    required String? parentId,
    required DateTime timestamp,
  }) = PiBranchSummaryEntryDto;

  @FreezedUnionValue("custom")
  const factory custom({
    required String id,
    required String? parentId,
    required DateTime timestamp,
  }) = PiCustomEntryDto;

  @FreezedUnionValue("custom_message")
  const factory customMessage({
    required String id,
    required String? parentId,
    required DateTime timestamp,
    @JsonKey(fromJson: _contentFromJson) required List<PiContentDto> content,
    required bool display,
  }) = PiCustomMessageEntryDto;

  @FreezedUnionValue("label")
  const factory label({
    required String id,
    required String? parentId,
    required DateTime timestamp,
  }) = PiLabelEntryDto;

  @FreezedUnionValue("session_info")
  const factory sessionInfo({
    required String id,
    required String? parentId,
    required DateTime timestamp,
  }) = PiSessionInfoEntryDto;

  const factory unknown({
    required String id,
    required String? parentId,
    required DateTime timestamp,
  }) = PiUnknownEntryDto;

  factory fromJson(Map<String, dynamic> json) => _$PiSessionEntryDtoFromJson(json);
}

@Freezed(
  fromJson: true,
  toJson: false,
  toStringOverride: false,
  unionKey: "role",
  unionValueCase: FreezedUnionCase.none,
  fallbackUnion: "unknown",
)
sealed class PiAgentMessageDto with _$PiAgentMessageDto {
  @FreezedUnionValue("user")
  const factory user({
    @JsonKey(fromJson: _contentFromJson) required List<PiContentDto> content,
    @JsonKey(fromJson: _intOrNull) required int? timestamp,
  }) = PiUserMessageDto;

  @FreezedUnionValue("assistant")
  const factory assistant({
    @JsonKey(fromJson: _contentFromJson) required List<PiContentDto> content,
    required String? provider,
    required String? model,
    @JsonKey(fromJson: _stopReasonOrNull) required PiAssistantStopReason? stopReason,
    required String? errorMessage,
    @JsonKey(fromJson: _intOrNull) required int? timestamp,
    @JsonKey(fromJson: _usageOrNull) required PiUsageDto? usage,
  }) = PiAssistantMessageDto;

  @FreezedUnionValue("toolResult")
  const factory toolResult({
    required String toolCallId,
    required String toolName,
    @JsonKey(fromJson: _contentFromJson) required List<PiContentDto> content,
    required bool isError,
    @JsonKey(fromJson: _intOrNull) required int? timestamp,
  }) = PiToolResultMessageDto;

  @FreezedUnionValue("bashExecution")
  const factory bashExecution({
    required String command,
    required String output,
    @JsonKey(fromJson: _intOrNull) required int? exitCode,
    required bool cancelled,
    required bool truncated,
    @JsonKey(fromJson: _intOrNull) required int? timestamp,
  }) = PiBashExecutionMessageDto;

  @FreezedUnionValue("custom")
  const factory custom({
    @JsonKey(fromJson: _contentFromJson) required List<PiContentDto> content,
    required bool display,
    @JsonKey(fromJson: _intOrNull) required int? timestamp,
  }) = PiCustomMessageDto;

  @FreezedUnionValue("branchSummary")
  const factory branchSummary({
    @JsonKey(fromJson: _intOrNull) required int? timestamp,
  }) = PiBranchSummaryMessageDto;

  @FreezedUnionValue("compactionSummary")
  const factory compactionSummary({
    @JsonKey(fromJson: _intOrNull) required int? timestamp,
  }) = PiCompactionSummaryMessageDto;

  const factory unknown({
    @JsonKey(fromJson: _intOrNull) required int? timestamp,
  }) = PiUnknownMessageDto;

  factory fromJson(Map<String, dynamic> json) => _$PiAgentMessageDtoFromJson(json);
}

@Freezed(
  fromJson: true,
  toJson: false,
  toStringOverride: false,
  unionKey: "type",
  unionValueCase: FreezedUnionCase.none,
  fallbackUnion: "unknown",
)
sealed class PiContentDto with _$PiContentDto {
  @FreezedUnionValue("text")
  const factory text({required String text}) = PiTextContentDto;

  @FreezedUnionValue("image")
  const factory image({
    required String data,
    required String mimeType,
  }) = PiImageContentDto;

  @FreezedUnionValue("thinking")
  const factory thinking({
    required String thinking,
    required bool? redacted,
  }) = PiThinkingContentDto;

  @FreezedUnionValue("toolCall")
  const factory toolCall({
    required String id,
    required String name,
    required Object? arguments,
  }) = PiToolCallContentDto;

  const factory unknown() = PiUnknownContentDto;

  factory fromJson(Map<String, dynamic> json) => _$PiContentDtoFromJson(json);
}

/// What one model call used (verified 0.99.0 and 1.10.0). The counts never
/// overlap: [input] leaves cached tokens out. A call that failed or was stopped
/// carries what the provider had reported by then, often 0.
@Freezed(fromJson: true, toJson: false)
sealed class PiUsageDto with _$PiUsageDto {
  const factory({
    required int input,

    /// Includes reasoning.
    required int output,

    /// 0 also when the provider doesn't report it, like [cacheWrite].
    required int cacheRead,
    required int cacheWrite,
  }) = _PiUsageDto;

  factory fromJson(Map<String, dynamic> json) => _$PiUsageDtoFromJson(json);
}

List<PiContentDto> _contentFromJson(Object? value) {
  if (value == null) return const [];
  if (value is String) return [PiContentDto.text(text: value)];
  if (value is! List) throw const FormatException("Expected message content");
  return [
    for (final block in value)
      PiContentDto.fromJson(
        block is Map<String, dynamic> ? block : throw const FormatException("Expected message content object"),
      ),
  ];
}

String? _nonEmptyStringOrNull(Object? value) => value is String && value.isNotEmpty ? value : null;

int? _intOrNull(Object? value) => value is num && value.isFinite ? value.toInt() : null;

PiAssistantStopReason? _stopReasonOrNull(Object? value) =>
    PiAssistantStopReason.tryParse(value: value is String ? value : null);

PiThinkingLevel? _thinkingLevelOrNull(Object? value) => PiThinkingLevel.tryParse(value: value is String ? value : null);

/// Damaged counts must not drop the message that carries them.
PiUsageDto? _usageOrNull(Object? value) {
  if (value == null) return null;
  try {
    if (value is! Map<String, dynamic>) throw const FormatException("Expected usage object");
    final usage = PiUsageDto.fromJson(value);
    if (usage.input < 0 || usage.output < 0 || usage.cacheRead < 0 || usage.cacheWrite < 0) {
      throw const FormatException("Expected usage counts of 0 or more");
    }
    return usage;
  } on Object catch (error, stackTrace) {
    Log.w("[pi] message usage could not be decoded; not counting it", error, stackTrace);
    return null;
  }
}
