// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'stored_bridge_restart.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StoredBridgeRestart {

 String get bridgeId; RestartingApp get app; DateTime get startedAt;
/// Create a copy of StoredBridgeRestart
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoredBridgeRestartCopyWith<StoredBridgeRestart> get copyWith => _$StoredBridgeRestartCopyWithImpl<StoredBridgeRestart>(this as StoredBridgeRestart, _$identity);

  /// Serializes this StoredBridgeRestart to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as StoredBridgeRestart;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoredBridgeRestart&&(identical(other.bridgeId, _this.bridgeId) || other.bridgeId == _this.bridgeId)&&(identical(other.app, _this.app) || other.app == _this.app)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StoredBridgeRestart;
  return Object.hash(runtimeType,_this.bridgeId,_this.app,_this.startedAt);
}

@override
String toString() {
  final _this = this as StoredBridgeRestart;
  return 'StoredBridgeRestart(bridgeId: ${_this.bridgeId}, app: ${_this.app}, startedAt: ${_this.startedAt})';
}


}

/// @nodoc
abstract mixin class $StoredBridgeRestartCopyWith<$Res>  {
  factory $StoredBridgeRestartCopyWith(StoredBridgeRestart value, $Res Function(StoredBridgeRestart) _then) = _$StoredBridgeRestartCopyWithImpl;
@useResult
$Res call({
 String bridgeId, RestartingApp app, DateTime startedAt
});




}
/// @nodoc
class _$StoredBridgeRestartCopyWithImpl<$Res>
    implements $StoredBridgeRestartCopyWith<$Res> {
  _$StoredBridgeRestartCopyWithImpl(this._self, this._then);

  final StoredBridgeRestart _self;
  final $Res Function(StoredBridgeRestart) _then;

/// Create a copy of StoredBridgeRestart
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bridgeId = null,Object? app = null,Object? startedAt = null,}) {
  return _then(StoredBridgeRestart(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,app: null == app ? _self.app : app // ignore: cast_nullable_to_non_nullable
as RestartingApp,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _StoredBridgeRestart implements StoredBridgeRestart {
  const _StoredBridgeRestart({required this.bridgeId, required this.app, required this.startedAt});
  factory _StoredBridgeRestart.fromJson(Map<String, dynamic> json) => _$StoredBridgeRestartFromJson(json);

@override final  String bridgeId;
@override final  RestartingApp app;
@override final  DateTime startedAt;

/// Create a copy of StoredBridgeRestart
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StoredBridgeRestartCopyWith<_StoredBridgeRestart> get copyWith => __$StoredBridgeRestartCopyWithImpl<_StoredBridgeRestart>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StoredBridgeRestartToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StoredBridgeRestart&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.app, app) || other.app == app)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId,app,startedAt);
}

@override
String toString() {
    return 'StoredBridgeRestart(bridgeId: $bridgeId, app: $app, startedAt: $startedAt)';
}


}

/// @nodoc
abstract mixin class _$StoredBridgeRestartCopyWith<$Res> implements $StoredBridgeRestartCopyWith<$Res> {
  factory _$StoredBridgeRestartCopyWith(_StoredBridgeRestart value, $Res Function(_StoredBridgeRestart) _then) = __$StoredBridgeRestartCopyWithImpl;
@override @useResult
$Res call({
 String bridgeId, RestartingApp app, DateTime startedAt
});




}
/// @nodoc
class __$StoredBridgeRestartCopyWithImpl<$Res>
    implements _$StoredBridgeRestartCopyWith<$Res> {
  __$StoredBridgeRestartCopyWithImpl(this._self, this._then);

  final _StoredBridgeRestart _self;
  final $Res Function(_StoredBridgeRestart) _then;

/// Create a copy of StoredBridgeRestart
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,Object? app = null,Object? startedAt = null,}) {
  return _then(_StoredBridgeRestart(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,app: null == app ? _self.app : app // ignore: cast_nullable_to_non_nullable
as RestartingApp,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
