// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_prompt_index.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SessionPromptIndexResponse _$SessionPromptIndexResponseFromJson(Map json) =>
    _SessionPromptIndexResponse(
      entries: (json['entries'] as List<dynamic>)
          .map(
            (e) => SessionPromptIndexEntry.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );

Map<String, dynamic> _$SessionPromptIndexResponseToJson(
  _SessionPromptIndexResponse instance,
) => <String, dynamic>{
  'entries': instance.entries.map((e) => e.toJson()).toList(),
};

SessionPromptBeforeNone _$SessionPromptBeforeNoneFromJson(Map json) =>
    SessionPromptBeforeNone($type: json['kind'] as String?);

Map<String, dynamic> _$SessionPromptBeforeNoneToJson(
  SessionPromptBeforeNone instance,
) => <String, dynamic>{'kind': instance.$type};

SessionPromptBeforePage _$SessionPromptBeforePageFromJson(Map json) =>
    SessionPromptBeforePage(
      messageId: json['messageId'] as String,
      seq: (json['seq'] as num).toInt(),
      number: (json['number'] as num).toInt(),
      createdAt: (json['createdAt'] as num?)?.toInt(),
      preview: json['preview'] as String?,
      invocation: json['invocation'] == null
          ? null
          : CommandInvocation.fromJson(
              Map<String, dynamic>.from(json['invocation'] as Map),
            ),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SessionPromptBeforePageToJson(
  SessionPromptBeforePage instance,
) => <String, dynamic>{
  'messageId': instance.messageId,
  'seq': instance.seq,
  'number': instance.number,
  'createdAt': ?instance.createdAt,
  'preview': ?instance.preview,
  'invocation': ?instance.invocation?.toJson(),
  'kind': instance.$type,
};

SessionPromptIndexOpener _$SessionPromptIndexOpenerFromJson(Map json) =>
    SessionPromptIndexOpener(
      messageId: json['messageId'] as String,
      seq: (json['seq'] as num).toInt(),
      number: (json['number'] as num).toInt(),
      createdAt: (json['createdAt'] as num?)?.toInt(),
      preview: json['preview'] as String?,
      invocation: json['invocation'] == null
          ? null
          : CommandInvocation.fromJson(
              Map<String, dynamic>.from(json['invocation'] as Map),
            ),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SessionPromptIndexOpenerToJson(
  SessionPromptIndexOpener instance,
) => <String, dynamic>{
  'messageId': instance.messageId,
  'seq': instance.seq,
  'number': instance.number,
  'createdAt': ?instance.createdAt,
  'preview': ?instance.preview,
  'invocation': ?instance.invocation?.toJson(),
  'kind': instance.$type,
};

SessionPromptIndexFollowUp _$SessionPromptIndexFollowUpFromJson(Map json) =>
    SessionPromptIndexFollowUp(
      messageId: json['messageId'] as String,
      seq: (json['seq'] as num).toInt(),
      number: (json['number'] as num).toInt(),
      createdAt: (json['createdAt'] as num?)?.toInt(),
      preview: json['preview'] as String?,
      invocation: json['invocation'] == null
          ? null
          : CommandInvocation.fromJson(
              Map<String, dynamic>.from(json['invocation'] as Map),
            ),
      openerMessageId: json['openerMessageId'] as String,
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SessionPromptIndexFollowUpToJson(
  SessionPromptIndexFollowUp instance,
) => <String, dynamic>{
  'messageId': instance.messageId,
  'seq': instance.seq,
  'number': instance.number,
  'createdAt': ?instance.createdAt,
  'preview': ?instance.preview,
  'invocation': ?instance.invocation?.toJson(),
  'openerMessageId': instance.openerMessageId,
  'kind': instance.$type,
};
