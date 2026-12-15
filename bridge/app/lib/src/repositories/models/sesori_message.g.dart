// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriMessage _$SesoriMessageFromJson(Map json) => _SesoriMessage(
  id: json['id'] as String,
  direction: $enumDecode(_$SesoriMessageDirectionEnumMap, json['direction']),
  text: json['text'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
  sentAt: json['sentAt'] == null
      ? null
      : DateTime.parse(json['sentAt'] as String),
);

Map<String, dynamic> _$SesoriMessageToJson(_SesoriMessage instance) =>
    <String, dynamic>{
      'id': instance.id,
      'direction': _$SesoriMessageDirectionEnumMap[instance.direction]!,
      'text': instance.text,
      'createdAt': instance.createdAt.toIso8601String(),
      'sentAt': ?instance.sentAt?.toIso8601String(),
    };

const _$SesoriMessageDirectionEnumMap = {
  SesoriMessageDirection.toAgent: 'toAgent',
  SesoriMessageDirection.toSesori: 'toSesori',
};
