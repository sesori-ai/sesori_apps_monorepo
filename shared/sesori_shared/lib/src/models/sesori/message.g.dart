// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessageUser _$MessageUserFromJson(Map json) => MessageUser(
  id: json['id'] as String,
  sessionID: json['sessionID'] as String,
  agent: json['agent'] as String?,
  time: json['time'] == null
      ? null
      : MessageTime.fromJson(Map<String, dynamic>.from(json['time'] as Map)),
  promptId: json['promptId'] as String?,
  invocation: json['invocation'] == null
      ? null
      : CommandInvocation.fromJson(
          Map<String, dynamic>.from(json['invocation'] as Map),
        ),
  handoff: json['handoff'] == null
      ? null
      : MessageHandoff.fromJson(
          Map<String, dynamic>.from(json['handoff'] as Map),
        ),
  $type: json['role'] as String?,
);

Map<String, dynamic> _$MessageUserToJson(MessageUser instance) =>
    <String, dynamic>{
      'permissionRefused': ?instance.permissionRefused,
      'id': instance.id,
      'sessionID': instance.sessionID,
      'agent': ?instance.agent,
      'time': ?instance.time?.toJson(),
      'promptId': ?instance.promptId,
      'invocation': ?instance.invocation?.toJson(),
      'handoff': ?instance.handoff?.toJson(),
      'role': instance.$type,
    };

MessageAssistant _$MessageAssistantFromJson(Map json) => MessageAssistant(
  id: json['id'] as String,
  sessionID: json['sessionID'] as String,
  agent: json['agent'] as String?,
  modelID: json['modelID'] as String?,
  providerID: json['providerID'] as String?,
  sender:
      $enumDecodeNullable(
        _$MessageSenderEnumMap,
        json['sender'],
        unknownValue: MessageSender.unknown,
      ) ??
      MessageSender.agent,
  time: json['time'] == null
      ? null
      : MessageTime.fromJson(Map<String, dynamic>.from(json['time'] as Map)),
  notice: json['notice'] == null
      ? null
      : SesoriNotice.fromJson(Map<String, dynamic>.from(json['notice'] as Map)),
  $type: json['role'] as String?,
);

Map<String, dynamic> _$MessageAssistantToJson(MessageAssistant instance) =>
    <String, dynamic>{
      'permissionRefused': ?instance.permissionRefused,
      'id': instance.id,
      'sessionID': instance.sessionID,
      'agent': ?instance.agent,
      'modelID': ?instance.modelID,
      'providerID': ?instance.providerID,
      'sender': _$MessageSenderEnumMap[instance.sender]!,
      'time': ?instance.time?.toJson(),
      'notice': ?instance.notice?.toJson(),
      'role': instance.$type,
    };

const _$MessageSenderEnumMap = {
  MessageSender.agent: 'agent',
  MessageSender.system: 'system',
  MessageSender.sesori: 'sesori',
  MessageSender.unknown: 'unknown',
};

MessageError _$MessageErrorFromJson(Map json) => MessageError(
  id: json['id'] as String,
  sessionID: json['sessionID'] as String,
  agent: json['agent'] as String?,
  modelID: json['modelID'] as String?,
  providerID: json['providerID'] as String?,
  errorName: json['errorName'] as String,
  errorMessage: json['errorMessage'] as String,
  kind:
      $enumDecodeNullable(
        _$MessageErrorKindEnumMap,
        _readErrorKind(json, 'kind'),
        unknownValue: MessageErrorKind.failure,
      ) ??
      MessageErrorKind.failure,
  time: json['time'] == null
      ? null
      : MessageTime.fromJson(Map<String, dynamic>.from(json['time'] as Map)),
  $type: json['role'] as String?,
);

Map<String, dynamic> _$MessageErrorToJson(MessageError instance) =>
    <String, dynamic>{
      'permissionRefused': ?instance.permissionRefused,
      'id': instance.id,
      'sessionID': instance.sessionID,
      'agent': ?instance.agent,
      'modelID': ?instance.modelID,
      'providerID': ?instance.providerID,
      'errorName': instance.errorName,
      'errorMessage': instance.errorMessage,
      'kind': _errorKindToJson(instance.kind),
      'time': ?instance.time?.toJson(),
      'role': instance.$type,
    };

const _$MessageErrorKindEnumMap = {
  MessageErrorKind.failure: 'failure',
  MessageErrorKind.stopped: 'stopped',
  MessageErrorKind.permissionRefused: 'permissionRefused',
};

_MessageTime _$MessageTimeFromJson(Map json) => _MessageTime(
  created: (json['created'] as num).toInt(),
  completed: (json['completed'] as num?)?.toInt(),
);

Map<String, dynamic> _$MessageTimeToJson(_MessageTime instance) =>
    <String, dynamic>{
      'created': instance.created,
      'completed': ?instance.completed,
    };
