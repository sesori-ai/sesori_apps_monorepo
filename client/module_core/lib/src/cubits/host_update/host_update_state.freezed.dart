// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'host_update_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HostUpdateState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'HostUpdateState()';
}


}

/// @nodoc
class $HostUpdateStateCopyWith<$Res>  {
$HostUpdateStateCopyWith(HostUpdateState _, $Res Function(HostUpdateState) __);
}



/// @nodoc


class HostUpdateHidden implements HostUpdateState {
  const HostUpdateHidden();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateHidden);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'HostUpdateState.hidden()';
}


}




/// @nodoc


class HostUpdateBridgeTooOld implements HostUpdateState {
  const HostUpdateBridgeTooOld();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateBridgeTooOld);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'HostUpdateState.bridgeTooOld()';
}


}




/// @nodoc


class HostUpdateLoadFailed implements HostUpdateState {
  const HostUpdateLoadFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateLoadFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'HostUpdateState.loadFailed()';
}


}




/// @nodoc


class HostUpdateShown implements HostUpdateState {
  const HostUpdateShown({required this.status, required this.requesting, required this.notRestarted});
  

 final  HostUpdateStatus status;
 final  bool requesting;
 final  bool notRestarted;

/// Create a copy of HostUpdateState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostUpdateShownCopyWith<HostUpdateShown> get copyWith => _$HostUpdateShownCopyWithImpl<HostUpdateShown>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateShown&&(identical(other.status, status) || other.status == status)&&(identical(other.requesting, requesting) || other.requesting == requesting)&&(identical(other.notRestarted, notRestarted) || other.notRestarted == notRestarted));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,requesting,notRestarted);
}

@override
String toString() {
    return 'HostUpdateState.shown(status: $status, requesting: $requesting, notRestarted: $notRestarted)';
}


}

/// @nodoc
abstract mixin class $HostUpdateShownCopyWith<$Res> implements $HostUpdateStateCopyWith<$Res> {
  factory $HostUpdateShownCopyWith(HostUpdateShown value, $Res Function(HostUpdateShown) _then) = _$HostUpdateShownCopyWithImpl;
@useResult
$Res call({
 HostUpdateStatus status, bool requesting, bool notRestarted
});


$HostUpdateStatusCopyWith<$Res> get status;

}
/// @nodoc
class _$HostUpdateShownCopyWithImpl<$Res>
    implements $HostUpdateShownCopyWith<$Res> {
  _$HostUpdateShownCopyWithImpl(this._self, this._then);

  final HostUpdateShown _self;
  final $Res Function(HostUpdateShown) _then;

/// Create a copy of HostUpdateState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? status = null,Object? requesting = null,Object? notRestarted = null,}) {
  return _then(HostUpdateShown(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as HostUpdateStatus,requesting: null == requesting ? _self.requesting : requesting // ignore: cast_nullable_to_non_nullable
as bool,notRestarted: null == notRestarted ? _self.notRestarted : notRestarted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of HostUpdateState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HostUpdateStatusCopyWith<$Res> get status {
  
  return $HostUpdateStatusCopyWith<$Res>(_self.status, (value) {
    return _then(_self.copyWith(status: value));
  });
}
}

/// @nodoc


class HostUpdateRestarting implements HostUpdateState {
  const HostUpdateRestarting({required this.version, required this.stage, required this.slow});
  

 final  String version;
 final  HostRestartStage stage;
 final  bool slow;

/// Create a copy of HostUpdateState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostUpdateRestartingCopyWith<HostUpdateRestarting> get copyWith => _$HostUpdateRestartingCopyWithImpl<HostUpdateRestarting>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateRestarting&&(identical(other.version, version) || other.version == version)&&(identical(other.stage, stage) || other.stage == stage)&&(identical(other.slow, slow) || other.slow == slow));
}


@override
int get hashCode {
    return Object.hash(runtimeType,version,stage,slow);
}

@override
String toString() {
    return 'HostUpdateState.restarting(version: $version, stage: $stage, slow: $slow)';
}


}

/// @nodoc
abstract mixin class $HostUpdateRestartingCopyWith<$Res> implements $HostUpdateStateCopyWith<$Res> {
  factory $HostUpdateRestartingCopyWith(HostUpdateRestarting value, $Res Function(HostUpdateRestarting) _then) = _$HostUpdateRestartingCopyWithImpl;
@useResult
$Res call({
 String version, HostRestartStage stage, bool slow
});




}
/// @nodoc
class _$HostUpdateRestartingCopyWithImpl<$Res>
    implements $HostUpdateRestartingCopyWith<$Res> {
  _$HostUpdateRestartingCopyWithImpl(this._self, this._then);

  final HostUpdateRestarting _self;
  final $Res Function(HostUpdateRestarting) _then;

/// Create a copy of HostUpdateState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? version = null,Object? stage = null,Object? slow = null,}) {
  return _then(HostUpdateRestarting(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,stage: null == stage ? _self.stage : stage // ignore: cast_nullable_to_non_nullable
as HostRestartStage,slow: null == slow ? _self.slow : slow // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class HostUpdateUpdated implements HostUpdateState {
  const HostUpdateUpdated({required this.version});
  

 final  String version;

/// Create a copy of HostUpdateState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostUpdateUpdatedCopyWith<HostUpdateUpdated> get copyWith => _$HostUpdateUpdatedCopyWithImpl<HostUpdateUpdated>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateUpdated&&(identical(other.version, version) || other.version == version));
}


@override
int get hashCode {
    return Object.hash(runtimeType,version);
}

@override
String toString() {
    return 'HostUpdateState.updated(version: $version)';
}


}

/// @nodoc
abstract mixin class $HostUpdateUpdatedCopyWith<$Res> implements $HostUpdateStateCopyWith<$Res> {
  factory $HostUpdateUpdatedCopyWith(HostUpdateUpdated value, $Res Function(HostUpdateUpdated) _then) = _$HostUpdateUpdatedCopyWithImpl;
@useResult
$Res call({
 String version
});




}
/// @nodoc
class _$HostUpdateUpdatedCopyWithImpl<$Res>
    implements $HostUpdateUpdatedCopyWith<$Res> {
  _$HostUpdateUpdatedCopyWithImpl(this._self, this._then);

  final HostUpdateUpdated _self;
  final $Res Function(HostUpdateUpdated) _then;

/// Create a copy of HostUpdateState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? version = null,}) {
  return _then(HostUpdateUpdated(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
