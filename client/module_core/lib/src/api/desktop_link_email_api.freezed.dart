// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'desktop_link_email_api.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DesktopLinkEmailApiResponse {

 String get email;
/// Create a copy of DesktopLinkEmailApiResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopLinkEmailApiResponseCopyWith<DesktopLinkEmailApiResponse> get copyWith => _$DesktopLinkEmailApiResponseCopyWithImpl<DesktopLinkEmailApiResponse>(this as DesktopLinkEmailApiResponse, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DesktopLinkEmailApiResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopLinkEmailApiResponse&&(identical(other.email, _this.email) || other.email == _this.email));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DesktopLinkEmailApiResponse;
  return Object.hash(runtimeType,_this.email);
}

@override
String toString() {
  final _this = this as DesktopLinkEmailApiResponse;
  return 'DesktopLinkEmailApiResponse(email: ${_this.email})';
}


}

/// @nodoc
abstract mixin class $DesktopLinkEmailApiResponseCopyWith<$Res>  {
  factory $DesktopLinkEmailApiResponseCopyWith(DesktopLinkEmailApiResponse value, $Res Function(DesktopLinkEmailApiResponse) _then) = _$DesktopLinkEmailApiResponseCopyWithImpl;
@useResult
$Res call({
 String email
});




}
/// @nodoc
class _$DesktopLinkEmailApiResponseCopyWithImpl<$Res>
    implements $DesktopLinkEmailApiResponseCopyWith<$Res> {
  _$DesktopLinkEmailApiResponseCopyWithImpl(this._self, this._then);

  final DesktopLinkEmailApiResponse _self;
  final $Res Function(DesktopLinkEmailApiResponse) _then;

/// Create a copy of DesktopLinkEmailApiResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? email = null,}) {
  return _then(DesktopLinkEmailApiResponse(
email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _DesktopLinkEmailApiResponse implements DesktopLinkEmailApiResponse {
  const _DesktopLinkEmailApiResponse({required this.email});
  factory _DesktopLinkEmailApiResponse.fromJson(Map<String, dynamic> json) => _$DesktopLinkEmailApiResponseFromJson(json);

@override final  String email;

/// Create a copy of DesktopLinkEmailApiResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DesktopLinkEmailApiResponseCopyWith<_DesktopLinkEmailApiResponse> get copyWith => __$DesktopLinkEmailApiResponseCopyWithImpl<_DesktopLinkEmailApiResponse>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DesktopLinkEmailApiResponse&&(identical(other.email, email) || other.email == email));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,email);
}

@override
String toString() {
    return 'DesktopLinkEmailApiResponse(email: $email)';
}


}

/// @nodoc
abstract mixin class _$DesktopLinkEmailApiResponseCopyWith<$Res> implements $DesktopLinkEmailApiResponseCopyWith<$Res> {
  factory _$DesktopLinkEmailApiResponseCopyWith(_DesktopLinkEmailApiResponse value, $Res Function(_DesktopLinkEmailApiResponse) _then) = __$DesktopLinkEmailApiResponseCopyWithImpl;
@override @useResult
$Res call({
 String email
});




}
/// @nodoc
class __$DesktopLinkEmailApiResponseCopyWithImpl<$Res>
    implements _$DesktopLinkEmailApiResponseCopyWith<$Res> {
  __$DesktopLinkEmailApiResponseCopyWithImpl(this._self, this._then);

  final _DesktopLinkEmailApiResponse _self;
  final $Res Function(_DesktopLinkEmailApiResponse) _then;

/// Create a copy of DesktopLinkEmailApiResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? email = null,}) {
  return _then(_DesktopLinkEmailApiResponse(
email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$DesktopLinkEmailApiError {

@JsonKey(unknownEnumValue: DesktopLinkEmailApiErrorKind.unknown) DesktopLinkEmailApiErrorKind get error;
/// Create a copy of DesktopLinkEmailApiError
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopLinkEmailApiErrorCopyWith<DesktopLinkEmailApiError> get copyWith => _$DesktopLinkEmailApiErrorCopyWithImpl<DesktopLinkEmailApiError>(this as DesktopLinkEmailApiError, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DesktopLinkEmailApiError;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopLinkEmailApiError&&(identical(other.error, _this.error) || other.error == _this.error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DesktopLinkEmailApiError;
  return Object.hash(runtimeType,_this.error);
}

@override
String toString() {
  final _this = this as DesktopLinkEmailApiError;
  return 'DesktopLinkEmailApiError(error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $DesktopLinkEmailApiErrorCopyWith<$Res>  {
  factory $DesktopLinkEmailApiErrorCopyWith(DesktopLinkEmailApiError value, $Res Function(DesktopLinkEmailApiError) _then) = _$DesktopLinkEmailApiErrorCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: DesktopLinkEmailApiErrorKind.unknown) DesktopLinkEmailApiErrorKind error
});




}
/// @nodoc
class _$DesktopLinkEmailApiErrorCopyWithImpl<$Res>
    implements $DesktopLinkEmailApiErrorCopyWith<$Res> {
  _$DesktopLinkEmailApiErrorCopyWithImpl(this._self, this._then);

  final DesktopLinkEmailApiError _self;
  final $Res Function(DesktopLinkEmailApiError) _then;

/// Create a copy of DesktopLinkEmailApiError
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? error = null,}) {
  return _then(DesktopLinkEmailApiError(
error: null == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as DesktopLinkEmailApiErrorKind,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _DesktopLinkEmailApiError implements DesktopLinkEmailApiError {
  const _DesktopLinkEmailApiError({@JsonKey(unknownEnumValue: DesktopLinkEmailApiErrorKind.unknown) required this.error});
  factory _DesktopLinkEmailApiError.fromJson(Map<String, dynamic> json) => _$DesktopLinkEmailApiErrorFromJson(json);

@override@JsonKey(unknownEnumValue: DesktopLinkEmailApiErrorKind.unknown) final  DesktopLinkEmailApiErrorKind error;

/// Create a copy of DesktopLinkEmailApiError
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DesktopLinkEmailApiErrorCopyWith<_DesktopLinkEmailApiError> get copyWith => __$DesktopLinkEmailApiErrorCopyWithImpl<_DesktopLinkEmailApiError>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DesktopLinkEmailApiError&&(identical(other.error, error) || other.error == error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,error);
}

@override
String toString() {
    return 'DesktopLinkEmailApiError(error: $error)';
}


}

/// @nodoc
abstract mixin class _$DesktopLinkEmailApiErrorCopyWith<$Res> implements $DesktopLinkEmailApiErrorCopyWith<$Res> {
  factory _$DesktopLinkEmailApiErrorCopyWith(_DesktopLinkEmailApiError value, $Res Function(_DesktopLinkEmailApiError) _then) = __$DesktopLinkEmailApiErrorCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: DesktopLinkEmailApiErrorKind.unknown) DesktopLinkEmailApiErrorKind error
});




}
/// @nodoc
class __$DesktopLinkEmailApiErrorCopyWithImpl<$Res>
    implements _$DesktopLinkEmailApiErrorCopyWith<$Res> {
  __$DesktopLinkEmailApiErrorCopyWithImpl(this._self, this._then);

  final _DesktopLinkEmailApiError _self;
  final $Res Function(_DesktopLinkEmailApiError) _then;

/// Create a copy of DesktopLinkEmailApiError
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? error = null,}) {
  return _then(_DesktopLinkEmailApiError(
error: null == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as DesktopLinkEmailApiErrorKind,
  ));
}


}

// dart format on
