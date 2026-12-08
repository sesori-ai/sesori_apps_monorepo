// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_activity_info.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SessionActivityInfo {

 bool get mainAgentRunning; bool get awaitingInput;/// Running child sessions plus [backgroundCommands].
 int get backgroundTaskCount;/// Commands the session's agent left running after its turn ended.
 List<ActiveSessionBackgroundCommand> get backgroundCommands; bool get isRetrying;/// The shared [ActiveSessionRunningCalculator] rule, applied once where
/// this info is built.
 bool get isRunning; int? get lastUserActivityAt; int? get updatedAt;/// The bridge's send of this session into another, from any device; null
/// when it sends none.
 SessionSending? get sending;
/// Create a copy of SessionActivityInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionActivityInfoCopyWith<SessionActivityInfo> get copyWith => _$SessionActivityInfoCopyWithImpl<SessionActivityInfo>(this as SessionActivityInfo, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SessionActivityInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionActivityInfo&&(identical(other.mainAgentRunning, _this.mainAgentRunning) || other.mainAgentRunning == _this.mainAgentRunning)&&(identical(other.awaitingInput, _this.awaitingInput) || other.awaitingInput == _this.awaitingInput)&&(identical(other.backgroundTaskCount, _this.backgroundTaskCount) || other.backgroundTaskCount == _this.backgroundTaskCount)&&const DeepCollectionEquality().equals(other.backgroundCommands, _this.backgroundCommands)&&(identical(other.isRetrying, _this.isRetrying) || other.isRetrying == _this.isRetrying)&&(identical(other.isRunning, _this.isRunning) || other.isRunning == _this.isRunning)&&(identical(other.lastUserActivityAt, _this.lastUserActivityAt) || other.lastUserActivityAt == _this.lastUserActivityAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.sending, _this.sending) || other.sending == _this.sending));
}


@override
int get hashCode {
  final _this = this as SessionActivityInfo;
  return Object.hash(runtimeType,_this.mainAgentRunning,_this.awaitingInput,_this.backgroundTaskCount,const DeepCollectionEquality().hash(_this.backgroundCommands),_this.isRetrying,_this.isRunning,_this.lastUserActivityAt,_this.updatedAt,_this.sending);
}

@override
String toString() {
  final _this = this as SessionActivityInfo;
  return 'SessionActivityInfo(mainAgentRunning: ${_this.mainAgentRunning}, awaitingInput: ${_this.awaitingInput}, backgroundTaskCount: ${_this.backgroundTaskCount}, backgroundCommands: ${_this.backgroundCommands}, isRetrying: ${_this.isRetrying}, isRunning: ${_this.isRunning}, lastUserActivityAt: ${_this.lastUserActivityAt}, updatedAt: ${_this.updatedAt}, sending: ${_this.sending})';
}


}

/// @nodoc
abstract mixin class $SessionActivityInfoCopyWith<$Res>  {
  factory $SessionActivityInfoCopyWith(SessionActivityInfo value, $Res Function(SessionActivityInfo) _then) = _$SessionActivityInfoCopyWithImpl;
@useResult
$Res call({
 bool mainAgentRunning, bool awaitingInput, int backgroundTaskCount, List<ActiveSessionBackgroundCommand> backgroundCommands, bool isRetrying, bool isRunning, int? lastUserActivityAt, int? updatedAt, SessionSending? sending
});




}
/// @nodoc
class _$SessionActivityInfoCopyWithImpl<$Res>
    implements $SessionActivityInfoCopyWith<$Res> {
  _$SessionActivityInfoCopyWithImpl(this._self, this._then);

  final SessionActivityInfo _self;
  final $Res Function(SessionActivityInfo) _then;

/// Create a copy of SessionActivityInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mainAgentRunning = null,Object? awaitingInput = null,Object? backgroundTaskCount = null,Object? backgroundCommands = null,Object? isRetrying = null,Object? isRunning = null,Object? lastUserActivityAt = freezed,Object? updatedAt = freezed,Object? sending = freezed,}) {
  return _then(SessionActivityInfo(
mainAgentRunning: null == mainAgentRunning ? _self.mainAgentRunning : mainAgentRunning // ignore: cast_nullable_to_non_nullable
as bool,awaitingInput: null == awaitingInput ? _self.awaitingInput : awaitingInput // ignore: cast_nullable_to_non_nullable
as bool,backgroundTaskCount: null == backgroundTaskCount ? _self.backgroundTaskCount : backgroundTaskCount // ignore: cast_nullable_to_non_nullable
as int,backgroundCommands: null == backgroundCommands ? _self.backgroundCommands : backgroundCommands // ignore: cast_nullable_to_non_nullable
as List<ActiveSessionBackgroundCommand>,isRetrying: null == isRetrying ? _self.isRetrying : isRetrying // ignore: cast_nullable_to_non_nullable
as bool,isRunning: null == isRunning ? _self.isRunning : isRunning // ignore: cast_nullable_to_non_nullable
as bool,lastUserActivityAt: freezed == lastUserActivityAt ? _self.lastUserActivityAt : lastUserActivityAt // ignore: cast_nullable_to_non_nullable
as int?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int?,sending: freezed == sending ? _self.sending : sending // ignore: cast_nullable_to_non_nullable
as SessionSending?,
  ));
}

}



/// @nodoc


class _SessionActivityInfo implements SessionActivityInfo {
  const _SessionActivityInfo({this.mainAgentRunning = false, this.awaitingInput = false, this.backgroundTaskCount = 0,  List<ActiveSessionBackgroundCommand> backgroundCommands = const [], this.isRetrying = false, required this.isRunning, required this.lastUserActivityAt, required this.updatedAt, required this.sending}): _backgroundCommands = backgroundCommands;
  

@override@JsonKey() final  bool mainAgentRunning;
@override@JsonKey() final  bool awaitingInput;
/// Running child sessions plus [backgroundCommands].
@override@JsonKey() final  int backgroundTaskCount;
/// Commands the session's agent left running after its turn ended.
 final  List<ActiveSessionBackgroundCommand> _backgroundCommands;
/// Commands the session's agent left running after its turn ended.
@override@JsonKey() List<ActiveSessionBackgroundCommand> get backgroundCommands {
  if (_backgroundCommands is EqualUnmodifiableListView) return _backgroundCommands;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_backgroundCommands);
}

@override@JsonKey() final  bool isRetrying;
/// The shared [ActiveSessionRunningCalculator] rule, applied once where
/// this info is built.
@override final  bool isRunning;
@override final  int? lastUserActivityAt;
@override final  int? updatedAt;
/// The bridge's send of this session into another, from any device; null
/// when it sends none.
@override final  SessionSending? sending;

/// Create a copy of SessionActivityInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionActivityInfoCopyWith<_SessionActivityInfo> get copyWith => __$SessionActivityInfoCopyWithImpl<_SessionActivityInfo>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionActivityInfo&&(identical(other.mainAgentRunning, mainAgentRunning) || other.mainAgentRunning == mainAgentRunning)&&(identical(other.awaitingInput, awaitingInput) || other.awaitingInput == awaitingInput)&&(identical(other.backgroundTaskCount, backgroundTaskCount) || other.backgroundTaskCount == backgroundTaskCount)&&const DeepCollectionEquality().equals(other.backgroundCommands, _backgroundCommands)&&(identical(other.isRetrying, isRetrying) || other.isRetrying == isRetrying)&&(identical(other.isRunning, isRunning) || other.isRunning == isRunning)&&(identical(other.lastUserActivityAt, lastUserActivityAt) || other.lastUserActivityAt == lastUserActivityAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.sending, sending) || other.sending == sending));
}


@override
int get hashCode {
    return Object.hash(runtimeType,mainAgentRunning,awaitingInput,backgroundTaskCount,const DeepCollectionEquality().hash(_backgroundCommands),isRetrying,isRunning,lastUserActivityAt,updatedAt,sending);
}

@override
String toString() {
    return 'SessionActivityInfo(mainAgentRunning: $mainAgentRunning, awaitingInput: $awaitingInput, backgroundTaskCount: $backgroundTaskCount, backgroundCommands: $backgroundCommands, isRetrying: $isRetrying, isRunning: $isRunning, lastUserActivityAt: $lastUserActivityAt, updatedAt: $updatedAt, sending: $sending)';
}


}

/// @nodoc
abstract mixin class _$SessionActivityInfoCopyWith<$Res> implements $SessionActivityInfoCopyWith<$Res> {
  factory _$SessionActivityInfoCopyWith(_SessionActivityInfo value, $Res Function(_SessionActivityInfo) _then) = __$SessionActivityInfoCopyWithImpl;
@override @useResult
$Res call({
 bool mainAgentRunning, bool awaitingInput, int backgroundTaskCount, List<ActiveSessionBackgroundCommand> backgroundCommands, bool isRetrying, bool isRunning, int? lastUserActivityAt, int? updatedAt, SessionSending? sending
});




}
/// @nodoc
class __$SessionActivityInfoCopyWithImpl<$Res>
    implements _$SessionActivityInfoCopyWith<$Res> {
  __$SessionActivityInfoCopyWithImpl(this._self, this._then);

  final _SessionActivityInfo _self;
  final $Res Function(_SessionActivityInfo) _then;

/// Create a copy of SessionActivityInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mainAgentRunning = null,Object? awaitingInput = null,Object? backgroundTaskCount = null,Object? backgroundCommands = null,Object? isRetrying = null,Object? isRunning = null,Object? lastUserActivityAt = freezed,Object? updatedAt = freezed,Object? sending = freezed,}) {
  return _then(_SessionActivityInfo(
mainAgentRunning: null == mainAgentRunning ? _self.mainAgentRunning : mainAgentRunning // ignore: cast_nullable_to_non_nullable
as bool,awaitingInput: null == awaitingInput ? _self.awaitingInput : awaitingInput // ignore: cast_nullable_to_non_nullable
as bool,backgroundTaskCount: null == backgroundTaskCount ? _self.backgroundTaskCount : backgroundTaskCount // ignore: cast_nullable_to_non_nullable
as int,backgroundCommands: null == backgroundCommands ? _self._backgroundCommands : backgroundCommands // ignore: cast_nullable_to_non_nullable
as List<ActiveSessionBackgroundCommand>,isRetrying: null == isRetrying ? _self.isRetrying : isRetrying // ignore: cast_nullable_to_non_nullable
as bool,isRunning: null == isRunning ? _self.isRunning : isRunning // ignore: cast_nullable_to_non_nullable
as bool,lastUserActivityAt: freezed == lastUserActivityAt ? _self.lastUserActivityAt : lastUserActivityAt // ignore: cast_nullable_to_non_nullable
as int?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int?,sending: freezed == sending ? _self.sending : sending // ignore: cast_nullable_to_non_nullable
as SessionSending?,
  ));
}


}

// dart format on
