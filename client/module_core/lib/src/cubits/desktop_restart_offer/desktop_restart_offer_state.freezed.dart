// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'desktop_restart_offer_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DesktopRestartOfferState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartOfferState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DesktopRestartOfferState()';
}


}

/// @nodoc
class $DesktopRestartOfferStateCopyWith<$Res>  {
$DesktopRestartOfferStateCopyWith(DesktopRestartOfferState _, $Res Function(DesktopRestartOfferState) __);
}



/// @nodoc


class DesktopRestartOfferHidden implements DesktopRestartOfferState {
  const DesktopRestartOfferHidden();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartOfferHidden);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DesktopRestartOfferState.hidden()';
}


}




/// @nodoc


class DesktopRestartOfferReady implements DesktopRestartOfferState {
  const DesktopRestartOfferReady({required this.update, required this.runningSessionCount, required this.busy, required this.notRestarted, required this.lossAware});
  

 final  DesktopUpdateVersion update;
 final  int runningSessionCount;
 final  bool busy;
 final  bool notRestarted;
 final  bool lossAware;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopRestartOfferReadyCopyWith<DesktopRestartOfferReady> get copyWith => _$DesktopRestartOfferReadyCopyWithImpl<DesktopRestartOfferReady>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartOfferReady&&(identical(other.update, update) || other.update == update)&&(identical(other.runningSessionCount, runningSessionCount) || other.runningSessionCount == runningSessionCount)&&(identical(other.busy, busy) || other.busy == busy)&&(identical(other.notRestarted, notRestarted) || other.notRestarted == notRestarted)&&(identical(other.lossAware, lossAware) || other.lossAware == lossAware));
}


@override
int get hashCode {
    return Object.hash(runtimeType,update,runningSessionCount,busy,notRestarted,lossAware);
}

@override
String toString() {
    return 'DesktopRestartOfferState.ready(update: $update, runningSessionCount: $runningSessionCount, busy: $busy, notRestarted: $notRestarted, lossAware: $lossAware)';
}


}

/// @nodoc
abstract mixin class $DesktopRestartOfferReadyCopyWith<$Res> implements $DesktopRestartOfferStateCopyWith<$Res> {
  factory $DesktopRestartOfferReadyCopyWith(DesktopRestartOfferReady value, $Res Function(DesktopRestartOfferReady) _then) = _$DesktopRestartOfferReadyCopyWithImpl;
@useResult
$Res call({
 DesktopUpdateVersion update, int runningSessionCount, bool busy, bool notRestarted, bool lossAware
});


$DesktopUpdateVersionCopyWith<$Res> get update;

}
/// @nodoc
class _$DesktopRestartOfferReadyCopyWithImpl<$Res>
    implements $DesktopRestartOfferReadyCopyWith<$Res> {
  _$DesktopRestartOfferReadyCopyWithImpl(this._self, this._then);

  final DesktopRestartOfferReady _self;
  final $Res Function(DesktopRestartOfferReady) _then;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? update = null,Object? runningSessionCount = null,Object? busy = null,Object? notRestarted = null,Object? lossAware = null,}) {
  return _then(DesktopRestartOfferReady(
update: null == update ? _self.update : update // ignore: cast_nullable_to_non_nullable
as DesktopUpdateVersion,runningSessionCount: null == runningSessionCount ? _self.runningSessionCount : runningSessionCount // ignore: cast_nullable_to_non_nullable
as int,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,notRestarted: null == notRestarted ? _self.notRestarted : notRestarted // ignore: cast_nullable_to_non_nullable
as bool,lossAware: null == lossAware ? _self.lossAware : lossAware // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DesktopUpdateVersionCopyWith<$Res> get update {
  
  return $DesktopUpdateVersionCopyWith<$Res>(_self.update, (value) {
    return _then(_self.copyWith(update: value));
  });
}
}

/// @nodoc


class DesktopRestartOfferScheduled implements DesktopRestartOfferState {
  const DesktopRestartOfferScheduled({required this.update, required this.waitingFor, required this.runningSessionCount, required this.busy, required this.lossAware});
  

 final  DesktopUpdateVersion update;
 final  RestartWait? waitingFor;
 final  int runningSessionCount;
 final  bool busy;
 final  bool lossAware;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopRestartOfferScheduledCopyWith<DesktopRestartOfferScheduled> get copyWith => _$DesktopRestartOfferScheduledCopyWithImpl<DesktopRestartOfferScheduled>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartOfferScheduled&&(identical(other.update, update) || other.update == update)&&(identical(other.waitingFor, waitingFor) || other.waitingFor == waitingFor)&&(identical(other.runningSessionCount, runningSessionCount) || other.runningSessionCount == runningSessionCount)&&(identical(other.busy, busy) || other.busy == busy)&&(identical(other.lossAware, lossAware) || other.lossAware == lossAware));
}


@override
int get hashCode {
    return Object.hash(runtimeType,update,waitingFor,runningSessionCount,busy,lossAware);
}

@override
String toString() {
    return 'DesktopRestartOfferState.scheduled(update: $update, waitingFor: $waitingFor, runningSessionCount: $runningSessionCount, busy: $busy, lossAware: $lossAware)';
}


}

/// @nodoc
abstract mixin class $DesktopRestartOfferScheduledCopyWith<$Res> implements $DesktopRestartOfferStateCopyWith<$Res> {
  factory $DesktopRestartOfferScheduledCopyWith(DesktopRestartOfferScheduled value, $Res Function(DesktopRestartOfferScheduled) _then) = _$DesktopRestartOfferScheduledCopyWithImpl;
@useResult
$Res call({
 DesktopUpdateVersion update, RestartWait? waitingFor, int runningSessionCount, bool busy, bool lossAware
});


$DesktopUpdateVersionCopyWith<$Res> get update;$RestartWaitCopyWith<$Res>? get waitingFor;

}
/// @nodoc
class _$DesktopRestartOfferScheduledCopyWithImpl<$Res>
    implements $DesktopRestartOfferScheduledCopyWith<$Res> {
  _$DesktopRestartOfferScheduledCopyWithImpl(this._self, this._then);

  final DesktopRestartOfferScheduled _self;
  final $Res Function(DesktopRestartOfferScheduled) _then;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? update = null,Object? waitingFor = freezed,Object? runningSessionCount = null,Object? busy = null,Object? lossAware = null,}) {
  return _then(DesktopRestartOfferScheduled(
update: null == update ? _self.update : update // ignore: cast_nullable_to_non_nullable
as DesktopUpdateVersion,waitingFor: freezed == waitingFor ? _self.waitingFor : waitingFor // ignore: cast_nullable_to_non_nullable
as RestartWait?,runningSessionCount: null == runningSessionCount ? _self.runningSessionCount : runningSessionCount // ignore: cast_nullable_to_non_nullable
as int,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,lossAware: null == lossAware ? _self.lossAware : lossAware // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DesktopUpdateVersionCopyWith<$Res> get update {
  
  return $DesktopUpdateVersionCopyWith<$Res>(_self.update, (value) {
    return _then(_self.copyWith(update: value));
  });
}/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RestartWaitCopyWith<$Res>? get waitingFor {
    if (_self.waitingFor == null) {
    return null;
  }

  return $RestartWaitCopyWith<$Res>(_self.waitingFor!, (value) {
    return _then(_self.copyWith(waitingFor: value));
  });
}
}

/// @nodoc


class DesktopRestartOfferRestarting implements DesktopRestartOfferState {
  const DesktopRestartOfferRestarting({required this.update, required this.stage, required this.slow});
  

 final  DesktopUpdateVersion update;
 final  DesktopRestartStage stage;
 final  bool slow;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopRestartOfferRestartingCopyWith<DesktopRestartOfferRestarting> get copyWith => _$DesktopRestartOfferRestartingCopyWithImpl<DesktopRestartOfferRestarting>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartOfferRestarting&&(identical(other.update, update) || other.update == update)&&(identical(other.stage, stage) || other.stage == stage)&&(identical(other.slow, slow) || other.slow == slow));
}


@override
int get hashCode {
    return Object.hash(runtimeType,update,stage,slow);
}

@override
String toString() {
    return 'DesktopRestartOfferState.restarting(update: $update, stage: $stage, slow: $slow)';
}


}

/// @nodoc
abstract mixin class $DesktopRestartOfferRestartingCopyWith<$Res> implements $DesktopRestartOfferStateCopyWith<$Res> {
  factory $DesktopRestartOfferRestartingCopyWith(DesktopRestartOfferRestarting value, $Res Function(DesktopRestartOfferRestarting) _then) = _$DesktopRestartOfferRestartingCopyWithImpl;
@useResult
$Res call({
 DesktopUpdateVersion update, DesktopRestartStage stage, bool slow
});


$DesktopUpdateVersionCopyWith<$Res> get update;$DesktopRestartStageCopyWith<$Res> get stage;

}
/// @nodoc
class _$DesktopRestartOfferRestartingCopyWithImpl<$Res>
    implements $DesktopRestartOfferRestartingCopyWith<$Res> {
  _$DesktopRestartOfferRestartingCopyWithImpl(this._self, this._then);

  final DesktopRestartOfferRestarting _self;
  final $Res Function(DesktopRestartOfferRestarting) _then;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? update = null,Object? stage = null,Object? slow = null,}) {
  return _then(DesktopRestartOfferRestarting(
update: null == update ? _self.update : update // ignore: cast_nullable_to_non_nullable
as DesktopUpdateVersion,stage: null == stage ? _self.stage : stage // ignore: cast_nullable_to_non_nullable
as DesktopRestartStage,slow: null == slow ? _self.slow : slow // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DesktopUpdateVersionCopyWith<$Res> get update {
  
  return $DesktopUpdateVersionCopyWith<$Res>(_self.update, (value) {
    return _then(_self.copyWith(update: value));
  });
}/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DesktopRestartStageCopyWith<$Res> get stage {
  
  return $DesktopRestartStageCopyWith<$Res>(_self.stage, (value) {
    return _then(_self.copyWith(stage: value));
  });
}
}

/// @nodoc


class DesktopRestartOfferUpdated implements DesktopRestartOfferState {
  const DesktopRestartOfferUpdated({required this.update});
  

 final  DesktopUpdateVersion update;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopRestartOfferUpdatedCopyWith<DesktopRestartOfferUpdated> get copyWith => _$DesktopRestartOfferUpdatedCopyWithImpl<DesktopRestartOfferUpdated>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartOfferUpdated&&(identical(other.update, update) || other.update == update));
}


@override
int get hashCode {
    return Object.hash(runtimeType,update);
}

@override
String toString() {
    return 'DesktopRestartOfferState.updated(update: $update)';
}


}

/// @nodoc
abstract mixin class $DesktopRestartOfferUpdatedCopyWith<$Res> implements $DesktopRestartOfferStateCopyWith<$Res> {
  factory $DesktopRestartOfferUpdatedCopyWith(DesktopRestartOfferUpdated value, $Res Function(DesktopRestartOfferUpdated) _then) = _$DesktopRestartOfferUpdatedCopyWithImpl;
@useResult
$Res call({
 DesktopUpdateVersion update
});


$DesktopUpdateVersionCopyWith<$Res> get update;

}
/// @nodoc
class _$DesktopRestartOfferUpdatedCopyWithImpl<$Res>
    implements $DesktopRestartOfferUpdatedCopyWith<$Res> {
  _$DesktopRestartOfferUpdatedCopyWithImpl(this._self, this._then);

  final DesktopRestartOfferUpdated _self;
  final $Res Function(DesktopRestartOfferUpdated) _then;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? update = null,}) {
  return _then(DesktopRestartOfferUpdated(
update: null == update ? _self.update : update // ignore: cast_nullable_to_non_nullable
as DesktopUpdateVersion,
  ));
}

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DesktopUpdateVersionCopyWith<$Res> get update {
  
  return $DesktopUpdateVersionCopyWith<$Res>(_self.update, (value) {
    return _then(_self.copyWith(update: value));
  });
}
}

/// @nodoc
mixin _$DesktopRestartStage {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartStage);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DesktopRestartStage()';
}


}

/// @nodoc
class $DesktopRestartStageCopyWith<$Res>  {
$DesktopRestartStageCopyWith(DesktopRestartStage _, $Res Function(DesktopRestartStage) __);
}



/// @nodoc


class DesktopRestartStopping implements DesktopRestartStage {
  const DesktopRestartStopping({required this.runningSessionCount, required this.commandCount});
  

 final  int runningSessionCount;
 final  int commandCount;

/// Create a copy of DesktopRestartStage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopRestartStoppingCopyWith<DesktopRestartStopping> get copyWith => _$DesktopRestartStoppingCopyWithImpl<DesktopRestartStopping>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartStopping&&(identical(other.runningSessionCount, runningSessionCount) || other.runningSessionCount == runningSessionCount)&&(identical(other.commandCount, commandCount) || other.commandCount == commandCount));
}


@override
int get hashCode {
    return Object.hash(runtimeType,runningSessionCount,commandCount);
}

@override
String toString() {
    return 'DesktopRestartStage.stopping(runningSessionCount: $runningSessionCount, commandCount: $commandCount)';
}


}

/// @nodoc
abstract mixin class $DesktopRestartStoppingCopyWith<$Res> implements $DesktopRestartStageCopyWith<$Res> {
  factory $DesktopRestartStoppingCopyWith(DesktopRestartStopping value, $Res Function(DesktopRestartStopping) _then) = _$DesktopRestartStoppingCopyWithImpl;
@useResult
$Res call({
 int runningSessionCount, int commandCount
});




}
/// @nodoc
class _$DesktopRestartStoppingCopyWithImpl<$Res>
    implements $DesktopRestartStoppingCopyWith<$Res> {
  _$DesktopRestartStoppingCopyWithImpl(this._self, this._then);

  final DesktopRestartStopping _self;
  final $Res Function(DesktopRestartStopping) _then;

/// Create a copy of DesktopRestartStage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? runningSessionCount = null,Object? commandCount = null,}) {
  return _then(DesktopRestartStopping(
runningSessionCount: null == runningSessionCount ? _self.runningSessionCount : runningSessionCount // ignore: cast_nullable_to_non_nullable
as int,commandCount: null == commandCount ? _self.commandCount : commandCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class DesktopRestartInstalling implements DesktopRestartStage {
  const DesktopRestartInstalling();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartInstalling);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DesktopRestartStage.installing()';
}


}




/// @nodoc


class DesktopRestartReconnecting implements DesktopRestartStage {
  const DesktopRestartReconnecting();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartReconnecting);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DesktopRestartStage.reconnecting()';
}


}




// dart format on
