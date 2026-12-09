// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'codex_background_terminals_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CodexBackgroundTerminalsDto _$CodexBackgroundTerminalsDtoFromJson(Map json) =>
    _CodexBackgroundTerminalsDto(
      data: (json['data'] as List<dynamic>)
          .map(
            (e) => CodexBackgroundTerminalDto.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );

_CodexBackgroundTerminalDto _$CodexBackgroundTerminalDtoFromJson(Map json) =>
    _CodexBackgroundTerminalDto(
      processId: json['processId'] as String,
      command: json['command'] as String?,
    );
