// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plugin_active_session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$PluginActiveSessionToJson(
  _PluginActiveSession instance,
) => <String, dynamic>{
  'id': instance.id,
  'mainAgentRunning': instance.mainAgentRunning,
  'awaitingInput': instance.awaitingInput,
  'isRetrying': instance.isRetrying,
  'childSessionIds': instance.childSessionIds,
  'backgroundCommands': instance.backgroundCommands
      .map((e) => e.toJson())
      .toList(),
};

Map<String, dynamic> _$PluginBackgroundCommandToJson(
  _PluginBackgroundCommand instance,
) => <String, dynamic>{
  'id': instance.id,
  'command': ?instance.command,
  'startedAt': ?instance.startedAt?.toIso8601String(),
  'stoppable': instance.stoppable,
};
