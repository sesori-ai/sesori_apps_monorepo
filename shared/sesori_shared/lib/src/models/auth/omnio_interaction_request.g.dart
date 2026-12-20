// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'omnio_interaction_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OmnioInteractionRequest _$OmnioInteractionRequestFromJson(Map json) =>
    _OmnioInteractionRequest(
      primer: (json['primer'] as List<dynamic>)
          .map(
            (e) => OmnioPrimerMessage.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );

Map<String, dynamic> _$OmnioInteractionRequestToJson(
  _OmnioInteractionRequest instance,
) => <String, dynamic>{
  'primer': instance.primer.map((e) => e.toJson()).toList(),
};

_OmnioPrimerMessage _$OmnioPrimerMessageFromJson(Map json) =>
    _OmnioPrimerMessage(
      role: $enumDecode(_$OmnioPrimerRoleEnumMap, json['role']),
      text: json['text'] as String,
    );

Map<String, dynamic> _$OmnioPrimerMessageToJson(_OmnioPrimerMessage instance) =>
    <String, dynamic>{
      'role': _$OmnioPrimerRoleEnumMap[instance.role]!,
      'text': instance.text,
    };

const _$OmnioPrimerRoleEnumMap = {
  OmnioPrimerRole.user: 'user',
  OmnioPrimerRole.assistant: 'assistant',
};
