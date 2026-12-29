// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'agent_outage.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AgentOutageUsedUp _$AgentOutageUsedUpFromJson(Map json) => AgentOutageUsedUp(
  pluginId: json['pluginId'] as String,
  accountId: json['accountId'] as String?,
  resetAt: json['resetAt'] == null
      ? null
      : DateTime.parse(json['resetAt'] as String),
  told: json['told'] as bool,
  $type: json['runtimeType'] as String?,
);

Map<String, dynamic> _$AgentOutageUsedUpToJson(AgentOutageUsedUp instance) =>
    <String, dynamic>{
      'pluginId': instance.pluginId,
      'accountId': ?instance.accountId,
      'resetAt': ?instance.resetAt?.toIso8601String(),
      'told': instance.told,
      'runtimeType': instance.$type,
    };

AgentOutageFailed _$AgentOutageFailedFromJson(Map json) => AgentOutageFailed(
  pluginId: json['pluginId'] as String,
  accountId: json['accountId'] as String?,
  told: json['told'] as bool,
  $type: json['runtimeType'] as String?,
);

Map<String, dynamic> _$AgentOutageFailedToJson(AgentOutageFailed instance) =>
    <String, dynamic>{
      'pluginId': instance.pluginId,
      'accountId': ?instance.accountId,
      'told': instance.told,
      'runtimeType': instance.$type,
    };
