// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'omnio_interaction_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OmnioInteractionRequest {

/// The last few chat messages, oldest first, ending on an Orchestrator
/// message. Empty when they could not be read.
 List<OmnioPrimerMessage> get primer;
/// Create a copy of OmnioInteractionRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioInteractionRequestCopyWith<OmnioInteractionRequest> get copyWith => _$OmnioInteractionRequestCopyWithImpl<OmnioInteractionRequest>(this as OmnioInteractionRequest, _$identity);

  /// Serializes this OmnioInteractionRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OmnioInteractionRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioInteractionRequest&&const DeepCollectionEquality().equals(other.primer, _this.primer));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmnioInteractionRequest;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.primer));
}

@override
String toString() {
  final _this = this as OmnioInteractionRequest;
  return 'OmnioInteractionRequest(primer: ${_this.primer})';
}


}

/// @nodoc
abstract mixin class $OmnioInteractionRequestCopyWith<$Res>  {
  factory $OmnioInteractionRequestCopyWith(OmnioInteractionRequest value, $Res Function(OmnioInteractionRequest) _then) = _$OmnioInteractionRequestCopyWithImpl;
@useResult
$Res call({
 List<OmnioPrimerMessage> primer
});




}
/// @nodoc
class _$OmnioInteractionRequestCopyWithImpl<$Res>
    implements $OmnioInteractionRequestCopyWith<$Res> {
  _$OmnioInteractionRequestCopyWithImpl(this._self, this._then);

  final OmnioInteractionRequest _self;
  final $Res Function(OmnioInteractionRequest) _then;

/// Create a copy of OmnioInteractionRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? primer = null,}) {
  return _then(OmnioInteractionRequest(
primer: null == primer ? _self.primer : primer // ignore: cast_nullable_to_non_nullable
as List<OmnioPrimerMessage>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _OmnioInteractionRequest implements OmnioInteractionRequest {
  const _OmnioInteractionRequest({required  List<OmnioPrimerMessage> primer}): _primer = primer;
  factory _OmnioInteractionRequest.fromJson(Map<String, dynamic> json) => _$OmnioInteractionRequestFromJson(json);

/// The last few chat messages, oldest first, ending on an Orchestrator
/// message. Empty when they could not be read.
 final  List<OmnioPrimerMessage> _primer;
/// The last few chat messages, oldest first, ending on an Orchestrator
/// message. Empty when they could not be read.
@override List<OmnioPrimerMessage> get primer {
  if (_primer is EqualUnmodifiableListView) return _primer;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_primer);
}


/// Create a copy of OmnioInteractionRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmnioInteractionRequestCopyWith<_OmnioInteractionRequest> get copyWith => __$OmnioInteractionRequestCopyWithImpl<_OmnioInteractionRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OmnioInteractionRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmnioInteractionRequest&&const DeepCollectionEquality().equals(other.primer, _primer));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_primer));
}

@override
String toString() {
    return 'OmnioInteractionRequest(primer: $primer)';
}


}

/// @nodoc
abstract mixin class _$OmnioInteractionRequestCopyWith<$Res> implements $OmnioInteractionRequestCopyWith<$Res> {
  factory _$OmnioInteractionRequestCopyWith(_OmnioInteractionRequest value, $Res Function(_OmnioInteractionRequest) _then) = __$OmnioInteractionRequestCopyWithImpl;
@override @useResult
$Res call({
 List<OmnioPrimerMessage> primer
});




}
/// @nodoc
class __$OmnioInteractionRequestCopyWithImpl<$Res>
    implements _$OmnioInteractionRequestCopyWith<$Res> {
  __$OmnioInteractionRequestCopyWithImpl(this._self, this._then);

  final _OmnioInteractionRequest _self;
  final $Res Function(_OmnioInteractionRequest) _then;

/// Create a copy of OmnioInteractionRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? primer = null,}) {
  return _then(_OmnioInteractionRequest(
primer: null == primer ? _self._primer : primer // ignore: cast_nullable_to_non_nullable
as List<OmnioPrimerMessage>,
  ));
}


}


/// @nodoc
mixin _$OmnioPrimerMessage {

 OmnioPrimerRole get role; String get text;
/// Create a copy of OmnioPrimerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioPrimerMessageCopyWith<OmnioPrimerMessage> get copyWith => _$OmnioPrimerMessageCopyWithImpl<OmnioPrimerMessage>(this as OmnioPrimerMessage, _$identity);

  /// Serializes this OmnioPrimerMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OmnioPrimerMessage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioPrimerMessage&&(identical(other.role, _this.role) || other.role == _this.role)&&(identical(other.text, _this.text) || other.text == _this.text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmnioPrimerMessage;
  return Object.hash(runtimeType,_this.role,_this.text);
}

@override
String toString() {
  final _this = this as OmnioPrimerMessage;
  return 'OmnioPrimerMessage(role: ${_this.role}, text: ${_this.text})';
}


}

/// @nodoc
abstract mixin class $OmnioPrimerMessageCopyWith<$Res>  {
  factory $OmnioPrimerMessageCopyWith(OmnioPrimerMessage value, $Res Function(OmnioPrimerMessage) _then) = _$OmnioPrimerMessageCopyWithImpl;
@useResult
$Res call({
 OmnioPrimerRole role, String text
});




}
/// @nodoc
class _$OmnioPrimerMessageCopyWithImpl<$Res>
    implements $OmnioPrimerMessageCopyWith<$Res> {
  _$OmnioPrimerMessageCopyWithImpl(this._self, this._then);

  final OmnioPrimerMessage _self;
  final $Res Function(OmnioPrimerMessage) _then;

/// Create a copy of OmnioPrimerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? role = null,Object? text = null,}) {
  return _then(OmnioPrimerMessage(
role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as OmnioPrimerRole,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _OmnioPrimerMessage implements OmnioPrimerMessage {
  const _OmnioPrimerMessage({required this.role, required this.text});
  factory _OmnioPrimerMessage.fromJson(Map<String, dynamic> json) => _$OmnioPrimerMessageFromJson(json);

@override final  OmnioPrimerRole role;
@override final  String text;

/// Create a copy of OmnioPrimerMessage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmnioPrimerMessageCopyWith<_OmnioPrimerMessage> get copyWith => __$OmnioPrimerMessageCopyWithImpl<_OmnioPrimerMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OmnioPrimerMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmnioPrimerMessage&&(identical(other.role, role) || other.role == role)&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,role,text);
}

@override
String toString() {
    return 'OmnioPrimerMessage(role: $role, text: $text)';
}


}

/// @nodoc
abstract mixin class _$OmnioPrimerMessageCopyWith<$Res> implements $OmnioPrimerMessageCopyWith<$Res> {
  factory _$OmnioPrimerMessageCopyWith(_OmnioPrimerMessage value, $Res Function(_OmnioPrimerMessage) _then) = __$OmnioPrimerMessageCopyWithImpl;
@override @useResult
$Res call({
 OmnioPrimerRole role, String text
});




}
/// @nodoc
class __$OmnioPrimerMessageCopyWithImpl<$Res>
    implements _$OmnioPrimerMessageCopyWith<$Res> {
  __$OmnioPrimerMessageCopyWithImpl(this._self, this._then);

  final _OmnioPrimerMessage _self;
  final $Res Function(_OmnioPrimerMessage) _then;

/// Create a copy of OmnioPrimerMessage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? role = null,Object? text = null,}) {
  return _then(_OmnioPrimerMessage(
role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as OmnioPrimerRole,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
