// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_session_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CreateSessionRequest _$CreateSessionRequestFromJson(Map json) =>
    _CreateSessionRequest(
      projectId: json['projectId'] as String,
      pluginId: json['pluginId'] as String? ?? legacyMissingPluginId,
      parts: (json['parts'] as List<dynamic>)
          .map((e) => PromptPart.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      agent: json['agent'] as String?,
      model: json['model'] == null
          ? null
          : PromptModel.fromJson(
              Map<String, dynamic>.from(json['model'] as Map),
            ),
      command: json['command'] as String?,
      commandSource: $enumDecodeNullable(
        _$CommandSourceEnumMap,
        json['commandSource'],
        unknownValue: CommandSource.unknown,
      ),
      variant: json['variant'] == null
          ? null
          : SessionVariant.fromJson(
              Map<String, dynamic>.from(json['variant'] as Map),
            ),
      fastMode: json['fastMode'] as bool? ?? false,
      dedicatedWorktree: json['dedicatedWorktree'] as bool,
      accountId: json['accountId'] as String?,
    );

Map<String, dynamic> _$CreateSessionRequestToJson(
  _CreateSessionRequest instance,
) => <String, dynamic>{
  'projectId': instance.projectId,
  'pluginId': instance.pluginId,
  'parts': instance.parts.map((e) => e.toJson()).toList(),
  'agent': ?instance.agent,
  'model': ?instance.model?.toJson(),
  'command': ?instance.command,
  'commandSource': ?_$CommandSourceEnumMap[instance.commandSource],
  'variant': ?instance.variant?.toJson(),
  'fastMode': instance.fastMode,
  'dedicatedWorktree': instance.dedicatedWorktree,
  'accountId': ?instance.accountId,
};

const _$CommandSourceEnumMap = {
  CommandSource.command: 'command',
  CommandSource.mcp: 'mcp',
  CommandSource.skill: 'skill',
  CommandSource.unknown: 'unknown',
};
