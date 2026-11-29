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
  const DesktopRestartOfferReady({required this.update, required this.runningSessionCount, required this.busy});
  

 final  DesktopUpdateVersion update;
 final  int runningSessionCount;
 final  bool busy;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopRestartOfferReadyCopyWith<DesktopRestartOfferReady> get copyWith => _$DesktopRestartOfferReadyCopyWithImpl<DesktopRestartOfferReady>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartOfferReady&&(identical(other.update, update) || other.update == update)&&(identical(other.runningSessionCount, runningSessionCount) || other.runningSessionCount == runningSessionCount)&&(identical(other.busy, busy) || other.busy == busy));
}


@override
int get hashCode {
    return Object.hash(runtimeType,update,runningSessionCount,busy);
}

@override
String toString() {
    return 'DesktopRestartOfferState.ready(update: $update, runningSessionCount: $runningSessionCount, busy: $busy)';
}


}

/// @nodoc
abstract mixin class $DesktopRestartOfferReadyCopyWith<$Res> implements $DesktopRestartOfferStateCopyWith<$Res> {
  factory $DesktopRestartOfferReadyCopyWith(DesktopRestartOfferReady value, $Res Function(DesktopRestartOfferReady) _then) = _$DesktopRestartOfferReadyCopyWithImpl;
@useResult
$Res call({
 DesktopUpdateVersion update, int runningSessionCount, bool busy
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
@pragma('vm:prefer-inline') $Res call({Object? update = null,Object? runningSessionCount = null,Object? busy = null,}) {
  return _then(DesktopRestartOfferReady(
update: null == update ? _self.update : update // ignore: cast_nullable_to_non_nullable
as DesktopUpdateVersion,runningSessionCount: null == runningSessionCount ? _self.runningSessionCount : runningSessionCount // ignore: cast_nullable_to_non_nullable
as int,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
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
  const DesktopRestartOfferScheduled({required this.update, required this.runningSessionCount, required this.busy});
  

 final  DesktopUpdateVersion update;
 final  int runningSessionCount;
 final  bool busy;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopRestartOfferScheduledCopyWith<DesktopRestartOfferScheduled> get copyWith => _$DesktopRestartOfferScheduledCopyWithImpl<DesktopRestartOfferScheduled>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartOfferScheduled&&(identical(other.update, update) || other.update == update)&&(identical(other.runningSessionCount, runningSessionCount) || other.runningSessionCount == runningSessionCount)&&(identical(other.busy, busy) || other.busy == busy));
}


@override
int get hashCode {
    return Object.hash(runtimeType,update,runningSessionCount,busy);
}

@override
String toString() {
    return 'DesktopRestartOfferState.scheduled(update: $update, runningSessionCount: $runningSessionCount, busy: $busy)';
}


}

/// @nodoc
abstract mixin class $DesktopRestartOfferScheduledCopyWith<$Res> implements $DesktopRestartOfferStateCopyWith<$Res> {
  factory $DesktopRestartOfferScheduledCopyWith(DesktopRestartOfferScheduled value, $Res Function(DesktopRestartOfferScheduled) _then) = _$DesktopRestartOfferScheduledCopyWithImpl;
@useResult
$Res call({
 DesktopUpdateVersion update, int runningSessionCount, bool busy
});


$DesktopUpdateVersionCopyWith<$Res> get update;

}
/// @nodoc
class _$DesktopRestartOfferScheduledCopyWithImpl<$Res>
    implements $DesktopRestartOfferScheduledCopyWith<$Res> {
  _$DesktopRestartOfferScheduledCopyWithImpl(this._self, this._then);

  final DesktopRestartOfferScheduled _self;
  final $Res Function(DesktopRestartOfferScheduled) _then;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? update = null,Object? runningSessionCount = null,Object? busy = null,}) {
  return _then(DesktopRestartOfferScheduled(
update: null == update ? _self.update : update // ignore: cast_nullable_to_non_nullable
as DesktopUpdateVersion,runningSessionCount: null == runningSessionCount ? _self.runningSessionCount : runningSessionCount // ignore: cast_nullable_to_non_nullable
as int,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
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


class DesktopRestartOfferRestarting implements DesktopRestartOfferState {
  const DesktopRestartOfferRestarting({required this.update});
  

 final  DesktopUpdateVersion update;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopRestartOfferRestartingCopyWith<DesktopRestartOfferRestarting> get copyWith => _$DesktopRestartOfferRestartingCopyWithImpl<DesktopRestartOfferRestarting>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopRestartOfferRestarting&&(identical(other.update, update) || other.update == update));
}


@override
int get hashCode {
    return Object.hash(runtimeType,update);
}

@override
String toString() {
    return 'DesktopRestartOfferState.restarting(update: $update)';
}


}

/// @nodoc
abstract mixin class $DesktopRestartOfferRestartingCopyWith<$Res> implements $DesktopRestartOfferStateCopyWith<$Res> {
  factory $DesktopRestartOfferRestartingCopyWith(DesktopRestartOfferRestarting value, $Res Function(DesktopRestartOfferRestarting) _then) = _$DesktopRestartOfferRestartingCopyWithImpl;
@useResult
$Res call({
 DesktopUpdateVersion update
});


$DesktopUpdateVersionCopyWith<$Res> get update;

}
/// @nodoc
class _$DesktopRestartOfferRestartingCopyWithImpl<$Res>
    implements $DesktopRestartOfferRestartingCopyWith<$Res> {
  _$DesktopRestartOfferRestartingCopyWithImpl(this._self, this._then);

  final DesktopRestartOfferRestarting _self;
  final $Res Function(DesktopRestartOfferRestarting) _then;

/// Create a copy of DesktopRestartOfferState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? update = null,}) {
  return _then(DesktopRestartOfferRestarting(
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

// dart format on
