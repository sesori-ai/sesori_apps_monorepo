// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'secret_permission.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SecretTimePermissions {

 Map<String, SecretTimePermission> get byAgentId;
/// Create a copy of SecretTimePermissions
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SecretTimePermissionsCopyWith<SecretTimePermissions> get copyWith => _$SecretTimePermissionsCopyWithImpl<SecretTimePermissions>(this as SecretTimePermissions, _$identity);

  /// Serializes this SecretTimePermissions to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SecretTimePermissions;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SecretTimePermissions&&const DeepCollectionEquality().equals(other.byAgentId, _this.byAgentId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SecretTimePermissions;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.byAgentId));
}

@override
String toString() {
  final _this = this as SecretTimePermissions;
  return 'SecretTimePermissions(byAgentId: ${_this.byAgentId})';
}


}

/// @nodoc
abstract mixin class $SecretTimePermissionsCopyWith<$Res>  {
  factory $SecretTimePermissionsCopyWith(SecretTimePermissions value, $Res Function(SecretTimePermissions) _then) = _$SecretTimePermissionsCopyWithImpl;
@useResult
$Res call({
 Map<String, SecretTimePermission> byAgentId
});




}
/// @nodoc
class _$SecretTimePermissionsCopyWithImpl<$Res>
    implements $SecretTimePermissionsCopyWith<$Res> {
  _$SecretTimePermissionsCopyWithImpl(this._self, this._then);

  final SecretTimePermissions _self;
  final $Res Function(SecretTimePermissions) _then;

/// Create a copy of SecretTimePermissions
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? byAgentId = null,}) {
  return _then(SecretTimePermissions(
byAgentId: null == byAgentId ? _self.byAgentId : byAgentId // ignore: cast_nullable_to_non_nullable
as Map<String, SecretTimePermission>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SecretTimePermissions implements SecretTimePermissions {
  const _SecretTimePermissions({required  Map<String, SecretTimePermission> byAgentId}): _byAgentId = byAgentId;
  factory _SecretTimePermissions.fromJson(Map<String, dynamic> json) => _$SecretTimePermissionsFromJson(json);

 final  Map<String, SecretTimePermission> _byAgentId;
@override Map<String, SecretTimePermission> get byAgentId {
  if (_byAgentId is EqualUnmodifiableMapView) return _byAgentId;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_byAgentId);
}


/// Create a copy of SecretTimePermissions
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SecretTimePermissionsCopyWith<_SecretTimePermissions> get copyWith => __$SecretTimePermissionsCopyWithImpl<_SecretTimePermissions>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SecretTimePermissionsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SecretTimePermissions&&const DeepCollectionEquality().equals(other.byAgentId, _byAgentId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_byAgentId));
}

@override
String toString() {
    return 'SecretTimePermissions(byAgentId: $byAgentId)';
}


}

/// @nodoc
abstract mixin class _$SecretTimePermissionsCopyWith<$Res> implements $SecretTimePermissionsCopyWith<$Res> {
  factory _$SecretTimePermissionsCopyWith(_SecretTimePermissions value, $Res Function(_SecretTimePermissions) _then) = __$SecretTimePermissionsCopyWithImpl;
@override @useResult
$Res call({
 Map<String, SecretTimePermission> byAgentId
});




}
/// @nodoc
class __$SecretTimePermissionsCopyWithImpl<$Res>
    implements _$SecretTimePermissionsCopyWith<$Res> {
  __$SecretTimePermissionsCopyWithImpl(this._self, this._then);

  final _SecretTimePermissions _self;
  final $Res Function(_SecretTimePermissions) _then;

/// Create a copy of SecretTimePermissions
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? byAgentId = null,}) {
  return _then(_SecretTimePermissions(
byAgentId: null == byAgentId ? _self._byAgentId : byAgentId // ignore: cast_nullable_to_non_nullable
as Map<String, SecretTimePermission>,
  ));
}


}


/// @nodoc
mixin _$SecretTimePermission {

 int get from; int get until;/// When the bridge saw that it was over; null while it runs. An ended one
/// never runs again, whatever the clock says later.
 int? get endedAt;
/// Create a copy of SecretTimePermission
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SecretTimePermissionCopyWith<SecretTimePermission> get copyWith => _$SecretTimePermissionCopyWithImpl<SecretTimePermission>(this as SecretTimePermission, _$identity);

  /// Serializes this SecretTimePermission to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SecretTimePermission;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SecretTimePermission&&(identical(other.from, _this.from) || other.from == _this.from)&&(identical(other.until, _this.until) || other.until == _this.until)&&(identical(other.endedAt, _this.endedAt) || other.endedAt == _this.endedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SecretTimePermission;
  return Object.hash(runtimeType,_this.from,_this.until,_this.endedAt);
}

@override
String toString() {
  final _this = this as SecretTimePermission;
  return 'SecretTimePermission(from: ${_this.from}, until: ${_this.until}, endedAt: ${_this.endedAt})';
}


}

/// @nodoc
abstract mixin class $SecretTimePermissionCopyWith<$Res>  {
  factory $SecretTimePermissionCopyWith(SecretTimePermission value, $Res Function(SecretTimePermission) _then) = _$SecretTimePermissionCopyWithImpl;
@useResult
$Res call({
 int from, int until, int? endedAt
});




}
/// @nodoc
class _$SecretTimePermissionCopyWithImpl<$Res>
    implements $SecretTimePermissionCopyWith<$Res> {
  _$SecretTimePermissionCopyWithImpl(this._self, this._then);

  final SecretTimePermission _self;
  final $Res Function(SecretTimePermission) _then;

/// Create a copy of SecretTimePermission
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? from = null,Object? until = null,Object? endedAt = freezed,}) {
  return _then(SecretTimePermission(
from: null == from ? _self.from : from // ignore: cast_nullable_to_non_nullable
as int,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as int,endedAt: freezed == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SecretTimePermission implements SecretTimePermission {
  const _SecretTimePermission({required this.from, required this.until, required this.endedAt});
  factory _SecretTimePermission.fromJson(Map<String, dynamic> json) => _$SecretTimePermissionFromJson(json);

@override final  int from;
@override final  int until;
/// When the bridge saw that it was over; null while it runs. An ended one
/// never runs again, whatever the clock says later.
@override final  int? endedAt;

/// Create a copy of SecretTimePermission
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SecretTimePermissionCopyWith<_SecretTimePermission> get copyWith => __$SecretTimePermissionCopyWithImpl<_SecretTimePermission>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SecretTimePermissionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SecretTimePermission&&(identical(other.from, from) || other.from == from)&&(identical(other.until, until) || other.until == until)&&(identical(other.endedAt, endedAt) || other.endedAt == endedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,from,until,endedAt);
}

@override
String toString() {
    return 'SecretTimePermission(from: $from, until: $until, endedAt: $endedAt)';
}


}

/// @nodoc
abstract mixin class _$SecretTimePermissionCopyWith<$Res> implements $SecretTimePermissionCopyWith<$Res> {
  factory _$SecretTimePermissionCopyWith(_SecretTimePermission value, $Res Function(_SecretTimePermission) _then) = __$SecretTimePermissionCopyWithImpl;
@override @useResult
$Res call({
 int from, int until, int? endedAt
});




}
/// @nodoc
class __$SecretTimePermissionCopyWithImpl<$Res>
    implements _$SecretTimePermissionCopyWith<$Res> {
  __$SecretTimePermissionCopyWithImpl(this._self, this._then);

  final _SecretTimePermission _self;
  final $Res Function(_SecretTimePermission) _then;

/// Create a copy of SecretTimePermission
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? from = null,Object? until = null,Object? endedAt = freezed,}) {
  return _then(_SecretTimePermission(
from: null == from ? _self.from : from // ignore: cast_nullable_to_non_nullable
as int,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as int,endedAt: freezed == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
