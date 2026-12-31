// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'antigravity_permission_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AntigravityPermissionRequestDto _$AntigravityPermissionRequestDtoFromJson(
  Map json,
) => $checkedCreate('_AntigravityPermissionRequestDto', json, ($checkedConvert) {
  final val = _AntigravityPermissionRequestDto(
    sessionId: $checkedConvert('sessionId', (v) => v as String),
    toolCall: $checkedConvert(
      'toolCall',
      (v) => AntigravityPermissionToolDto.fromJson(
        Map<String, dynamic>.from(v as Map),
      ),
    ),
    options: $checkedConvert('options', (v) => _optionsFromJson(v as List)),
  );
  return val;
});

_AntigravityPermissionToolDto _$AntigravityPermissionToolDtoFromJson(
  Map json,
) => $checkedCreate('_AntigravityPermissionToolDto', json, ($checkedConvert) {
  final val = _AntigravityPermissionToolDto(
    toolCallId: $checkedConvert('toolCallId', (v) => v as String),
    title: $checkedConvert('title', (v) => v as String?),
    kind: $checkedConvert(
      'kind',
      (v) => $enumDecodeNullable(
        _$AntigravityPermissionToolKindEnumMap,
        v,
        unknownValue: AntigravityPermissionToolKind.unknown,
      ),
    ),
    locations: $checkedConvert(
      'locations',
      (v) => (v as List<dynamic>?)
          ?.map(
            (e) => AntigravityPermissionPathDto.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    ),
    content: $checkedConvert(
      'content',
      (v) => (v as List<dynamic>?)
          ?.map(
            (e) => AntigravityPermissionPathDto.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    ),
    name: $checkedConvert(
      'name',
      (v) => $enumDecodeNullable(
        _$AntigravityPermissionToolNameEnumMap,
        v,
        unknownValue: AntigravityPermissionToolName.unknown,
      ),
    ),
    rawInput: $checkedConvert('rawInput', (v) => _mcpCallOrNull(v)),
  );
  return val;
});

const _$AntigravityPermissionToolKindEnumMap = {
  AntigravityPermissionToolKind.read: 'read',
  AntigravityPermissionToolKind.edit: 'edit',
  AntigravityPermissionToolKind.delete: 'delete',
  AntigravityPermissionToolKind.move: 'move',
  AntigravityPermissionToolKind.search: 'search',
  AntigravityPermissionToolKind.execute: 'execute',
  AntigravityPermissionToolKind.think: 'think',
  AntigravityPermissionToolKind.fetch: 'fetch',
  AntigravityPermissionToolKind.other: 'other',
  AntigravityPermissionToolKind.unknown: 'unknown',
};

const _$AntigravityPermissionToolNameEnumMap = {
  AntigravityPermissionToolName.callMcpTool: 'call_mcp_tool',
  AntigravityPermissionToolName.unknown: 'unknown',
};

_AntigravityPermissionMcpCallDto _$AntigravityPermissionMcpCallDtoFromJson(
  Map json,
) => $checkedCreate(
  '_AntigravityPermissionMcpCallDto',
  json,
  ($checkedConvert) {
    final val = _AntigravityPermissionMcpCallDto(
      serverName: $checkedConvert('ServerName', (v) => _textOrNull(v)),
      toolName: $checkedConvert('ToolName', (v) => _textOrNull(v)),
      arguments: $checkedConvert('Arguments', (v) => _fieldsOrNull(v)),
    );
    return val;
  },
  fieldKeyMap: const {
    'serverName': 'ServerName',
    'toolName': 'ToolName',
    'arguments': 'Arguments',
  },
);

_AntigravityPermissionPathDto _$AntigravityPermissionPathDtoFromJson(
  Map json,
) => $checkedCreate('_AntigravityPermissionPathDto', json, ($checkedConvert) {
  final val = _AntigravityPermissionPathDto(
    path: $checkedConvert('path', (v) => v as String?),
  );
  return val;
});

_AntigravityPermissionOptionDto _$AntigravityPermissionOptionDtoFromJson(
  Map json,
) => $checkedCreate('_AntigravityPermissionOptionDto', json, ($checkedConvert) {
  final val = _AntigravityPermissionOptionDto(
    optionId: $checkedConvert('optionId', (v) => v as String),
    name: $checkedConvert('name', (v) => v as String),
    kind: $checkedConvert(
      'kind',
      (v) => $enumDecode(
        _$AntigravityPermissionKindEnumMap,
        v,
        unknownValue: AntigravityPermissionKind.unknown,
      ),
    ),
    metadata: $checkedConvert(
      '_meta',
      (v) => v == null
          ? null
          : AntigravityPermissionMetadataDto.fromJson(
              Map<String, dynamic>.from(v as Map),
            ),
    ),
  );
  return val;
}, fieldKeyMap: const {'metadata': '_meta'});

const _$AntigravityPermissionKindEnumMap = {
  AntigravityPermissionKind.allowOnce: 'allow_once',
  AntigravityPermissionKind.allowAlways: 'allow_always',
  AntigravityPermissionKind.rejectOnce: 'reject_once',
  AntigravityPermissionKind.rejectAlways: 'reject_always',
  AntigravityPermissionKind.unknown: 'unknown',
};

_AntigravityPermissionMetadataDto _$AntigravityPermissionMetadataDtoFromJson(
  Map json,
) => $checkedCreate('_AntigravityPermissionMetadataDto', json, (
  $checkedConvert,
) {
  final val = _AntigravityPermissionMetadataDto(
    hasWarning: $checkedConvert(
      'agy.security.warning',
      (v) => v == null ? false : _warningPresent(v),
    ),
  );
  return val;
}, fieldKeyMap: const {'hasWarning': 'agy.security.warning'});
