// ignore_for_file: invalid_annotation_target, Freezed forwards factory JSON configuration to generated classes

import "package:freezed_annotation/freezed_annotation.dart";

part "antigravity_permission_dto.freezed.dart";
part "antigravity_permission_dto.g.dart";

const _input = Freezed(copyWith: false, equal: false, toStringOverride: false, toJson: false);

@JsonEnum(fieldRename: FieldRename.snake)
enum AntigravityPermissionKind() {
  allowOnce,
  allowAlways,
  rejectOnce,
  rejectAlways,
  unknown,
}

/// Standard ACP tool categories; absent or future values retain an honest display fallback.
enum AntigravityPermissionToolKind() {
  read,
  edit,
  delete,
  move,
  search,
  execute,
  think,
  fetch,
  other,
  unknown,
}

/// Antigravity's own name of a tool, of those whose input an approval reads.
@JsonEnum(fieldRename: FieldRename.snake)
enum AntigravityPermissionToolName() {
  callMcpTool,
  unknown,
}

@_input
sealed class AntigravityPermissionRequestDto with _$AntigravityPermissionRequestDto {
  @JsonSerializable(checked: true, createToJson: false)
  const factory({
    required String sessionId,
    required AntigravityPermissionToolDto toolCall,
    @JsonKey(fromJson: _optionsFromJson) required List<AntigravityPermissionOptionDto> options,
  }) = _AntigravityPermissionRequestDto;
  factory fromJson(Map<String, dynamic> json) => _$AntigravityPermissionRequestDtoFromJson(json);
}

@_input
sealed class AntigravityPermissionToolDto with _$AntigravityPermissionToolDto {
  @JsonSerializable(checked: true, createToJson: false)
  const factory({
    required String toolCallId,
    // The pinned release leaves out an empty title.
    required String? title,
    @JsonKey(unknownEnumValue: AntigravityPermissionToolKind.unknown) required AntigravityPermissionToolKind? kind,
    required List<AntigravityPermissionPathDto>? locations,
    required List<AntigravityPermissionPathDto>? content,
    @JsonKey(unknownEnumValue: AntigravityPermissionToolName.unknown) required AntigravityPermissionToolName? name,
    @JsonKey(fromJson: _mcpCallOrNull) required AntigravityPermissionMcpCallDto? rawInput,
  }) = _AntigravityPermissionToolDto;
  factory fromJson(Map<String, dynamic> json) => _$AntigravityPermissionToolDtoFromJson(json);
}

/// What [AntigravityPermissionToolName.callMcpTool] calls. A field of another
/// type reads as absent, so it can't cancel the request.
@_input
sealed class AntigravityPermissionMcpCallDto with _$AntigravityPermissionMcpCallDto {
  @JsonSerializable(checked: true, createToJson: false)
  const factory({
    @JsonKey(name: "ServerName", fromJson: _textOrNull) required String? serverName,
    @JsonKey(name: "ToolName", fromJson: _textOrNull) required String? toolName,
    @JsonKey(name: "Arguments", fromJson: _fieldsOrNull) required Map<String, Object?>? arguments,
  }) = _AntigravityPermissionMcpCallDto;
  factory fromJson(Map<String, dynamic> json) => _$AntigravityPermissionMcpCallDtoFromJson(json);
}

/// One entry of a tool call's locations or content. Only a diff has a path in its content.
@_input
sealed class AntigravityPermissionPathDto with _$AntigravityPermissionPathDto {
  @JsonSerializable(checked: true, createToJson: false)
  const factory({required String? path}) = _AntigravityPermissionPathDto;
  factory fromJson(Map<String, dynamic> json) => _$AntigravityPermissionPathDtoFromJson(json);
}

@_input
sealed class AntigravityPermissionOptionDto with _$AntigravityPermissionOptionDto {
  @JsonSerializable(checked: true, createToJson: false)
  const factory({
    required String optionId,
    required String name,
    @JsonKey(unknownEnumValue: AntigravityPermissionKind.unknown) required AntigravityPermissionKind kind,
    @JsonKey(name: "_meta") required AntigravityPermissionMetadataDto? metadata,
  }) = _AntigravityPermissionOptionDto;
  factory fromJson(Map<String, dynamic> json) => _$AntigravityPermissionOptionDtoFromJson(json);
}

@_input
sealed class AntigravityPermissionMetadataDto with _$AntigravityPermissionMetadataDto {
  @JsonSerializable(checked: true, createToJson: false)
  const factory({
    @JsonKey(name: "agy.security.warning", fromJson: _warningPresent) @Default(false) bool hasWarning,
  }) = _AntigravityPermissionMetadataDto;
  factory fromJson(Map<String, dynamic> json) => _$AntigravityPermissionMetadataDtoFromJson(json);
}

// Warning contents are opaque and never rendered; only their presence matters.
bool _warningPresent(Object? value) => value != null;

String? _textOrNull(Object? value) => value is String && value.trim().isNotEmpty ? value : null;

Map<String, Object?>? _fieldsOrNull(Object? value) => value is Map ? value.cast<String, Object?>() : null;

AntigravityPermissionMcpCallDto? _mcpCallOrNull(Object? value) =>
    value is Map ? AntigravityPermissionMcpCallDto.fromJson(value.cast<String, dynamic>()) : null;

// Bound the external list before generated parsing allocates all option DTOs.
List<AntigravityPermissionOptionDto> _optionsFromJson(List<dynamic> entries) {
  if (entries.length > 32) throw const FormatException("Too many Antigravity permission options");
  return entries.cast<Map<String, dynamic>>().map(AntigravityPermissionOptionDto.fromJson).toList(growable: false);
}
