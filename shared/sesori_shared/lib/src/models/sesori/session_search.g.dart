// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_search.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SessionSearchRequest _$SessionSearchRequestFromJson(Map json) =>
    _SessionSearchRequest(
      sessionId: json['sessionId'] as String,
      query: json['query'] as String,
      author: $enumDecodeNullable(
        _$SessionSearchAuthorEnumMap,
        json['author'],
        unknownValue: SessionSearchAuthor.unknown,
      ),
      limit: (json['limit'] as num).toInt(),
      before: (json['before'] as num?)?.toInt(),
    );

Map<String, dynamic> _$SessionSearchRequestToJson(
  _SessionSearchRequest instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'query': instance.query,
  'author': ?_$SessionSearchAuthorEnumMap[instance.author],
  'limit': instance.limit,
  'before': ?instance.before,
};

const _$SessionSearchAuthorEnumMap = {
  SessionSearchAuthor.user: 'user',
  SessionSearchAuthor.sesori: 'sesori',
  SessionSearchAuthor.unknown: 'unknown',
};

SessionSearchResults _$SessionSearchResultsFromJson(Map json) =>
    SessionSearchResults(
      matches: (json['matches'] as List<dynamic>)
          .map(
            (e) => SessionSearchMatch.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
      nextCursor: (json['nextCursor'] as num?)?.toInt(),
      total: (json['total'] as num).toInt(),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SessionSearchResultsToJson(
  SessionSearchResults instance,
) => <String, dynamic>{
  'matches': instance.matches.map((e) => e.toJson()).toList(),
  'nextCursor': ?instance.nextCursor,
  'total': instance.total,
  'kind': instance.$type,
};

SessionSearchNotIndexed _$SessionSearchNotIndexedFromJson(Map json) =>
    SessionSearchNotIndexed($type: json['kind'] as String?);

Map<String, dynamic> _$SessionSearchNotIndexedToJson(
  SessionSearchNotIndexed instance,
) => <String, dynamic>{'kind': instance.$type};

SessionSearchUnknown _$SessionSearchUnknownFromJson(Map json) =>
    SessionSearchUnknown($type: json['kind'] as String?);

Map<String, dynamic> _$SessionSearchUnknownToJson(
  SessionSearchUnknown instance,
) => <String, dynamic>{'kind': instance.$type};

_SessionSearchMatch _$SessionSearchMatchFromJson(Map json) =>
    _SessionSearchMatch(
      messageId: json['messageId'] as String,
      seq: (json['seq'] as num).toInt(),
      createdAt: (json['createdAt'] as num?)?.toInt(),
      author: $enumDecode(
        _$SessionSearchAuthorEnumMap,
        json['author'],
        unknownValue: SessionSearchAuthor.unknown,
      ),
      excerpt: SessionPromptExcerpt.fromJson(
        Map<String, dynamic>.from(json['excerpt'] as Map),
      ),
    );

Map<String, dynamic> _$SessionSearchMatchToJson(_SessionSearchMatch instance) =>
    <String, dynamic>{
      'messageId': instance.messageId,
      'seq': instance.seq,
      'createdAt': ?instance.createdAt,
      'author': _$SessionSearchAuthorEnumMap[instance.author]!,
      'excerpt': instance.excerpt.toJson(),
    };
