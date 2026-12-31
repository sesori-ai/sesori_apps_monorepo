// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_search.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SessionSearchRequest {

 String get sessionId; String get query;/// Null searches the messages of both. A bridge refuses an author it
/// doesn't know.
@JsonKey(unknownEnumValue: SessionSearchAuthor.unknown) SessionSearchAuthor? get author; int get limit;/// A page's `nextCursor`, or null for the newest matches.
 int? get before;

  /// Serializes this SessionSearchRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionSearchRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionSearchRequest&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.query, _this.query) || other.query == _this.query)&&(identical(other.author, _this.author) || other.author == _this.author)&&(identical(other.limit, _this.limit) || other.limit == _this.limit)&&(identical(other.before, _this.before) || other.before == _this.before));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionSearchRequest;
  return Object.hash(runtimeType,_this.sessionId,_this.query,_this.author,_this.limit,_this.before);
}



}





/// @nodoc
@JsonSerializable()

class _SessionSearchRequest implements SessionSearchRequest {
  const _SessionSearchRequest({required this.sessionId, required this.query, @JsonKey(unknownEnumValue: SessionSearchAuthor.unknown) required this.author, required this.limit, required this.before});
  factory _SessionSearchRequest.fromJson(Map<String, dynamic> json) => _$SessionSearchRequestFromJson(json);

@override final  String sessionId;
@override final  String query;
/// Null searches the messages of both. A bridge refuses an author it
/// doesn't know.
@override@JsonKey(unknownEnumValue: SessionSearchAuthor.unknown) final  SessionSearchAuthor? author;
@override final  int limit;
/// A page's `nextCursor`, or null for the newest matches.
@override final  int? before;


@override
Map<String, dynamic> toJson() {
  return _$SessionSearchRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionSearchRequest&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.query, query) || other.query == query)&&(identical(other.author, author) || other.author == author)&&(identical(other.limit, limit) || other.limit == limit)&&(identical(other.before, before) || other.before == before));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,query,author,limit,before);
}



}




SessionSearchResponse _$SessionSearchResponseFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'results':
          return SessionSearchResults.fromJson(
            json
          );
                case 'notIndexed':
          return SessionSearchNotIndexed.fromJson(
            json
          );
        
          default:
            return SessionSearchUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SessionSearchResponse {



  /// Serializes this SessionSearchResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionSearchResponse);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;



}





/// @nodoc
@JsonSerializable()

class SessionSearchResults implements SessionSearchResponse {
  const SessionSearchResults({required  List<SessionSearchMatch> matches, required this.nextCursor, required this.total,  String? $type}): _matches = matches,$type = $type ?? 'results';
  factory SessionSearchResults.fromJson(Map<String, dynamic> json) => _$SessionSearchResultsFromJson(json);

/// Newest first, one per message.
 final  List<SessionSearchMatch> _matches;
/// Newest first, one per message.
 List<SessionSearchMatch> get matches {
  if (_matches is EqualUnmodifiableListView) return _matches;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_matches);
}

/// Null when no older match exists.
 final  int? nextCursor;
/// How many messages of the whole chat match.
 final  int total;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SessionSearchResultsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionSearchResults&&const DeepCollectionEquality().equals(other.matches, _matches)&&(identical(other.nextCursor, nextCursor) || other.nextCursor == nextCursor)&&(identical(other.total, total) || other.total == total));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_matches),nextCursor,total);
}



}




/// @nodoc
@JsonSerializable()

class SessionSearchNotIndexed implements SessionSearchResponse {
  const SessionSearchNotIndexed({ String? $type}): $type = $type ?? 'notIndexed';
  factory SessionSearchNotIndexed.fromJson(Map<String, dynamic> json) => _$SessionSearchNotIndexedFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SessionSearchNotIndexedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionSearchNotIndexed);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;



}




/// @nodoc
@JsonSerializable()

class SessionSearchUnknown implements SessionSearchResponse {
  const SessionSearchUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory SessionSearchUnknown.fromJson(Map<String, dynamic> json) => _$SessionSearchUnknownFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SessionSearchUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionSearchUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;



}





/// @nodoc
mixin _$SessionSearchMatch {

 String get messageId; int get seq; int? get createdAt;@JsonKey(unknownEnumValue: SessionSearchAuthor.unknown) SessionSearchAuthor get author; SessionPromptExcerpt get excerpt;

  /// Serializes this SessionSearchMatch to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionSearchMatch;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionSearchMatch&&(identical(other.messageId, _this.messageId) || other.messageId == _this.messageId)&&(identical(other.seq, _this.seq) || other.seq == _this.seq)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.author, _this.author) || other.author == _this.author)&&(identical(other.excerpt, _this.excerpt) || other.excerpt == _this.excerpt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionSearchMatch;
  return Object.hash(runtimeType,_this.messageId,_this.seq,_this.createdAt,_this.author,_this.excerpt);
}



}





/// @nodoc
@JsonSerializable()

class _SessionSearchMatch implements SessionSearchMatch {
  const _SessionSearchMatch({required this.messageId, required this.seq, required this.createdAt, @JsonKey(unknownEnumValue: SessionSearchAuthor.unknown) required this.author, required this.excerpt});
  factory _SessionSearchMatch.fromJson(Map<String, dynamic> json) => _$SessionSearchMatchFromJson(json);

@override final  String messageId;
@override final  int seq;
@override final  int? createdAt;
@override@JsonKey(unknownEnumValue: SessionSearchAuthor.unknown) final  SessionSearchAuthor author;
@override final  SessionPromptExcerpt excerpt;


@override
Map<String, dynamic> toJson() {
  return _$SessionSearchMatchToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionSearchMatch&&(identical(other.messageId, messageId) || other.messageId == messageId)&&(identical(other.seq, seq) || other.seq == seq)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.author, author) || other.author == author)&&(identical(other.excerpt, excerpt) || other.excerpt == excerpt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,messageId,seq,createdAt,author,excerpt);
}



}




// dart format on
