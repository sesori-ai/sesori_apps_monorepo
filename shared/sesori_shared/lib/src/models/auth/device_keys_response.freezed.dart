// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'device_keys_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DeviceKeysResponse {

 List<DeviceKeySummary> get deviceKeys; bool get legacyClientsRefused;
/// Create a copy of DeviceKeysResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeviceKeysResponseCopyWith<DeviceKeysResponse> get copyWith => _$DeviceKeysResponseCopyWithImpl<DeviceKeysResponse>(this as DeviceKeysResponse, _$identity);

  /// Serializes this DeviceKeysResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DeviceKeysResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeviceKeysResponse&&const DeepCollectionEquality().equals(other.deviceKeys, _this.deviceKeys)&&(identical(other.legacyClientsRefused, _this.legacyClientsRefused) || other.legacyClientsRefused == _this.legacyClientsRefused));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DeviceKeysResponse;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.deviceKeys),_this.legacyClientsRefused);
}

@override
String toString() {
  final _this = this as DeviceKeysResponse;
  return 'DeviceKeysResponse(deviceKeys: ${_this.deviceKeys}, legacyClientsRefused: ${_this.legacyClientsRefused})';
}


}

/// @nodoc
abstract mixin class $DeviceKeysResponseCopyWith<$Res>  {
  factory $DeviceKeysResponseCopyWith(DeviceKeysResponse value, $Res Function(DeviceKeysResponse) _then) = _$DeviceKeysResponseCopyWithImpl;
@useResult
$Res call({
 List<DeviceKeySummary> deviceKeys, bool legacyClientsRefused
});




}
/// @nodoc
class _$DeviceKeysResponseCopyWithImpl<$Res>
    implements $DeviceKeysResponseCopyWith<$Res> {
  _$DeviceKeysResponseCopyWithImpl(this._self, this._then);

  final DeviceKeysResponse _self;
  final $Res Function(DeviceKeysResponse) _then;

/// Create a copy of DeviceKeysResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? deviceKeys = null,Object? legacyClientsRefused = null,}) {
  return _then(DeviceKeysResponse(
deviceKeys: null == deviceKeys ? _self.deviceKeys : deviceKeys // ignore: cast_nullable_to_non_nullable
as List<DeviceKeySummary>,legacyClientsRefused: null == legacyClientsRefused ? _self.legacyClientsRefused : legacyClientsRefused // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _DeviceKeysResponse implements DeviceKeysResponse {
  const _DeviceKeysResponse({required  List<DeviceKeySummary> deviceKeys, required this.legacyClientsRefused}): _deviceKeys = deviceKeys;
  factory _DeviceKeysResponse.fromJson(Map<String, dynamic> json) => _$DeviceKeysResponseFromJson(json);

 final  List<DeviceKeySummary> _deviceKeys;
@override List<DeviceKeySummary> get deviceKeys {
  if (_deviceKeys is EqualUnmodifiableListView) return _deviceKeys;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_deviceKeys);
}

@override final  bool legacyClientsRefused;

/// Create a copy of DeviceKeysResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeviceKeysResponseCopyWith<_DeviceKeysResponse> get copyWith => __$DeviceKeysResponseCopyWithImpl<_DeviceKeysResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DeviceKeysResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeviceKeysResponse&&const DeepCollectionEquality().equals(other.deviceKeys, _deviceKeys)&&(identical(other.legacyClientsRefused, legacyClientsRefused) || other.legacyClientsRefused == legacyClientsRefused));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_deviceKeys),legacyClientsRefused);
}

@override
String toString() {
    return 'DeviceKeysResponse(deviceKeys: $deviceKeys, legacyClientsRefused: $legacyClientsRefused)';
}


}

/// @nodoc
abstract mixin class _$DeviceKeysResponseCopyWith<$Res> implements $DeviceKeysResponseCopyWith<$Res> {
  factory _$DeviceKeysResponseCopyWith(_DeviceKeysResponse value, $Res Function(_DeviceKeysResponse) _then) = __$DeviceKeysResponseCopyWithImpl;
@override @useResult
$Res call({
 List<DeviceKeySummary> deviceKeys, bool legacyClientsRefused
});




}
/// @nodoc
class __$DeviceKeysResponseCopyWithImpl<$Res>
    implements _$DeviceKeysResponseCopyWith<$Res> {
  __$DeviceKeysResponseCopyWithImpl(this._self, this._then);

  final _DeviceKeysResponse _self;
  final $Res Function(_DeviceKeysResponse) _then;

/// Create a copy of DeviceKeysResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? deviceKeys = null,Object? legacyClientsRefused = null,}) {
  return _then(_DeviceKeysResponse(
deviceKeys: null == deviceKeys ? _self._deviceKeys : deviceKeys // ignore: cast_nullable_to_non_nullable
as List<DeviceKeySummary>,legacyClientsRefused: null == legacyClientsRefused ? _self.legacyClientsRefused : legacyClientsRefused // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$DeviceKeySummary {

 String get publicKey; DateTime get createdAt;
/// Create a copy of DeviceKeySummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeviceKeySummaryCopyWith<DeviceKeySummary> get copyWith => _$DeviceKeySummaryCopyWithImpl<DeviceKeySummary>(this as DeviceKeySummary, _$identity);

  /// Serializes this DeviceKeySummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DeviceKeySummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeviceKeySummary&&(identical(other.publicKey, _this.publicKey) || other.publicKey == _this.publicKey)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DeviceKeySummary;
  return Object.hash(runtimeType,_this.publicKey,_this.createdAt);
}

@override
String toString() {
  final _this = this as DeviceKeySummary;
  return 'DeviceKeySummary(publicKey: ${_this.publicKey}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $DeviceKeySummaryCopyWith<$Res>  {
  factory $DeviceKeySummaryCopyWith(DeviceKeySummary value, $Res Function(DeviceKeySummary) _then) = _$DeviceKeySummaryCopyWithImpl;
@useResult
$Res call({
 String publicKey, DateTime createdAt
});




}
/// @nodoc
class _$DeviceKeySummaryCopyWithImpl<$Res>
    implements $DeviceKeySummaryCopyWith<$Res> {
  _$DeviceKeySummaryCopyWithImpl(this._self, this._then);

  final DeviceKeySummary _self;
  final $Res Function(DeviceKeySummary) _then;

/// Create a copy of DeviceKeySummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? publicKey = null,Object? createdAt = null,}) {
  return _then(DeviceKeySummary(
publicKey: null == publicKey ? _self.publicKey : publicKey // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _DeviceKeySummary implements DeviceKeySummary {
  const _DeviceKeySummary({required this.publicKey, required this.createdAt});
  factory _DeviceKeySummary.fromJson(Map<String, dynamic> json) => _$DeviceKeySummaryFromJson(json);

@override final  String publicKey;
@override final  DateTime createdAt;

/// Create a copy of DeviceKeySummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeviceKeySummaryCopyWith<_DeviceKeySummary> get copyWith => __$DeviceKeySummaryCopyWithImpl<_DeviceKeySummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DeviceKeySummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeviceKeySummary&&(identical(other.publicKey, publicKey) || other.publicKey == publicKey)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,publicKey,createdAt);
}

@override
String toString() {
    return 'DeviceKeySummary(publicKey: $publicKey, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$DeviceKeySummaryCopyWith<$Res> implements $DeviceKeySummaryCopyWith<$Res> {
  factory _$DeviceKeySummaryCopyWith(_DeviceKeySummary value, $Res Function(_DeviceKeySummary) _then) = __$DeviceKeySummaryCopyWithImpl;
@override @useResult
$Res call({
 String publicKey, DateTime createdAt
});




}
/// @nodoc
class __$DeviceKeySummaryCopyWithImpl<$Res>
    implements _$DeviceKeySummaryCopyWith<$Res> {
  __$DeviceKeySummaryCopyWithImpl(this._self, this._then);

  final _DeviceKeySummary _self;
  final $Res Function(_DeviceKeySummary) _then;

/// Create a copy of DeviceKeySummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? publicKey = null,Object? createdAt = null,}) {
  return _then(_DeviceKeySummary(
publicKey: null == publicKey ? _self.publicKey : publicKey // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
