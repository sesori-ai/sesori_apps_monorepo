// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'restart_impact.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RestartImpact _$RestartImpactFromJson(Map json) => _RestartImpact(
  commandCount: (json['commandCount'] as num).toInt(),
  commandNames: (json['commandNames'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  subAgentCount: (json['subAgentCount'] as num).toInt(),
  subAgentsResumable: json['subAgentsResumable'] as bool,
  requestCount: (json['requestCount'] as num).toInt(),
  secretCount: (json['secretCount'] as num).toInt(),
  scheduledJobCount: (json['scheduledJobCount'] as num).toInt(),
  scheduledJobNames: (json['scheduledJobNames'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  unseenPluginIds: (json['unseenPluginIds'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  agentTurnRunning: json['agentTurnRunning'] as bool,
  cutOffChatCount: (json['cutOffChatCount'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$RestartImpactToJson(_RestartImpact instance) =>
    <String, dynamic>{
      'commandCount': instance.commandCount,
      'commandNames': instance.commandNames,
      'subAgentCount': instance.subAgentCount,
      'subAgentsResumable': instance.subAgentsResumable,
      'requestCount': instance.requestCount,
      'secretCount': instance.secretCount,
      'scheduledJobCount': instance.scheduledJobCount,
      'scheduledJobNames': instance.scheduledJobNames,
      'unseenPluginIds': instance.unseenPluginIds,
      'agentTurnRunning': instance.agentTurnRunning,
      'cutOffChatCount': instance.cutOffChatCount,
    };
