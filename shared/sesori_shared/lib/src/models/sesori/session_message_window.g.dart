// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_message_window.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SessionMessageWindowRequest _$SessionMessageWindowRequestFromJson(Map json) =>
    _SessionMessageWindowRequest(
      sessionId: json['sessionId'] as String,
      limit: (json['limit'] as num).toInt(),
      position: SessionMessageWindowPosition.fromJson(
        Map<String, dynamic>.from(json['position'] as Map),
      ),
      attachmentDelivery: $enumDecode(
        _$MessageAttachmentDeliveryEnumMap,
        json['attachmentDelivery'],
      ),
      toolOutputDelivery: $enumDecode(
        _$ToolOutputDeliveryEnumMap,
        json['toolOutputDelivery'],
      ),
    );

Map<String, dynamic> _$SessionMessageWindowRequestToJson(
  _SessionMessageWindowRequest instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'limit': instance.limit,
  'position': instance.position.toJson(),
  'attachmentDelivery':
      _$MessageAttachmentDeliveryEnumMap[instance.attachmentDelivery]!,
  'toolOutputDelivery':
      _$ToolOutputDeliveryEnumMap[instance.toolOutputDelivery]!,
};

const _$MessageAttachmentDeliveryEnumMap = {
  MessageAttachmentDelivery.inline: 'inline',
  MessageAttachmentDelivery.storedReference: 'storedReference',
};

const _$ToolOutputDeliveryEnumMap = {
  ToolOutputDelivery.inline: 'inline',
  ToolOutputDelivery.onExpand: 'onExpand',
};

SessionMessageWindowAround _$SessionMessageWindowAroundFromJson(Map json) =>
    SessionMessageWindowAround(
      seq: (json['seq'] as num).toInt(),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SessionMessageWindowAroundToJson(
  SessionMessageWindowAround instance,
) => <String, dynamic>{'seq': instance.seq, 'kind': instance.$type};

SessionMessageWindowAfter _$SessionMessageWindowAfterFromJson(Map json) =>
    SessionMessageWindowAfter(
      seq: (json['seq'] as num).toInt(),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SessionMessageWindowAfterToJson(
  SessionMessageWindowAfter instance,
) => <String, dynamic>{'seq': instance.seq, 'kind': instance.$type};

_SessionMessageWindowResponse _$SessionMessageWindowResponseFromJson(
  Map json,
) => _SessionMessageWindowResponse(
  messages: (json['messages'] as List<dynamic>)
      .map(
        (e) => MessageWithParts.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  olderCursor: (json['olderCursor'] as num?)?.toInt(),
  newerCursor: (json['newerCursor'] as num?)?.toInt(),
  userMessagesBefore: (json['userMessagesBefore'] as num).toInt(),
  promptBefore: SessionPromptBefore.fromJson(
    Map<String, dynamic>.from(json['promptBefore'] as Map),
  ),
);

Map<String, dynamic> _$SessionMessageWindowResponseToJson(
  _SessionMessageWindowResponse instance,
) => <String, dynamic>{
  'messages': instance.messages.map((e) => e.toJson()).toList(),
  'olderCursor': ?instance.olderCursor,
  'newerCursor': ?instance.newerCursor,
  'userMessagesBefore': instance.userMessagesBefore,
  'promptBefore': instance.promptBefore.toJson(),
};
