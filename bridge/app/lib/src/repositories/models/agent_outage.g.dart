// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'agent_outage.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AgentOutageUsedUp _$AgentOutageUsedUpFromJson(Map json) => AgentOutageUsedUp(
  resetAt: json['resetAt'] == null
      ? null
      : DateTime.parse(json['resetAt'] as String),
  limitedModel: json['limitedModel'] as String?,
  $type: json['runtimeType'] as String?,
);

Map<String, dynamic> _$AgentOutageUsedUpToJson(AgentOutageUsedUp instance) =>
    <String, dynamic>{
      'resetAt': ?instance.resetAt?.toIso8601String(),
      'limitedModel': ?instance.limitedModel,
      'runtimeType': instance.$type,
    };

AgentOutageFailed _$AgentOutageFailedFromJson(Map json) =>
    AgentOutageFailed($type: json['runtimeType'] as String?);

Map<String, dynamic> _$AgentOutageFailedToJson(AgentOutageFailed instance) =>
    <String, dynamic>{'runtimeType': instance.$type};
