// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message_with_parts.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_MessageWithPartsResponse _$MessageWithPartsResponseFromJson(Map json) =>
    _MessageWithPartsResponse(
      messages: (json['messages'] as List<dynamic>)
          .map(
            (e) =>
                MessageWithParts.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      nextCursor: (json['nextCursor'] as num?)?.toInt(),
      replayedPromptDefaults: json['replayedPromptDefaults'] == null
          ? null
          : SessionPromptDefaults.fromJson(
              Map<String, dynamic>.from(json['replayedPromptDefaults'] as Map),
            ),
      awaitingHarnessSync: json['awaitingHarnessSync'] as bool? ?? false,
      userMessagesBefore: (json['userMessagesBefore'] as num?)?.toInt(),
      promptBefore: json['promptBefore'] == null
          ? null
          : SessionPromptBefore.fromJson(
              Map<String, dynamic>.from(json['promptBefore'] as Map),
            ),
      cannotContinueMessage: json['cannotContinueMessage'] as String?,
    );

Map<String, dynamic> _$MessageWithPartsResponseToJson(
  _MessageWithPartsResponse instance,
) => <String, dynamic>{
  'messages': instance.messages.map((e) => e.toJson()).toList(),
  'nextCursor': ?instance.nextCursor,
  'replayedPromptDefaults': ?instance.replayedPromptDefaults?.toJson(),
  'awaitingHarnessSync': instance.awaitingHarnessSync,
  'userMessagesBefore': ?instance.userMessagesBefore,
  'promptBefore': ?instance.promptBefore?.toJson(),
  'cannotContinueMessage': ?instance.cannotContinueMessage,
};

_MessageWithParts _$MessageWithPartsFromJson(Map json) => _MessageWithParts(
  info: Message.fromJson(Map<String, dynamic>.from(json['info'] as Map)),
  parts: (json['parts'] as List<dynamic>)
      .map((e) => MessagePart.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
);

Map<String, dynamic> _$MessageWithPartsToJson(_MessageWithParts instance) =>
    <String, dynamic>{
      'info': instance.info.toJson(),
      'parts': instance.parts.map((e) => e.toJson()).toList(),
    };
