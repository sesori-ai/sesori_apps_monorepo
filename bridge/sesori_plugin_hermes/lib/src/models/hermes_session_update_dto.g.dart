// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_session_update_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_HermesSessionUpdateDto _$HermesSessionUpdateDtoFromJson(Map json) =>
    _HermesSessionUpdateDto(
      sessionUpdate: json['sessionUpdate'] as String?,
      meta: json['_meta'] == null
          ? null
          : HermesUpdateMetaDto.fromJson(
              Map<String, dynamic>.from(json['_meta'] as Map),
            ),
      content: json['content'] == null
          ? null
          : HermesTextContentDto.fromJson(
              Map<String, dynamic>.from(json['content'] as Map),
            ),
    );

Map<String, dynamic> _$HermesSessionUpdateDtoToJson(
  _HermesSessionUpdateDto instance,
) => <String, dynamic>{
  'sessionUpdate': ?instance.sessionUpdate,
  '_meta': ?instance.meta?.toJson(),
  'content': ?instance.content?.toJson(),
};

_HermesUpdateMetaDto _$HermesUpdateMetaDtoFromJson(Map json) =>
    _HermesUpdateMetaDto(
      hermes: json['hermes'] == null
          ? null
          : HermesMetaDto.fromJson(
              Map<String, dynamic>.from(json['hermes'] as Map),
            ),
    );

Map<String, dynamic> _$HermesUpdateMetaDtoToJson(
  _HermesUpdateMetaDto instance,
) => <String, dynamic>{'hermes': ?instance.hermes?.toJson()};

_HermesMetaDto _$HermesMetaDtoFromJson(Map json) => _HermesMetaDto(
  compactionSummary: json['compactionSummary'] as bool?,
  sessionProvenance: json['sessionProvenance'] == null
      ? null
      : HermesSessionProvenanceDto.fromJson(
          Map<String, dynamic>.from(json['sessionProvenance'] as Map),
        ),
);

Map<String, dynamic> _$HermesMetaDtoToJson(_HermesMetaDto instance) =>
    <String, dynamic>{
      'compactionSummary': ?instance.compactionSummary,
      'sessionProvenance': ?instance.sessionProvenance?.toJson(),
    };

_HermesTextContentDto _$HermesTextContentDtoFromJson(Map json) =>
    _HermesTextContentDto(
      type: json['type'] as String?,
      text: json['text'] as String?,
    );

Map<String, dynamic> _$HermesTextContentDtoToJson(
  _HermesTextContentDto instance,
) => <String, dynamic>{'type': ?instance.type, 'text': ?instance.text};

_HermesSessionProvenanceDto _$HermesSessionProvenanceDtoFromJson(Map json) =>
    _HermesSessionProvenanceDto(reason: json['reason'] as String?);

Map<String, dynamic> _$HermesSessionProvenanceDtoToJson(
  _HermesSessionProvenanceDto instance,
) => <String, dynamic>{'reason': ?instance.reason};

_HermesToolUpdateDto _$HermesToolUpdateDtoFromJson(Map json) =>
    _HermesToolUpdateDto(
      title: json['title'] as String?,
      rawInput: (json['rawInput'] as Map?)?.map(
        (k, e) => MapEntry(k as String, e),
      ),
    );

Map<String, dynamic> _$HermesToolUpdateDtoToJson(
  _HermesToolUpdateDto instance,
) => <String, dynamic>{
  'title': ?instance.title,
  'rawInput': ?instance.rawInput,
};

_HermesToolCallInputDto _$HermesToolCallInputDtoFromJson(Map json) =>
    _HermesToolCallInputDto(
      name: json['name'] as String?,
      arguments: json['arguments'],
      calls: _callsFromJson(json['calls']),
    );

Map<String, dynamic> _$HermesToolCallInputDtoToJson(
  _HermesToolCallInputDto instance,
) => <String, dynamic>{
  'name': ?instance.name,
  'arguments': ?instance.arguments,
  'calls': ?instance.calls?.map((e) => e.toJson()).toList(),
};

_HermesToolCallEntryDto _$HermesToolCallEntryDtoFromJson(Map json) =>
    _HermesToolCallEntryDto(
      name: json['name'] as String?,
      arguments: json['arguments'],
    );

Map<String, dynamic> _$HermesToolCallEntryDtoToJson(
  _HermesToolCallEntryDto instance,
) => <String, dynamic>{
  'name': ?instance.name,
  'arguments': ?instance.arguments,
};
