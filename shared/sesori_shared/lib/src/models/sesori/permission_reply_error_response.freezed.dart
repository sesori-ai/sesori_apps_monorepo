// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'permission_reply_error_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PermissionReplyErrorResponse {

@JsonKey(unknownEnumValue: PermissionReplyErrorCode.unknown) PermissionReplyErrorCode get code;
/// Create a copy of PermissionReplyErrorResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PermissionReplyErrorResponseCopyWith<PermissionReplyErrorResponse> get copyWith => _$PermissionReplyErrorResponseCopyWithImpl<PermissionReplyErrorResponse>(this as PermissionReplyErrorResponse, _$identity);

  /// Serializes this PermissionReplyErrorResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PermissionReplyErrorResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PermissionReplyErrorResponse&&(identical(other.code, _this.code) || other.code == _this.code));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PermissionReplyErrorResponse;
  return Object.hash(runtimeType,_this.code);
}

@override
String toString() {
  final _this = this as PermissionReplyErrorResponse;
  return 'PermissionReplyErrorResponse(code: ${_this.code})';
}


}

/// @nodoc
abstract mixin class $PermissionReplyErrorResponseCopyWith<$Res>  {
  factory $PermissionReplyErrorResponseCopyWith(PermissionReplyErrorResponse value, $Res Function(PermissionReplyErrorResponse) _then) = _$PermissionReplyErrorResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: PermissionReplyErrorCode.unknown) PermissionReplyErrorCode code
});




}
/// @nodoc
class _$PermissionReplyErrorResponseCopyWithImpl<$Res>
    implements $PermissionReplyErrorResponseCopyWith<$Res> {
  _$PermissionReplyErrorResponseCopyWithImpl(this._self, this._then);

  final PermissionReplyErrorResponse _self;
  final $Res Function(PermissionReplyErrorResponse) _then;

/// Create a copy of PermissionReplyErrorResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,}) {
  return _then(PermissionReplyErrorResponse(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as PermissionReplyErrorCode,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _PermissionReplyErrorResponse implements PermissionReplyErrorResponse {
  const _PermissionReplyErrorResponse({@JsonKey(unknownEnumValue: PermissionReplyErrorCode.unknown) required this.code});
  factory _PermissionReplyErrorResponse.fromJson(Map<String, dynamic> json) => _$PermissionReplyErrorResponseFromJson(json);

@override@JsonKey(unknownEnumValue: PermissionReplyErrorCode.unknown) final  PermissionReplyErrorCode code;

/// Create a copy of PermissionReplyErrorResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PermissionReplyErrorResponseCopyWith<_PermissionReplyErrorResponse> get copyWith => __$PermissionReplyErrorResponseCopyWithImpl<_PermissionReplyErrorResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PermissionReplyErrorResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PermissionReplyErrorResponse&&(identical(other.code, code) || other.code == code));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,code);
}

@override
String toString() {
    return 'PermissionReplyErrorResponse(code: $code)';
}


}

/// @nodoc
abstract mixin class _$PermissionReplyErrorResponseCopyWith<$Res> implements $PermissionReplyErrorResponseCopyWith<$Res> {
  factory _$PermissionReplyErrorResponseCopyWith(_PermissionReplyErrorResponse value, $Res Function(_PermissionReplyErrorResponse) _then) = __$PermissionReplyErrorResponseCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: PermissionReplyErrorCode.unknown) PermissionReplyErrorCode code
});




}
/// @nodoc
class __$PermissionReplyErrorResponseCopyWithImpl<$Res>
    implements _$PermissionReplyErrorResponseCopyWith<$Res> {
  __$PermissionReplyErrorResponseCopyWithImpl(this._self, this._then);

  final _PermissionReplyErrorResponse _self;
  final $Res Function(_PermissionReplyErrorResponse) _then;

/// Create a copy of PermissionReplyErrorResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,}) {
  return _then(_PermissionReplyErrorResponse(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as PermissionReplyErrorCode,
  ));
}


}

// dart format on
