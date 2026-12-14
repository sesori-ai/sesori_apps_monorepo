// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_setup_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriSetupRequest {

 String get profileName; String get pluginId;/// The added harness account the orchestrator runs on, or null for the
/// computer's own login.
 String? get accountId;
/// Create a copy of SesoriSetupRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSetupRequestCopyWith<SesoriSetupRequest> get copyWith => _$SesoriSetupRequestCopyWithImpl<SesoriSetupRequest>(this as SesoriSetupRequest, _$identity);

  /// Serializes this SesoriSetupRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriSetupRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSetupRequest&&(identical(other.profileName, _this.profileName) || other.profileName == _this.profileName)&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriSetupRequest;
  return Object.hash(runtimeType,_this.profileName,_this.pluginId,_this.accountId);
}

@override
String toString() {
  final _this = this as SesoriSetupRequest;
  return 'SesoriSetupRequest(profileName: ${_this.profileName}, pluginId: ${_this.pluginId}, accountId: ${_this.accountId})';
}


}

/// @nodoc
abstract mixin class $SesoriSetupRequestCopyWith<$Res>  {
  factory $SesoriSetupRequestCopyWith(SesoriSetupRequest value, $Res Function(SesoriSetupRequest) _then) = _$SesoriSetupRequestCopyWithImpl;
@useResult
$Res call({
 String profileName, String pluginId, String? accountId
});




}
/// @nodoc
class _$SesoriSetupRequestCopyWithImpl<$Res>
    implements $SesoriSetupRequestCopyWith<$Res> {
  _$SesoriSetupRequestCopyWithImpl(this._self, this._then);

  final SesoriSetupRequest _self;
  final $Res Function(SesoriSetupRequest) _then;

/// Create a copy of SesoriSetupRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? profileName = null,Object? pluginId = null,Object? accountId = freezed,}) {
  return _then(SesoriSetupRequest(
profileName: null == profileName ? _self.profileName : profileName // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriSetupRequest implements SesoriSetupRequest {
  const _SesoriSetupRequest({required this.profileName, required this.pluginId, required this.accountId});
  factory _SesoriSetupRequest.fromJson(Map<String, dynamic> json) => _$SesoriSetupRequestFromJson(json);

@override final  String profileName;
@override final  String pluginId;
/// The added harness account the orchestrator runs on, or null for the
/// computer's own login.
@override final  String? accountId;

/// Create a copy of SesoriSetupRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriSetupRequestCopyWith<_SesoriSetupRequest> get copyWith => __$SesoriSetupRequestCopyWithImpl<_SesoriSetupRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriSetupRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriSetupRequest&&(identical(other.profileName, profileName) || other.profileName == profileName)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.accountId, accountId) || other.accountId == accountId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,profileName,pluginId,accountId);
}

@override
String toString() {
    return 'SesoriSetupRequest(profileName: $profileName, pluginId: $pluginId, accountId: $accountId)';
}


}

/// @nodoc
abstract mixin class _$SesoriSetupRequestCopyWith<$Res> implements $SesoriSetupRequestCopyWith<$Res> {
  factory _$SesoriSetupRequestCopyWith(_SesoriSetupRequest value, $Res Function(_SesoriSetupRequest) _then) = __$SesoriSetupRequestCopyWithImpl;
@override @useResult
$Res call({
 String profileName, String pluginId, String? accountId
});




}
/// @nodoc
class __$SesoriSetupRequestCopyWithImpl<$Res>
    implements _$SesoriSetupRequestCopyWith<$Res> {
  __$SesoriSetupRequestCopyWithImpl(this._self, this._then);

  final _SesoriSetupRequest _self;
  final $Res Function(_SesoriSetupRequest) _then;

/// Create a copy of SesoriSetupRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? profileName = null,Object? pluginId = null,Object? accountId = freezed,}) {
  return _then(_SesoriSetupRequest(
profileName: null == profileName ? _self.profileName : profileName // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
