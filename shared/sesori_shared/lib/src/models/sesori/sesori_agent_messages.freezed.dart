// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_agent_messages.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriAgentMessageList {

/// Oldest first.
 List<SesoriAgentMessage> get messages;
/// Create a copy of SesoriAgentMessageList
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentMessageListCopyWith<SesoriAgentMessageList> get copyWith => _$SesoriAgentMessageListCopyWithImpl<SesoriAgentMessageList>(this as SesoriAgentMessageList, _$identity);

  /// Serializes this SesoriAgentMessageList to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriAgentMessageList;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentMessageList&&const DeepCollectionEquality().equals(other.messages, _this.messages));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriAgentMessageList;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.messages));
}

@override
String toString() {
  final _this = this as SesoriAgentMessageList;
  return 'SesoriAgentMessageList(messages: ${_this.messages})';
}


}

/// @nodoc
abstract mixin class $SesoriAgentMessageListCopyWith<$Res>  {
  factory $SesoriAgentMessageListCopyWith(SesoriAgentMessageList value, $Res Function(SesoriAgentMessageList) _then) = _$SesoriAgentMessageListCopyWithImpl;
@useResult
$Res call({
 List<SesoriAgentMessage> messages
});




}
/// @nodoc
class _$SesoriAgentMessageListCopyWithImpl<$Res>
    implements $SesoriAgentMessageListCopyWith<$Res> {
  _$SesoriAgentMessageListCopyWithImpl(this._self, this._then);

  final SesoriAgentMessageList _self;
  final $Res Function(SesoriAgentMessageList) _then;

/// Create a copy of SesoriAgentMessageList
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? messages = null,}) {
  return _then(SesoriAgentMessageList(
messages: null == messages ? _self.messages : messages // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentMessage>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriAgentMessageList implements SesoriAgentMessageList {
  const _SesoriAgentMessageList({required  List<SesoriAgentMessage> messages}): _messages = messages;
  factory _SesoriAgentMessageList.fromJson(Map<String, dynamic> json) => _$SesoriAgentMessageListFromJson(json);

/// Oldest first.
 final  List<SesoriAgentMessage> _messages;
/// Oldest first.
@override List<SesoriAgentMessage> get messages {
  if (_messages is EqualUnmodifiableListView) return _messages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_messages);
}


/// Create a copy of SesoriAgentMessageList
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriAgentMessageListCopyWith<_SesoriAgentMessageList> get copyWith => __$SesoriAgentMessageListCopyWithImpl<_SesoriAgentMessageList>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriAgentMessageListToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriAgentMessageList&&const DeepCollectionEquality().equals(other.messages, _messages));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_messages));
}

@override
String toString() {
    return 'SesoriAgentMessageList(messages: $messages)';
}


}

/// @nodoc
abstract mixin class _$SesoriAgentMessageListCopyWith<$Res> implements $SesoriAgentMessageListCopyWith<$Res> {
  factory _$SesoriAgentMessageListCopyWith(_SesoriAgentMessageList value, $Res Function(_SesoriAgentMessageList) _then) = __$SesoriAgentMessageListCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriAgentMessage> messages
});




}
/// @nodoc
class __$SesoriAgentMessageListCopyWithImpl<$Res>
    implements _$SesoriAgentMessageListCopyWith<$Res> {
  __$SesoriAgentMessageListCopyWithImpl(this._self, this._then);

  final _SesoriAgentMessageList _self;
  final $Res Function(_SesoriAgentMessageList) _then;

/// Create a copy of SesoriAgentMessageList
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? messages = null,}) {
  return _then(_SesoriAgentMessageList(
messages: null == messages ? _self._messages : messages // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentMessage>,
  ));
}


}


/// @nodoc
mixin _$SesoriAgentMessage {

 String get id; SesoriMessageDirection get direction; String get text;/// UTC milliseconds.
 int get createdAt;/// When it reached its recipient's conversation, in UTC milliseconds.
/// Null while it waits, for example while the agent is paused.
 int? get sentAt;
/// Create a copy of SesoriAgentMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentMessageCopyWith<SesoriAgentMessage> get copyWith => _$SesoriAgentMessageCopyWithImpl<SesoriAgentMessage>(this as SesoriAgentMessage, _$identity);

  /// Serializes this SesoriAgentMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriAgentMessage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentMessage&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.direction, _this.direction) || other.direction == _this.direction)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.sentAt, _this.sentAt) || other.sentAt == _this.sentAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriAgentMessage;
  return Object.hash(runtimeType,_this.id,_this.direction,_this.text,_this.createdAt,_this.sentAt);
}

@override
String toString() {
  final _this = this as SesoriAgentMessage;
  return 'SesoriAgentMessage(id: ${_this.id}, direction: ${_this.direction}, text: ${_this.text}, createdAt: ${_this.createdAt}, sentAt: ${_this.sentAt})';
}


}

/// @nodoc
abstract mixin class $SesoriAgentMessageCopyWith<$Res>  {
  factory $SesoriAgentMessageCopyWith(SesoriAgentMessage value, $Res Function(SesoriAgentMessage) _then) = _$SesoriAgentMessageCopyWithImpl;
@useResult
$Res call({
 String id, SesoriMessageDirection direction, String text, int createdAt, int? sentAt
});




}
/// @nodoc
class _$SesoriAgentMessageCopyWithImpl<$Res>
    implements $SesoriAgentMessageCopyWith<$Res> {
  _$SesoriAgentMessageCopyWithImpl(this._self, this._then);

  final SesoriAgentMessage _self;
  final $Res Function(SesoriAgentMessage) _then;

/// Create a copy of SesoriAgentMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? direction = null,Object? text = null,Object? createdAt = null,Object? sentAt = freezed,}) {
  return _then(SesoriAgentMessage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as SesoriMessageDirection,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,sentAt: freezed == sentAt ? _self.sentAt : sentAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriAgentMessage implements SesoriAgentMessage {
  const _SesoriAgentMessage({required this.id, required this.direction, required this.text, required this.createdAt, required this.sentAt});
  factory _SesoriAgentMessage.fromJson(Map<String, dynamic> json) => _$SesoriAgentMessageFromJson(json);

@override final  String id;
@override final  SesoriMessageDirection direction;
@override final  String text;
/// UTC milliseconds.
@override final  int createdAt;
/// When it reached its recipient's conversation, in UTC milliseconds.
/// Null while it waits, for example while the agent is paused.
@override final  int? sentAt;

/// Create a copy of SesoriAgentMessage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriAgentMessageCopyWith<_SesoriAgentMessage> get copyWith => __$SesoriAgentMessageCopyWithImpl<_SesoriAgentMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriAgentMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriAgentMessage&&(identical(other.id, id) || other.id == id)&&(identical(other.direction, direction) || other.direction == direction)&&(identical(other.text, text) || other.text == text)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.sentAt, sentAt) || other.sentAt == sentAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,direction,text,createdAt,sentAt);
}

@override
String toString() {
    return 'SesoriAgentMessage(id: $id, direction: $direction, text: $text, createdAt: $createdAt, sentAt: $sentAt)';
}


}

/// @nodoc
abstract mixin class _$SesoriAgentMessageCopyWith<$Res> implements $SesoriAgentMessageCopyWith<$Res> {
  factory _$SesoriAgentMessageCopyWith(_SesoriAgentMessage value, $Res Function(_SesoriAgentMessage) _then) = __$SesoriAgentMessageCopyWithImpl;
@override @useResult
$Res call({
 String id, SesoriMessageDirection direction, String text, int createdAt, int? sentAt
});




}
/// @nodoc
class __$SesoriAgentMessageCopyWithImpl<$Res>
    implements _$SesoriAgentMessageCopyWith<$Res> {
  __$SesoriAgentMessageCopyWithImpl(this._self, this._then);

  final _SesoriAgentMessage _self;
  final $Res Function(_SesoriAgentMessage) _then;

/// Create a copy of SesoriAgentMessage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? direction = null,Object? text = null,Object? createdAt = null,Object? sentAt = freezed,}) {
  return _then(_SesoriAgentMessage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as SesoriMessageDirection,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,sentAt: freezed == sentAt ? _self.sentAt : sentAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
