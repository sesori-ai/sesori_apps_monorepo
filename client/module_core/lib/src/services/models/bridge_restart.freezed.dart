// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bridge_restart.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BridgeRestart {

 String get bridgeId; RestartingApp get app; bool get slow;
/// Create a copy of BridgeRestart
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BridgeRestartCopyWith<BridgeRestart> get copyWith => _$BridgeRestartCopyWithImpl<BridgeRestart>(this as BridgeRestart, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BridgeRestart;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BridgeRestart&&(identical(other.bridgeId, _this.bridgeId) || other.bridgeId == _this.bridgeId)&&(identical(other.app, _this.app) || other.app == _this.app)&&(identical(other.slow, _this.slow) || other.slow == _this.slow));
}


@override
int get hashCode {
  final _this = this as BridgeRestart;
  return Object.hash(runtimeType,_this.bridgeId,_this.app,_this.slow);
}

@override
String toString() {
  final _this = this as BridgeRestart;
  return 'BridgeRestart(bridgeId: ${_this.bridgeId}, app: ${_this.app}, slow: ${_this.slow})';
}


}

/// @nodoc
abstract mixin class $BridgeRestartCopyWith<$Res>  {
  factory $BridgeRestartCopyWith(BridgeRestart value, $Res Function(BridgeRestart) _then) = _$BridgeRestartCopyWithImpl;
@useResult
$Res call({
 String bridgeId, RestartingApp app, bool slow
});




}
/// @nodoc
class _$BridgeRestartCopyWithImpl<$Res>
    implements $BridgeRestartCopyWith<$Res> {
  _$BridgeRestartCopyWithImpl(this._self, this._then);

  final BridgeRestart _self;
  final $Res Function(BridgeRestart) _then;

/// Create a copy of BridgeRestart
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bridgeId = null,Object? app = null,Object? slow = null,}) {
  return _then(BridgeRestart(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,app: null == app ? _self.app : app // ignore: cast_nullable_to_non_nullable
as RestartingApp,slow: null == slow ? _self.slow : slow // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc


class _BridgeRestart implements BridgeRestart {
  const _BridgeRestart({required this.bridgeId, required this.app, required this.slow});
  

@override final  String bridgeId;
@override final  RestartingApp app;
@override final  bool slow;

/// Create a copy of BridgeRestart
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BridgeRestartCopyWith<_BridgeRestart> get copyWith => __$BridgeRestartCopyWithImpl<_BridgeRestart>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BridgeRestart&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.app, app) || other.app == app)&&(identical(other.slow, slow) || other.slow == slow));
}


@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId,app,slow);
}

@override
String toString() {
    return 'BridgeRestart(bridgeId: $bridgeId, app: $app, slow: $slow)';
}


}

/// @nodoc
abstract mixin class _$BridgeRestartCopyWith<$Res> implements $BridgeRestartCopyWith<$Res> {
  factory _$BridgeRestartCopyWith(_BridgeRestart value, $Res Function(_BridgeRestart) _then) = __$BridgeRestartCopyWithImpl;
@override @useResult
$Res call({
 String bridgeId, RestartingApp app, bool slow
});




}
/// @nodoc
class __$BridgeRestartCopyWithImpl<$Res>
    implements _$BridgeRestartCopyWith<$Res> {
  __$BridgeRestartCopyWithImpl(this._self, this._then);

  final _BridgeRestart _self;
  final $Res Function(_BridgeRestart) _then;

/// Create a copy of BridgeRestart
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,Object? app = null,Object? slow = null,}) {
  return _then(_BridgeRestart(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,app: null == app ? _self.app : app // ignore: cast_nullable_to_non_nullable
as RestartingApp,slow: null == slow ? _self.slow : slow // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
