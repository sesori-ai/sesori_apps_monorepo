// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'host_restart.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HostRestart {

 String get bridgeId; String get version;
/// Create a copy of HostRestart
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostRestartCopyWith<HostRestart> get copyWith => _$HostRestartCopyWithImpl<HostRestart>(this as HostRestart, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HostRestart;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HostRestart&&(identical(other.bridgeId, _this.bridgeId) || other.bridgeId == _this.bridgeId)&&(identical(other.version, _this.version) || other.version == _this.version));
}


@override
int get hashCode {
  final _this = this as HostRestart;
  return Object.hash(runtimeType,_this.bridgeId,_this.version);
}

@override
String toString() {
  final _this = this as HostRestart;
  return 'HostRestart(bridgeId: ${_this.bridgeId}, version: ${_this.version})';
}


}

/// @nodoc
abstract mixin class $HostRestartCopyWith<$Res>  {
  factory $HostRestartCopyWith(HostRestart value, $Res Function(HostRestart) _then) = _$HostRestartCopyWithImpl;
@useResult
$Res call({
 String bridgeId, String version
});




}
/// @nodoc
class _$HostRestartCopyWithImpl<$Res>
    implements $HostRestartCopyWith<$Res> {
  _$HostRestartCopyWithImpl(this._self, this._then);

  final HostRestart _self;
  final $Res Function(HostRestart) _then;

/// Create a copy of HostRestart
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bridgeId = null,Object? version = null,}) {
  return _then(_self.copyWith(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc


class HostRestartRunning implements HostRestart {
  const HostRestartRunning({required this.bridgeId, required this.version, required this.stage});
  

@override final  String bridgeId;
@override final  String version;
 final  HostRestartStage stage;

/// Create a copy of HostRestart
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostRestartRunningCopyWith<HostRestartRunning> get copyWith => _$HostRestartRunningCopyWithImpl<HostRestartRunning>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostRestartRunning&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.version, version) || other.version == version)&&(identical(other.stage, stage) || other.stage == stage));
}


@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId,version,stage);
}

@override
String toString() {
    return 'HostRestart.running(bridgeId: $bridgeId, version: $version, stage: $stage)';
}


}

/// @nodoc
abstract mixin class $HostRestartRunningCopyWith<$Res> implements $HostRestartCopyWith<$Res> {
  factory $HostRestartRunningCopyWith(HostRestartRunning value, $Res Function(HostRestartRunning) _then) = _$HostRestartRunningCopyWithImpl;
@override @useResult
$Res call({
 String bridgeId, String version, HostRestartStage stage
});




}
/// @nodoc
class _$HostRestartRunningCopyWithImpl<$Res>
    implements $HostRestartRunningCopyWith<$Res> {
  _$HostRestartRunningCopyWithImpl(this._self, this._then);

  final HostRestartRunning _self;
  final $Res Function(HostRestartRunning) _then;

/// Create a copy of HostRestart
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,Object? version = null,Object? stage = null,}) {
  return _then(HostRestartRunning(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,stage: null == stage ? _self.stage : stage // ignore: cast_nullable_to_non_nullable
as HostRestartStage,
  ));
}


}

/// @nodoc


class HostRestartUpdated implements HostRestart {
  const HostRestartUpdated({required this.bridgeId, required this.version});
  

@override final  String bridgeId;
@override final  String version;

/// Create a copy of HostRestart
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostRestartUpdatedCopyWith<HostRestartUpdated> get copyWith => _$HostRestartUpdatedCopyWithImpl<HostRestartUpdated>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostRestartUpdated&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.version, version) || other.version == version));
}


@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId,version);
}

@override
String toString() {
    return 'HostRestart.updated(bridgeId: $bridgeId, version: $version)';
}


}

/// @nodoc
abstract mixin class $HostRestartUpdatedCopyWith<$Res> implements $HostRestartCopyWith<$Res> {
  factory $HostRestartUpdatedCopyWith(HostRestartUpdated value, $Res Function(HostRestartUpdated) _then) = _$HostRestartUpdatedCopyWithImpl;
@override @useResult
$Res call({
 String bridgeId, String version
});




}
/// @nodoc
class _$HostRestartUpdatedCopyWithImpl<$Res>
    implements $HostRestartUpdatedCopyWith<$Res> {
  _$HostRestartUpdatedCopyWithImpl(this._self, this._then);

  final HostRestartUpdated _self;
  final $Res Function(HostRestartUpdated) _then;

/// Create a copy of HostRestart
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,Object? version = null,}) {
  return _then(HostRestartUpdated(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class HostRestartNotRestarted implements HostRestart {
  const HostRestartNotRestarted({required this.bridgeId, required this.version});
  

@override final  String bridgeId;
@override final  String version;

/// Create a copy of HostRestart
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostRestartNotRestartedCopyWith<HostRestartNotRestarted> get copyWith => _$HostRestartNotRestartedCopyWithImpl<HostRestartNotRestarted>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostRestartNotRestarted&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.version, version) || other.version == version));
}


@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId,version);
}

@override
String toString() {
    return 'HostRestart.notRestarted(bridgeId: $bridgeId, version: $version)';
}


}

/// @nodoc
abstract mixin class $HostRestartNotRestartedCopyWith<$Res> implements $HostRestartCopyWith<$Res> {
  factory $HostRestartNotRestartedCopyWith(HostRestartNotRestarted value, $Res Function(HostRestartNotRestarted) _then) = _$HostRestartNotRestartedCopyWithImpl;
@override @useResult
$Res call({
 String bridgeId, String version
});




}
/// @nodoc
class _$HostRestartNotRestartedCopyWithImpl<$Res>
    implements $HostRestartNotRestartedCopyWith<$Res> {
  _$HostRestartNotRestartedCopyWithImpl(this._self, this._then);

  final HostRestartNotRestarted _self;
  final $Res Function(HostRestartNotRestarted) _then;

/// Create a copy of HostRestart
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,Object? version = null,}) {
  return _then(HostRestartNotRestarted(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
