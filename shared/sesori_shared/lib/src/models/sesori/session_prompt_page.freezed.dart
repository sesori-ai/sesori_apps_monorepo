// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_prompt_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SessionPromptPageRequest {

 String get sessionId; int get limit; SessionPromptPagePosition get position;

  /// Serializes this SessionPromptPageRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionPromptPageRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionPromptPageRequest&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.limit, _this.limit) || other.limit == _this.limit)&&(identical(other.position, _this.position) || other.position == _this.position));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionPromptPageRequest;
  return Object.hash(runtimeType,_this.sessionId,_this.limit,_this.position);
}

@override
String toString() {
  final _this = this as SessionPromptPageRequest;
  return 'SessionPromptPageRequest(sessionId: ${_this.sessionId}, limit: ${_this.limit}, position: ${_this.position})';
}


}





/// @nodoc
@JsonSerializable()

class _SessionPromptPageRequest implements SessionPromptPageRequest {
  const _SessionPromptPageRequest({required this.sessionId, required this.limit, required this.position});
  factory _SessionPromptPageRequest.fromJson(Map<String, dynamic> json) => _$SessionPromptPageRequestFromJson(json);

@override final  String sessionId;
@override final  int limit;
@override final  SessionPromptPagePosition position;


@override
Map<String, dynamic> toJson() {
  return _$SessionPromptPageRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionPromptPageRequest&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.limit, limit) || other.limit == limit)&&(identical(other.position, position) || other.position == position));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,limit,position);
}

@override
String toString() {
    return 'SessionPromptPageRequest(sessionId: $sessionId, limit: $limit, position: $position)';
}


}




SessionPromptPagePosition _$SessionPromptPagePositionFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'newest':
          return SessionPromptPageNewest.fromJson(
            json
          );
                case 'before':
          return SessionPromptPageBefore.fromJson(
            json
          );
                case 'after':
          return SessionPromptPageAfter.fromJson(
            json
          );
                case 'date':
          return SessionPromptPageDate.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'SessionPromptPagePosition',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$SessionPromptPagePosition {



  /// Serializes this SessionPromptPagePosition to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionPromptPagePosition);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SessionPromptPagePosition()';
}


}





/// @nodoc
@JsonSerializable()

class SessionPromptPageNewest implements SessionPromptPagePosition {
  const SessionPromptPageNewest({ String? $type}): $type = $type ?? 'newest';
  factory SessionPromptPageNewest.fromJson(Map<String, dynamic> json) => _$SessionPromptPageNewestFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SessionPromptPageNewestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionPromptPageNewest);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SessionPromptPagePosition.newest()';
}


}




/// @nodoc
@JsonSerializable()

class SessionPromptPageBefore implements SessionPromptPagePosition {
  const SessionPromptPageBefore({required this.seq,  String? $type}): $type = $type ?? 'before';
  factory SessionPromptPageBefore.fromJson(Map<String, dynamic> json) => _$SessionPromptPageBeforeFromJson(json);

 final  int seq;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SessionPromptPageBeforeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionPromptPageBefore&&(identical(other.seq, seq) || other.seq == seq));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,seq);
}

@override
String toString() {
    return 'SessionPromptPagePosition.before(seq: $seq)';
}


}




/// @nodoc
@JsonSerializable()

class SessionPromptPageAfter implements SessionPromptPagePosition {
  const SessionPromptPageAfter({required this.seq,  String? $type}): $type = $type ?? 'after';
  factory SessionPromptPageAfter.fromJson(Map<String, dynamic> json) => _$SessionPromptPageAfterFromJson(json);

 final  int seq;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SessionPromptPageAfterToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionPromptPageAfter&&(identical(other.seq, seq) || other.seq == seq));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,seq);
}

@override
String toString() {
    return 'SessionPromptPagePosition.after(seq: $seq)';
}


}




/// @nodoc
@JsonSerializable()

class SessionPromptPageDate implements SessionPromptPagePosition {
  const SessionPromptPageDate({required this.at,  String? $type}): $type = $type ?? 'date';
  factory SessionPromptPageDate.fromJson(Map<String, dynamic> json) => _$SessionPromptPageDateFromJson(json);

 final  int at;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SessionPromptPageDateToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionPromptPageDate&&(identical(other.at, at) || other.at == at));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,at);
}

@override
String toString() {
    return 'SessionPromptPagePosition.date(at: $at)';
}


}





/// @nodoc
mixin _$SessionPromptPageResponse {

 List<SessionPromptIndexEntry> get entries;/// Null when no older prompt exists.
 int? get olderCursor;/// Null when no newer prompt exists.
 int? get newerCursor;/// How many prompts the whole session has.
 int get total;

  /// Serializes this SessionPromptPageResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionPromptPageResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionPromptPageResponse&&const DeepCollectionEquality().equals(other.entries, _this.entries)&&(identical(other.olderCursor, _this.olderCursor) || other.olderCursor == _this.olderCursor)&&(identical(other.newerCursor, _this.newerCursor) || other.newerCursor == _this.newerCursor)&&(identical(other.total, _this.total) || other.total == _this.total));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionPromptPageResponse;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.entries),_this.olderCursor,_this.newerCursor,_this.total);
}

@override
String toString() {
  final _this = this as SessionPromptPageResponse;
  return 'SessionPromptPageResponse(entries: ${_this.entries}, olderCursor: ${_this.olderCursor}, newerCursor: ${_this.newerCursor}, total: ${_this.total})';
}


}





/// @nodoc
@JsonSerializable()

class _SessionPromptPageResponse implements SessionPromptPageResponse {
  const _SessionPromptPageResponse({required  List<SessionPromptIndexEntry> entries, required this.olderCursor, required this.newerCursor, required this.total}): _entries = entries;
  factory _SessionPromptPageResponse.fromJson(Map<String, dynamic> json) => _$SessionPromptPageResponseFromJson(json);

 final  List<SessionPromptIndexEntry> _entries;
@override List<SessionPromptIndexEntry> get entries {
  if (_entries is EqualUnmodifiableListView) return _entries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_entries);
}

/// Null when no older prompt exists.
@override final  int? olderCursor;
/// Null when no newer prompt exists.
@override final  int? newerCursor;
/// How many prompts the whole session has.
@override final  int total;


@override
Map<String, dynamic> toJson() {
  return _$SessionPromptPageResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionPromptPageResponse&&const DeepCollectionEquality().equals(other.entries, _entries)&&(identical(other.olderCursor, olderCursor) || other.olderCursor == olderCursor)&&(identical(other.newerCursor, newerCursor) || other.newerCursor == newerCursor)&&(identical(other.total, total) || other.total == total));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_entries),olderCursor,newerCursor,total);
}

@override
String toString() {
    return 'SessionPromptPageResponse(entries: $entries, olderCursor: $olderCursor, newerCursor: $newerCursor, total: $total)';
}


}




// dart format on
