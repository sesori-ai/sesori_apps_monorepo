// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'omnio_access_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OmnioAccessResponse {

 bool get allowed;
/// Create a copy of OmnioAccessResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioAccessResponseCopyWith<OmnioAccessResponse> get copyWith => _$OmnioAccessResponseCopyWithImpl<OmnioAccessResponse>(this as OmnioAccessResponse, _$identity);

  /// Serializes this OmnioAccessResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OmnioAccessResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioAccessResponse&&(identical(other.allowed, _this.allowed) || other.allowed == _this.allowed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmnioAccessResponse;
  return Object.hash(runtimeType,_this.allowed);
}

@override
String toString() {
  final _this = this as OmnioAccessResponse;
  return 'OmnioAccessResponse(allowed: ${_this.allowed})';
}


}

/// @nodoc
abstract mixin class $OmnioAccessResponseCopyWith<$Res>  {
  factory $OmnioAccessResponseCopyWith(OmnioAccessResponse value, $Res Function(OmnioAccessResponse) _then) = _$OmnioAccessResponseCopyWithImpl;
@useResult
$Res call({
 bool allowed
});




}
/// @nodoc
class _$OmnioAccessResponseCopyWithImpl<$Res>
    implements $OmnioAccessResponseCopyWith<$Res> {
  _$OmnioAccessResponseCopyWithImpl(this._self, this._then);

  final OmnioAccessResponse _self;
  final $Res Function(OmnioAccessResponse) _then;

/// Create a copy of OmnioAccessResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? allowed = null,}) {
  return _then(OmnioAccessResponse(
allowed: null == allowed ? _self.allowed : allowed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _OmnioAccessResponse implements OmnioAccessResponse {
  const _OmnioAccessResponse({required this.allowed});
  factory _OmnioAccessResponse.fromJson(Map<String, dynamic> json) => _$OmnioAccessResponseFromJson(json);

@override final  bool allowed;

/// Create a copy of OmnioAccessResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmnioAccessResponseCopyWith<_OmnioAccessResponse> get copyWith => __$OmnioAccessResponseCopyWithImpl<_OmnioAccessResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OmnioAccessResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmnioAccessResponse&&(identical(other.allowed, allowed) || other.allowed == allowed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,allowed);
}

@override
String toString() {
    return 'OmnioAccessResponse(allowed: $allowed)';
}


}

/// @nodoc
abstract mixin class _$OmnioAccessResponseCopyWith<$Res> implements $OmnioAccessResponseCopyWith<$Res> {
  factory _$OmnioAccessResponseCopyWith(_OmnioAccessResponse value, $Res Function(_OmnioAccessResponse) _then) = __$OmnioAccessResponseCopyWithImpl;
@override @useResult
$Res call({
 bool allowed
});




}
/// @nodoc
class __$OmnioAccessResponseCopyWithImpl<$Res>
    implements _$OmnioAccessResponseCopyWith<$Res> {
  __$OmnioAccessResponseCopyWithImpl(this._self, this._then);

  final _OmnioAccessResponse _self;
  final $Res Function(_OmnioAccessResponse) _then;

/// Create a copy of OmnioAccessResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? allowed = null,}) {
  return _then(_OmnioAccessResponse(
allowed: null == allowed ? _self.allowed : allowed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
