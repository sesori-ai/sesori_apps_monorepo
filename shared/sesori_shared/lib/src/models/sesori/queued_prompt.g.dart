// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'queued_prompt.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_QueuedSessionPrompt _$QueuedSessionPromptFromJson(Map json) =>
    _QueuedSessionPrompt(
      id: json['id'] as String,
      dispatchState:
          $enumDecodeNullable(
            _$QueuedPromptDispatchStateEnumMap,
            json['dispatchState'],
            unknownValue: QueuedPromptDispatchState.unknown,
          ) ??
          QueuedPromptDispatchState.unknown,
      text: json['text'] as String?,
      command: json['command'] as String?,
      commandSource: $enumDecodeNullable(
        _$CommandSourceEnumMap,
        json['commandSource'],
        unknownValue: CommandSource.unknown,
      ),
      handoff: json['handoff'] == null
          ? null
          : MessageHandoff.fromJson(
              Map<String, dynamic>.from(json['handoff'] as Map),
            ),
      attachmentCount: (json['attachmentCount'] as num?)?.toInt() ?? 0,
      createdAt: (json['createdAt'] as num).toInt(),
    );

Map<String, dynamic> _$QueuedSessionPromptToJson(
  _QueuedSessionPrompt instance,
) => <String, dynamic>{
  'id': instance.id,
  'dispatchState': _$QueuedPromptDispatchStateEnumMap[instance.dispatchState]!,
  'text': ?instance.text,
  'command': ?instance.command,
  'commandSource': ?_$CommandSourceEnumMap[instance.commandSource],
  'handoff': ?instance.handoff?.toJson(),
  'attachmentCount': instance.attachmentCount,
  'createdAt': instance.createdAt,
};

const _$QueuedPromptDispatchStateEnumMap = {
  QueuedPromptDispatchState.unknown: 'unknown',
  QueuedPromptDispatchState.queued: 'queued',
  QueuedPromptDispatchState.dispatched: 'dispatched',
  QueuedPromptDispatchState.notSent: 'notSent',
  QueuedPromptDispatchState.maybeSent: 'maybeSent',
};

const _$CommandSourceEnumMap = {
  CommandSource.command: 'command',
  CommandSource.mcp: 'mcp',
  CommandSource.skill: 'skill',
  CommandSource.unknown: 'unknown',
};

_QueuedPromptResponse _$QueuedPromptResponseFromJson(Map json) =>
    _QueuedPromptResponse(
      data: (json['data'] as List<dynamic>)
          .map(
            (e) => QueuedSessionPrompt.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );

Map<String, dynamic> _$QueuedPromptResponseToJson(
  _QueuedPromptResponse instance,
) => <String, dynamic>{'data': instance.data.map((e) => e.toJson()).toList()};

_CancelQueuedPromptRequest _$CancelQueuedPromptRequestFromJson(Map json) =>
    _CancelQueuedPromptRequest(
      sessionId: json['sessionId'] as String,
      promptId: json['promptId'] as String,
    );

Map<String, dynamic> _$CancelQueuedPromptRequestToJson(
  _CancelQueuedPromptRequest instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'promptId': instance.promptId,
};

_RetryQueuedPromptRequest _$RetryQueuedPromptRequestFromJson(Map json) =>
    _RetryQueuedPromptRequest(
      sessionId: json['sessionId'] as String,
      promptId: json['promptId'] as String,
    );

Map<String, dynamic> _$RetryQueuedPromptRequestToJson(
  _RetryQueuedPromptRequest instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'promptId': instance.promptId,
};
