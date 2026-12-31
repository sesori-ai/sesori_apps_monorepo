// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'connection_overlay_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ConnectionOverlayState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ConnectionOverlayState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ConnectionOverlayState()';
}


}

/// @nodoc
class $ConnectionOverlayStateCopyWith<$Res>  {
$ConnectionOverlayStateCopyWith(ConnectionOverlayState _, $Res Function(ConnectionOverlayState) __);
}



/// @nodoc


class ConnectionOverlayHidden implements ConnectionOverlayState {
  const ConnectionOverlayHidden({required this.connected});
  

 final  bool connected;

/// Create a copy of ConnectionOverlayState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConnectionOverlayHiddenCopyWith<ConnectionOverlayHidden> get copyWith => _$ConnectionOverlayHiddenCopyWithImpl<ConnectionOverlayHidden>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ConnectionOverlayHidden&&(identical(other.connected, connected) || other.connected == connected));
}


@override
int get hashCode {
    return Object.hash(runtimeType,connected);
}

@override
String toString() {
    return 'ConnectionOverlayState.hidden(connected: $connected)';
}


}

/// @nodoc
abstract mixin class $ConnectionOverlayHiddenCopyWith<$Res> implements $ConnectionOverlayStateCopyWith<$Res> {
  factory $ConnectionOverlayHiddenCopyWith(ConnectionOverlayHidden value, $Res Function(ConnectionOverlayHidden) _then) = _$ConnectionOverlayHiddenCopyWithImpl;
@useResult
$Res call({
 bool connected
});




}
/// @nodoc
class _$ConnectionOverlayHiddenCopyWithImpl<$Res>
    implements $ConnectionOverlayHiddenCopyWith<$Res> {
  _$ConnectionOverlayHiddenCopyWithImpl(this._self, this._then);

  final ConnectionOverlayHidden _self;
  final $Res Function(ConnectionOverlayHidden) _then;

/// Create a copy of ConnectionOverlayState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? connected = null,}) {
  return _then(ConnectionOverlayHidden(
connected: null == connected ? _self.connected : connected // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class ConnectionOverlayReconnecting implements ConnectionOverlayState {
  const ConnectionOverlayReconnecting();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ConnectionOverlayReconnecting);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ConnectionOverlayState.reconnecting()';
}


}




/// @nodoc


class ConnectionOverlayConnectionLost implements ConnectionOverlayState {
  const ConnectionOverlayConnectionLost({required this.reason});
  

 final  ConnectionLostReason reason;

/// Create a copy of ConnectionOverlayState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConnectionOverlayConnectionLostCopyWith<ConnectionOverlayConnectionLost> get copyWith => _$ConnectionOverlayConnectionLostCopyWithImpl<ConnectionOverlayConnectionLost>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ConnectionOverlayConnectionLost&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'ConnectionOverlayState.connectionLost(reason: $reason)';
}


}

/// @nodoc
abstract mixin class $ConnectionOverlayConnectionLostCopyWith<$Res> implements $ConnectionOverlayStateCopyWith<$Res> {
  factory $ConnectionOverlayConnectionLostCopyWith(ConnectionOverlayConnectionLost value, $Res Function(ConnectionOverlayConnectionLost) _then) = _$ConnectionOverlayConnectionLostCopyWithImpl;
@useResult
$Res call({
 ConnectionLostReason reason
});




}
/// @nodoc
class _$ConnectionOverlayConnectionLostCopyWithImpl<$Res>
    implements $ConnectionOverlayConnectionLostCopyWith<$Res> {
  _$ConnectionOverlayConnectionLostCopyWithImpl(this._self, this._then);

  final ConnectionOverlayConnectionLost _self;
  final $Res Function(ConnectionOverlayConnectionLost) _then;

/// Create a copy of ConnectionOverlayState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,}) {
  return _then(ConnectionOverlayConnectionLost(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as ConnectionLostReason,
  ));
}


}

/// @nodoc


class ConnectionOverlayBridgeOffline implements ConnectionOverlayState {
  const ConnectionOverlayBridgeOffline();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ConnectionOverlayBridgeOffline);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ConnectionOverlayState.bridgeOffline()';
}


}




/// @nodoc


class ConnectionOverlayBridgeRestarting implements ConnectionOverlayState {
  const ConnectionOverlayBridgeRestarting({required this.computerName, required this.app, required this.step});
  

 final  String computerName;
 final  RestartingApp app;
 final  BridgeRestartStep step;

/// Create a copy of ConnectionOverlayState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConnectionOverlayBridgeRestartingCopyWith<ConnectionOverlayBridgeRestarting> get copyWith => _$ConnectionOverlayBridgeRestartingCopyWithImpl<ConnectionOverlayBridgeRestarting>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ConnectionOverlayBridgeRestarting&&(identical(other.computerName, computerName) || other.computerName == computerName)&&(identical(other.app, app) || other.app == app)&&(identical(other.step, step) || other.step == step));
}


@override
int get hashCode {
    return Object.hash(runtimeType,computerName,app,step);
}

@override
String toString() {
    return 'ConnectionOverlayState.bridgeRestarting(computerName: $computerName, app: $app, step: $step)';
}


}

/// @nodoc
abstract mixin class $ConnectionOverlayBridgeRestartingCopyWith<$Res> implements $ConnectionOverlayStateCopyWith<$Res> {
  factory $ConnectionOverlayBridgeRestartingCopyWith(ConnectionOverlayBridgeRestarting value, $Res Function(ConnectionOverlayBridgeRestarting) _then) = _$ConnectionOverlayBridgeRestartingCopyWithImpl;
@useResult
$Res call({
 String computerName, RestartingApp app, BridgeRestartStep step
});




}
/// @nodoc
class _$ConnectionOverlayBridgeRestartingCopyWithImpl<$Res>
    implements $ConnectionOverlayBridgeRestartingCopyWith<$Res> {
  _$ConnectionOverlayBridgeRestartingCopyWithImpl(this._self, this._then);

  final ConnectionOverlayBridgeRestarting _self;
  final $Res Function(ConnectionOverlayBridgeRestarting) _then;

/// Create a copy of ConnectionOverlayState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? computerName = null,Object? app = null,Object? step = null,}) {
  return _then(ConnectionOverlayBridgeRestarting(
computerName: null == computerName ? _self.computerName : computerName // ignore: cast_nullable_to_non_nullable
as String,app: null == app ? _self.app : app // ignore: cast_nullable_to_non_nullable
as RestartingApp,step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as BridgeRestartStep,
  ));
}


}

// dart format on
