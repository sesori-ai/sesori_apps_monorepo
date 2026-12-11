// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_agent_messages.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriAgentMessageList _$SesoriAgentMessageListFromJson(Map json) =>
    _SesoriAgentMessageList(
      messages: (json['messages'] as List<dynamic>)
          .map(
            (e) => SesoriAgentMessage.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );

Map<String, dynamic> _$SesoriAgentMessageListToJson(
  _SesoriAgentMessageList instance,
) => <String, dynamic>{
  'messages': instance.messages.map((e) => e.toJson()).toList(),
};

_SesoriAgentMessage _$SesoriAgentMessageFromJson(Map json) =>
    _SesoriAgentMessage(
      id: json['id'] as String,
      direction: $enumDecode(
        _$SesoriMessageDirectionEnumMap,
        json['direction'],
      ),
      text: json['text'] as String,
      createdAt: (json['createdAt'] as num).toInt(),
      sentAt: (json['sentAt'] as num?)?.toInt(),
    );

Map<String, dynamic> _$SesoriAgentMessageToJson(_SesoriAgentMessage instance) =>
    <String, dynamic>{
      'id': instance.id,
      'direction': _$SesoriMessageDirectionEnumMap[instance.direction]!,
      'text': instance.text,
      'createdAt': instance.createdAt,
      'sentAt': ?instance.sentAt,
    };

const _$SesoriMessageDirectionEnumMap = {
  SesoriMessageDirection.toAgent: 'toAgent',
  SesoriMessageDirection.toSesori: 'toSesori',
};
