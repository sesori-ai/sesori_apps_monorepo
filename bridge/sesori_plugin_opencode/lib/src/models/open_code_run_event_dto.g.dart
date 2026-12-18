// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'open_code_run_event_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OpenCodeRunEventDto _$OpenCodeRunEventDtoFromJson(Map json) =>
    _OpenCodeRunEventDto(
      type: $enumDecodeNullable(
        _$OpenCodeRunEventTypeEnumMap,
        json['type'],
        unknownValue: OpenCodeRunEventType.unknown,
      ),
      part: json['part'] == null
          ? null
          : OpenCodeRunPartDto.fromJson(
              Map<String, dynamic>.from(json['part'] as Map),
            ),
    );

const _$OpenCodeRunEventTypeEnumMap = {
  OpenCodeRunEventType.stepStart: 'step_start',
  OpenCodeRunEventType.text: 'text',
  OpenCodeRunEventType.error: 'error',
  OpenCodeRunEventType.unknown: 'unknown',
};

_OpenCodeRunPartDto _$OpenCodeRunPartDtoFromJson(Map json) =>
    _OpenCodeRunPartDto(text: json['text'] as String?);
