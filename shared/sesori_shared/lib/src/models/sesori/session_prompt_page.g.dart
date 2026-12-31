// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_prompt_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SessionPromptPageRequest _$SessionPromptPageRequestFromJson(Map json) =>
    _SessionPromptPageRequest(
      sessionId: json['sessionId'] as String,
      limit: (json['limit'] as num).toInt(),
      position: SessionPromptPagePosition.fromJson(
        Map<String, dynamic>.from(json['position'] as Map),
      ),
    );

Map<String, dynamic> _$SessionPromptPageRequestToJson(
  _SessionPromptPageRequest instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'limit': instance.limit,
  'position': instance.position.toJson(),
};

SessionPromptPageNewest _$SessionPromptPageNewestFromJson(Map json) =>
    SessionPromptPageNewest($type: json['kind'] as String?);

Map<String, dynamic> _$SessionPromptPageNewestToJson(
  SessionPromptPageNewest instance,
) => <String, dynamic>{'kind': instance.$type};

SessionPromptPageBefore _$SessionPromptPageBeforeFromJson(Map json) =>
    SessionPromptPageBefore(
      seq: (json['seq'] as num).toInt(),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SessionPromptPageBeforeToJson(
  SessionPromptPageBefore instance,
) => <String, dynamic>{'seq': instance.seq, 'kind': instance.$type};

SessionPromptPageAfter _$SessionPromptPageAfterFromJson(Map json) =>
    SessionPromptPageAfter(
      seq: (json['seq'] as num).toInt(),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SessionPromptPageAfterToJson(
  SessionPromptPageAfter instance,
) => <String, dynamic>{'seq': instance.seq, 'kind': instance.$type};

SessionPromptPageDate _$SessionPromptPageDateFromJson(Map json) =>
    SessionPromptPageDate(
      at: (json['at'] as num).toInt(),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SessionPromptPageDateToJson(
  SessionPromptPageDate instance,
) => <String, dynamic>{'at': instance.at, 'kind': instance.$type};

_SessionPromptPageResponse _$SessionPromptPageResponseFromJson(Map json) =>
    _SessionPromptPageResponse(
      entries: (json['entries'] as List<dynamic>)
          .map(
            (e) => SessionPromptIndexEntry.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
      olderCursor: (json['olderCursor'] as num?)?.toInt(),
      newerCursor: (json['newerCursor'] as num?)?.toInt(),
      total: (json['total'] as num).toInt(),
    );

Map<String, dynamic> _$SessionPromptPageResponseToJson(
  _SessionPromptPageResponse instance,
) => <String, dynamic>{
  'entries': instance.entries.map((e) => e.toJson()).toList(),
  'olderCursor': ?instance.olderCursor,
  'newerCursor': ?instance.newerCursor,
  'total': instance.total,
};
