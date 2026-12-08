// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_message.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriMessage {

 String get id; SesoriMessageDirection get direction; String get text; DateTime get createdAt;/// When its notice reached the recipient; null while it waits in the
/// outbox.
 DateTime? get sentAt;
/// Create a copy of SesoriMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriMessageCopyWith<SesoriMessage> get copyWith => _$SesoriMessageCopyWithImpl<SesoriMessage>(this as SesoriMessage, _$identity);

  /// Serializes this SesoriMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriMessage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriMessage&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.direction, _this.direction) || other.direction == _this.direction)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.sentAt, _this.sentAt) || other.sentAt == _this.sentAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriMessage;
  return Object.hash(runtimeType,_this.id,_this.direction,_this.text,_this.createdAt,_this.sentAt);
}

@override
String toString() {
  final _this = this as SesoriMessage;
  return 'SesoriMessage(id: ${_this.id}, direction: ${_this.direction}, text: ${_this.text}, createdAt: ${_this.createdAt}, sentAt: ${_this.sentAt})';
}


}

/// @nodoc
abstract mixin class $SesoriMessageCopyWith<$Res>  {
  factory $SesoriMessageCopyWith(SesoriMessage value, $Res Function(SesoriMessage) _then) = _$SesoriMessageCopyWithImpl;
@useResult
$Res call({
 String id, SesoriMessageDirection direction, String text, DateTime createdAt, DateTime? sentAt
});




}
/// @nodoc
class _$SesoriMessageCopyWithImpl<$Res>
    implements $SesoriMessageCopyWith<$Res> {
  _$SesoriMessageCopyWithImpl(this._self, this._then);

  final SesoriMessage _self;
  final $Res Function(SesoriMessage) _then;

/// Create a copy of SesoriMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? direction = null,Object? text = null,Object? createdAt = null,Object? sentAt = freezed,}) {
  return _then(SesoriMessage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as SesoriMessageDirection,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,sentAt: freezed == sentAt ? _self.sentAt : sentAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriMessage implements SesoriMessage {
  const _SesoriMessage({required this.id, required this.direction, required this.text, required this.createdAt, required this.sentAt});
  factory _SesoriMessage.fromJson(Map<String, dynamic> json) => _$SesoriMessageFromJson(json);

@override final  String id;
@override final  SesoriMessageDirection direction;
@override final  String text;
@override final  DateTime createdAt;
/// When its notice reached the recipient; null while it waits in the
/// outbox.
@override final  DateTime? sentAt;

/// Create a copy of SesoriMessage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriMessageCopyWith<_SesoriMessage> get copyWith => __$SesoriMessageCopyWithImpl<_SesoriMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriMessage&&(identical(other.id, id) || other.id == id)&&(identical(other.direction, direction) || other.direction == direction)&&(identical(other.text, text) || other.text == text)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.sentAt, sentAt) || other.sentAt == sentAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,direction,text,createdAt,sentAt);
}

@override
String toString() {
    return 'SesoriMessage(id: $id, direction: $direction, text: $text, createdAt: $createdAt, sentAt: $sentAt)';
}


}

/// @nodoc
abstract mixin class _$SesoriMessageCopyWith<$Res> implements $SesoriMessageCopyWith<$Res> {
  factory _$SesoriMessageCopyWith(_SesoriMessage value, $Res Function(_SesoriMessage) _then) = __$SesoriMessageCopyWithImpl;
@override @useResult
$Res call({
 String id, SesoriMessageDirection direction, String text, DateTime createdAt, DateTime? sentAt
});




}
/// @nodoc
class __$SesoriMessageCopyWithImpl<$Res>
    implements _$SesoriMessageCopyWith<$Res> {
  __$SesoriMessageCopyWithImpl(this._self, this._then);

  final _SesoriMessage _self;
  final $Res Function(_SesoriMessage) _then;

/// Create a copy of SesoriMessage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? direction = null,Object? text = null,Object? createdAt = null,Object? sentAt = freezed,}) {
  return _then(_SesoriMessage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as SesoriMessageDirection,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,sentAt: freezed == sentAt ? _self.sentAt : sentAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
