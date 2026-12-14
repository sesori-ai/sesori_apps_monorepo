// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bridge_identity_key_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BridgeIdentityKeyRequest {

 String get refreshToken; String get identityKey;
/// Create a copy of BridgeIdentityKeyRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BridgeIdentityKeyRequestCopyWith<BridgeIdentityKeyRequest> get copyWith => _$BridgeIdentityKeyRequestCopyWithImpl<BridgeIdentityKeyRequest>(this as BridgeIdentityKeyRequest, _$identity);

  /// Serializes this BridgeIdentityKeyRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BridgeIdentityKeyRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BridgeIdentityKeyRequest&&(identical(other.refreshToken, _this.refreshToken) || other.refreshToken == _this.refreshToken)&&(identical(other.identityKey, _this.identityKey) || other.identityKey == _this.identityKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BridgeIdentityKeyRequest;
  return Object.hash(runtimeType,_this.refreshToken,_this.identityKey);
}

@override
String toString() {
  final _this = this as BridgeIdentityKeyRequest;
  return 'BridgeIdentityKeyRequest(refreshToken: ${_this.refreshToken}, identityKey: ${_this.identityKey})';
}


}

/// @nodoc
abstract mixin class $BridgeIdentityKeyRequestCopyWith<$Res>  {
  factory $BridgeIdentityKeyRequestCopyWith(BridgeIdentityKeyRequest value, $Res Function(BridgeIdentityKeyRequest) _then) = _$BridgeIdentityKeyRequestCopyWithImpl;
@useResult
$Res call({
 String refreshToken, String identityKey
});




}
/// @nodoc
class _$BridgeIdentityKeyRequestCopyWithImpl<$Res>
    implements $BridgeIdentityKeyRequestCopyWith<$Res> {
  _$BridgeIdentityKeyRequestCopyWithImpl(this._self, this._then);

  final BridgeIdentityKeyRequest _self;
  final $Res Function(BridgeIdentityKeyRequest) _then;

/// Create a copy of BridgeIdentityKeyRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? refreshToken = null,Object? identityKey = null,}) {
  return _then(BridgeIdentityKeyRequest(
refreshToken: null == refreshToken ? _self.refreshToken : refreshToken // ignore: cast_nullable_to_non_nullable
as String,identityKey: null == identityKey ? _self.identityKey : identityKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _BridgeIdentityKeyRequest implements BridgeIdentityKeyRequest {
  const _BridgeIdentityKeyRequest({required this.refreshToken, required this.identityKey});
  factory _BridgeIdentityKeyRequest.fromJson(Map<String, dynamic> json) => _$BridgeIdentityKeyRequestFromJson(json);

@override final  String refreshToken;
@override final  String identityKey;

/// Create a copy of BridgeIdentityKeyRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BridgeIdentityKeyRequestCopyWith<_BridgeIdentityKeyRequest> get copyWith => __$BridgeIdentityKeyRequestCopyWithImpl<_BridgeIdentityKeyRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BridgeIdentityKeyRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BridgeIdentityKeyRequest&&(identical(other.refreshToken, refreshToken) || other.refreshToken == refreshToken)&&(identical(other.identityKey, identityKey) || other.identityKey == identityKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,refreshToken,identityKey);
}

@override
String toString() {
    return 'BridgeIdentityKeyRequest(refreshToken: $refreshToken, identityKey: $identityKey)';
}


}

/// @nodoc
abstract mixin class _$BridgeIdentityKeyRequestCopyWith<$Res> implements $BridgeIdentityKeyRequestCopyWith<$Res> {
  factory _$BridgeIdentityKeyRequestCopyWith(_BridgeIdentityKeyRequest value, $Res Function(_BridgeIdentityKeyRequest) _then) = __$BridgeIdentityKeyRequestCopyWithImpl;
@override @useResult
$Res call({
 String refreshToken, String identityKey
});




}
/// @nodoc
class __$BridgeIdentityKeyRequestCopyWithImpl<$Res>
    implements _$BridgeIdentityKeyRequestCopyWith<$Res> {
  __$BridgeIdentityKeyRequestCopyWithImpl(this._self, this._then);

  final _BridgeIdentityKeyRequest _self;
  final $Res Function(_BridgeIdentityKeyRequest) _then;

/// Create a copy of BridgeIdentityKeyRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? refreshToken = null,Object? identityKey = null,}) {
  return _then(_BridgeIdentityKeyRequest(
refreshToken: null == refreshToken ? _self.refreshToken : refreshToken // ignore: cast_nullable_to_non_nullable
as String,identityKey: null == identityKey ? _self.identityKey : identityKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
