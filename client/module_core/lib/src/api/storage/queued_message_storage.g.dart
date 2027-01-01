// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'queued_message_storage.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StoredQueuedMessages _$StoredQueuedMessagesFromJson(Map json) =>
    _StoredQueuedMessages(
      sessions: (json['sessions'] as Map).map(
        (k, e) => MapEntry(
          k as String,
          (e as List<dynamic>)
              .map(
                (e) => StoredQueuedMessage.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList(),
        ),
      ),
    );

Map<String, dynamic> _$StoredQueuedMessagesToJson(
  _StoredQueuedMessages instance,
) => <String, dynamic>{
  'sessions': instance.sessions.map(
    (k, e) => MapEntry(k, e.map((e) => e.toJson()).toList()),
  ),
};

_StoredQueuedMessage _$StoredQueuedMessageFromJson(Map json) =>
    _StoredQueuedMessage(
      promptId: json['promptId'] as String,
      text: json['text'] as String,
      dictated: json['dictated'] as bool,
      command: json['command'] as String?,
      commandSource: $enumDecodeNullable(
        _$CommandSourceEnumMap,
        json['commandSource'],
      ),
      agent: json['agent'] as String?,
      agentModel: json['agentModel'] == null
          ? null
          : AgentModel.fromJson(
              Map<String, dynamic>.from(json['agentModel'] as Map),
            ),
      fastMode: json['fastMode'] as bool,
      attachmentCount: (json['attachmentCount'] as num).toInt(),
      queuedAt: (json['queuedAt'] as num).toInt(),
      firstSentAt: (json['firstSentAt'] as num?)?.toInt(),
      accepted: json['accepted'] as bool? ?? false,
      removalUnclear: json['removalUnclear'] as bool? ?? false,
    );

Map<String, dynamic> _$StoredQueuedMessageToJson(
  _StoredQueuedMessage instance,
) => <String, dynamic>{
  'promptId': instance.promptId,
  'text': instance.text,
  'dictated': instance.dictated,
  'command': ?instance.command,
  'commandSource': ?_$CommandSourceEnumMap[instance.commandSource],
  'agent': ?instance.agent,
  'agentModel': ?instance.agentModel?.toJson(),
  'fastMode': instance.fastMode,
  'attachmentCount': instance.attachmentCount,
  'queuedAt': instance.queuedAt,
  'firstSentAt': ?instance.firstSentAt,
  'accepted': instance.accepted,
  'removalUnclear': instance.removalUnclear,
};

const _$CommandSourceEnumMap = {
  CommandSource.command: 'command',
  CommandSource.mcp: 'mcp',
  CommandSource.skill: 'skill',
  CommandSource.unknown: 'unknown',
};
