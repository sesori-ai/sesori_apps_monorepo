// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_message_window.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SessionMessageWindowRequest {

 String get sessionId; int get limit; SessionMessageWindowPosition get position; MessageAttachmentDelivery get attachmentDelivery; ToolOutputDelivery get toolOutputDelivery;

  /// Serializes this SessionMessageWindowRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionMessageWindowRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionMessageWindowRequest&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.limit, _this.limit) || other.limit == _this.limit)&&(identical(other.position, _this.position) || other.position == _this.position)&&(identical(other.attachmentDelivery, _this.attachmentDelivery) || other.attachmentDelivery == _this.attachmentDelivery)&&(identical(other.toolOutputDelivery, _this.toolOutputDelivery) || other.toolOutputDelivery == _this.toolOutputDelivery));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionMessageWindowRequest;
  return Object.hash(runtimeType,_this.sessionId,_this.limit,_this.position,_this.attachmentDelivery,_this.toolOutputDelivery);
}

@override
String toString() {
  final _this = this as SessionMessageWindowRequest;
  return 'SessionMessageWindowRequest(sessionId: ${_this.sessionId}, limit: ${_this.limit}, position: ${_this.position}, attachmentDelivery: ${_this.attachmentDelivery}, toolOutputDelivery: ${_this.toolOutputDelivery})';
}


}





/// @nodoc
@JsonSerializable()

class _SessionMessageWindowRequest implements SessionMessageWindowRequest {
  const _SessionMessageWindowRequest({required this.sessionId, required this.limit, required this.position, required this.attachmentDelivery, required this.toolOutputDelivery});
  factory _SessionMessageWindowRequest.fromJson(Map<String, dynamic> json) => _$SessionMessageWindowRequestFromJson(json);

@override final  String sessionId;
@override final  int limit;
@override final  SessionMessageWindowPosition position;
@override final  MessageAttachmentDelivery attachmentDelivery;
@override final  ToolOutputDelivery toolOutputDelivery;


@override
Map<String, dynamic> toJson() {
  return _$SessionMessageWindowRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionMessageWindowRequest&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.limit, limit) || other.limit == limit)&&(identical(other.position, position) || other.position == position)&&(identical(other.attachmentDelivery, attachmentDelivery) || other.attachmentDelivery == attachmentDelivery)&&(identical(other.toolOutputDelivery, toolOutputDelivery) || other.toolOutputDelivery == toolOutputDelivery));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,limit,position,attachmentDelivery,toolOutputDelivery);
}

@override
String toString() {
    return 'SessionMessageWindowRequest(sessionId: $sessionId, limit: $limit, position: $position, attachmentDelivery: $attachmentDelivery, toolOutputDelivery: $toolOutputDelivery)';
}


}




SessionMessageWindowPosition _$SessionMessageWindowPositionFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'around':
          return SessionMessageWindowAround.fromJson(
            json
          );
                case 'after':
          return SessionMessageWindowAfter.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'SessionMessageWindowPosition',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$SessionMessageWindowPosition {

 int get seq;

  /// Serializes this SessionMessageWindowPosition to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionMessageWindowPosition;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionMessageWindowPosition&&(identical(other.seq, _this.seq) || other.seq == _this.seq));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionMessageWindowPosition;
  return Object.hash(runtimeType,_this.seq);
}

@override
String toString() {
  final _this = this as SessionMessageWindowPosition;
  return 'SessionMessageWindowPosition(seq: ${_this.seq})';
}


}





/// @nodoc
@JsonSerializable()

class SessionMessageWindowAround implements SessionMessageWindowPosition {
  const SessionMessageWindowAround({required this.seq,  String? $type}): $type = $type ?? 'around';
  factory SessionMessageWindowAround.fromJson(Map<String, dynamic> json) => _$SessionMessageWindowAroundFromJson(json);

@override final  int seq;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SessionMessageWindowAroundToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionMessageWindowAround&&(identical(other.seq, seq) || other.seq == seq));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,seq);
}

@override
String toString() {
    return 'SessionMessageWindowPosition.around(seq: $seq)';
}


}




/// @nodoc
@JsonSerializable()

class SessionMessageWindowAfter implements SessionMessageWindowPosition {
  const SessionMessageWindowAfter({required this.seq,  String? $type}): $type = $type ?? 'after';
  factory SessionMessageWindowAfter.fromJson(Map<String, dynamic> json) => _$SessionMessageWindowAfterFromJson(json);

@override final  int seq;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SessionMessageWindowAfterToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionMessageWindowAfter&&(identical(other.seq, seq) || other.seq == seq));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,seq);
}

@override
String toString() {
    return 'SessionMessageWindowPosition.after(seq: $seq)';
}


}





/// @nodoc
mixin _$SessionMessageWindowResponse {

 List<MessageWithParts> get messages;/// The `before` of `POST /session/messages` for the messages above the
/// window; null at the start of the history.
 int? get olderCursor;/// Null when the window reaches the newest message.
 int? get newerCursor;/// How many of the session's user messages are older than [messages].
 int get userMessagesBefore;/// The newest prompt older than [messages].
 SessionPromptBefore get promptBefore;

  /// Serializes this SessionMessageWindowResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionMessageWindowResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionMessageWindowResponse&&const DeepCollectionEquality().equals(other.messages, _this.messages)&&(identical(other.olderCursor, _this.olderCursor) || other.olderCursor == _this.olderCursor)&&(identical(other.newerCursor, _this.newerCursor) || other.newerCursor == _this.newerCursor)&&(identical(other.userMessagesBefore, _this.userMessagesBefore) || other.userMessagesBefore == _this.userMessagesBefore)&&(identical(other.promptBefore, _this.promptBefore) || other.promptBefore == _this.promptBefore));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionMessageWindowResponse;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.messages),_this.olderCursor,_this.newerCursor,_this.userMessagesBefore,_this.promptBefore);
}

@override
String toString() {
  final _this = this as SessionMessageWindowResponse;
  return 'SessionMessageWindowResponse(messages: ${_this.messages}, olderCursor: ${_this.olderCursor}, newerCursor: ${_this.newerCursor}, userMessagesBefore: ${_this.userMessagesBefore}, promptBefore: ${_this.promptBefore})';
}


}





/// @nodoc
@JsonSerializable()

class _SessionMessageWindowResponse implements SessionMessageWindowResponse {
  const _SessionMessageWindowResponse({required  List<MessageWithParts> messages, required this.olderCursor, required this.newerCursor, required this.userMessagesBefore, required this.promptBefore}): _messages = messages;
  factory _SessionMessageWindowResponse.fromJson(Map<String, dynamic> json) => _$SessionMessageWindowResponseFromJson(json);

 final  List<MessageWithParts> _messages;
@override List<MessageWithParts> get messages {
  if (_messages is EqualUnmodifiableListView) return _messages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_messages);
}

/// The `before` of `POST /session/messages` for the messages above the
/// window; null at the start of the history.
@override final  int? olderCursor;
/// Null when the window reaches the newest message.
@override final  int? newerCursor;
/// How many of the session's user messages are older than [messages].
@override final  int userMessagesBefore;
/// The newest prompt older than [messages].
@override final  SessionPromptBefore promptBefore;


@override
Map<String, dynamic> toJson() {
  return _$SessionMessageWindowResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionMessageWindowResponse&&const DeepCollectionEquality().equals(other.messages, _messages)&&(identical(other.olderCursor, olderCursor) || other.olderCursor == olderCursor)&&(identical(other.newerCursor, newerCursor) || other.newerCursor == newerCursor)&&(identical(other.userMessagesBefore, userMessagesBefore) || other.userMessagesBefore == userMessagesBefore)&&(identical(other.promptBefore, promptBefore) || other.promptBefore == promptBefore));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_messages),olderCursor,newerCursor,userMessagesBefore,promptBefore);
}

@override
String toString() {
    return 'SessionMessageWindowResponse(messages: $messages, olderCursor: $olderCursor, newerCursor: $newerCursor, userMessagesBefore: $userMessagesBefore, promptBefore: $promptBefore)';
}


}




// dart format on
