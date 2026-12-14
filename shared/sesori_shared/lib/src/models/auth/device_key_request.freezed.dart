// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'device_key_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DeviceKeyRequest {

 String get refreshToken; String get publicKey;
/// Create a copy of DeviceKeyRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeviceKeyRequestCopyWith<DeviceKeyRequest> get copyWith => _$DeviceKeyRequestCopyWithImpl<DeviceKeyRequest>(this as DeviceKeyRequest, _$identity);

  /// Serializes this DeviceKeyRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DeviceKeyRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeviceKeyRequest&&(identical(other.refreshToken, _this.refreshToken) || other.refreshToken == _this.refreshToken)&&(identical(other.publicKey, _this.publicKey) || other.publicKey == _this.publicKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DeviceKeyRequest;
  return Object.hash(runtimeType,_this.refreshToken,_this.publicKey);
}

@override
String toString() {
  final _this = this as DeviceKeyRequest;
  return 'DeviceKeyRequest(refreshToken: ${_this.refreshToken}, publicKey: ${_this.publicKey})';
}


}

/// @nodoc
abstract mixin class $DeviceKeyRequestCopyWith<$Res>  {
  factory $DeviceKeyRequestCopyWith(DeviceKeyRequest value, $Res Function(DeviceKeyRequest) _then) = _$DeviceKeyRequestCopyWithImpl;
@useResult
$Res call({
 String refreshToken, String publicKey
});




}
/// @nodoc
class _$DeviceKeyRequestCopyWithImpl<$Res>
    implements $DeviceKeyRequestCopyWith<$Res> {
  _$DeviceKeyRequestCopyWithImpl(this._self, this._then);

  final DeviceKeyRequest _self;
  final $Res Function(DeviceKeyRequest) _then;

/// Create a copy of DeviceKeyRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? refreshToken = null,Object? publicKey = null,}) {
  return _then(DeviceKeyRequest(
refreshToken: null == refreshToken ? _self.refreshToken : refreshToken // ignore: cast_nullable_to_non_nullable
as String,publicKey: null == publicKey ? _self.publicKey : publicKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _DeviceKeyRequest implements DeviceKeyRequest {
  const _DeviceKeyRequest({required this.refreshToken, required this.publicKey});
  factory _DeviceKeyRequest.fromJson(Map<String, dynamic> json) => _$DeviceKeyRequestFromJson(json);

@override final  String refreshToken;
@override final  String publicKey;

/// Create a copy of DeviceKeyRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeviceKeyRequestCopyWith<_DeviceKeyRequest> get copyWith => __$DeviceKeyRequestCopyWithImpl<_DeviceKeyRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DeviceKeyRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeviceKeyRequest&&(identical(other.refreshToken, refreshToken) || other.refreshToken == refreshToken)&&(identical(other.publicKey, publicKey) || other.publicKey == publicKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,refreshToken,publicKey);
}

@override
String toString() {
    return 'DeviceKeyRequest(refreshToken: $refreshToken, publicKey: $publicKey)';
}


}

/// @nodoc
abstract mixin class _$DeviceKeyRequestCopyWith<$Res> implements $DeviceKeyRequestCopyWith<$Res> {
  factory _$DeviceKeyRequestCopyWith(_DeviceKeyRequest value, $Res Function(_DeviceKeyRequest) _then) = __$DeviceKeyRequestCopyWithImpl;
@override @useResult
$Res call({
 String refreshToken, String publicKey
});




}
/// @nodoc
class __$DeviceKeyRequestCopyWithImpl<$Res>
    implements _$DeviceKeyRequestCopyWith<$Res> {
  __$DeviceKeyRequestCopyWithImpl(this._self, this._then);

  final _DeviceKeyRequest _self;
  final $Res Function(_DeviceKeyRequest) _then;

/// Create a copy of DeviceKeyRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? refreshToken = null,Object? publicKey = null,}) {
  return _then(_DeviceKeyRequest(
refreshToken: null == refreshToken ? _self.refreshToken : refreshToken // ignore: cast_nullable_to_non_nullable
as String,publicKey: null == publicKey ? _self.publicKey : publicKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
