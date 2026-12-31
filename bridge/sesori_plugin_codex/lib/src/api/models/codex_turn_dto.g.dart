// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'codex_turn_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CodexTurnStartResponseDto _$CodexTurnStartResponseDtoFromJson(Map json) =>
    _CodexTurnStartResponseDto(
      turn: json['turn'] == null
          ? null
          : CodexTurnDto.fromJson(
              Map<String, dynamic>.from(json['turn'] as Map),
            ),
    );

_CodexThreadTurnsPageDto _$CodexThreadTurnsPageDtoFromJson(Map json) =>
    _CodexThreadTurnsPageDto(
      data: (json['data'] as List<dynamic>?)
          ?.map(
            (e) => CodexTurnDto.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );

_CodexTurnErrorDto _$CodexTurnErrorDtoFromJson(Map json) => _CodexTurnErrorDto(
  codexErrorInfo: _$JsonConverterFromJson<Object, CodexErrorKind>(
    json['codexErrorInfo'],
    const _CodexErrorKindConverter().fromJson,
  ),
);

Value? _$JsonConverterFromJson<Json, Value>(
  Object? json,
  Value? Function(Json json) fromJson,
) => json == null ? null : fromJson(json as Json);

_CodexTurnDto _$CodexTurnDtoFromJson(Map json) => _CodexTurnDto(
  id: json['id'] as String?,
  status: $enumDecodeNullable(
    _$CodexTurnStatusEnumMap,
    json['status'],
    unknownValue: CodexTurnStatus.unknown,
  ),
);

const _$CodexTurnStatusEnumMap = {
  CodexTurnStatus.completed: 'completed',
  CodexTurnStatus.interrupted: 'interrupted',
  CodexTurnStatus.failed: 'failed',
  CodexTurnStatus.inProgress: 'inProgress',
  CodexTurnStatus.unknown: 'unknown',
};
