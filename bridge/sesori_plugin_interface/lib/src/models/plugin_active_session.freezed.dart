// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'plugin_active_session.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PluginActiveSession {

 String get id;/// Whether the main agent itself works. A command it left running in the
/// background is not its work: it reports in [backgroundCommands].
 bool get mainAgentRunning; bool get awaitingInput; bool get isRetrying; List<String> get childSessionIds;/// Shell commands left running in the background while the main agent
/// does not run; empty while it runs.
 List<PluginBackgroundCommand> get backgroundCommands;
/// Create a copy of PluginActiveSession
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PluginActiveSessionCopyWith<PluginActiveSession> get copyWith => _$PluginActiveSessionCopyWithImpl<PluginActiveSession>(this as PluginActiveSession, _$identity);

  /// Serializes this PluginActiveSession to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PluginActiveSession;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginActiveSession&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.mainAgentRunning, _this.mainAgentRunning) || other.mainAgentRunning == _this.mainAgentRunning)&&(identical(other.awaitingInput, _this.awaitingInput) || other.awaitingInput == _this.awaitingInput)&&(identical(other.isRetrying, _this.isRetrying) || other.isRetrying == _this.isRetrying)&&const DeepCollectionEquality().equals(other.childSessionIds, _this.childSessionIds)&&const DeepCollectionEquality().equals(other.backgroundCommands, _this.backgroundCommands));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PluginActiveSession;
  return Object.hash(runtimeType,_this.id,_this.mainAgentRunning,_this.awaitingInput,_this.isRetrying,const DeepCollectionEquality().hash(_this.childSessionIds),const DeepCollectionEquality().hash(_this.backgroundCommands));
}

@override
String toString() {
  final _this = this as PluginActiveSession;
  return 'PluginActiveSession(id: ${_this.id}, mainAgentRunning: ${_this.mainAgentRunning}, awaitingInput: ${_this.awaitingInput}, isRetrying: ${_this.isRetrying}, childSessionIds: ${_this.childSessionIds}, backgroundCommands: ${_this.backgroundCommands})';
}


}

/// @nodoc
abstract mixin class $PluginActiveSessionCopyWith<$Res>  {
  factory $PluginActiveSessionCopyWith(PluginActiveSession value, $Res Function(PluginActiveSession) _then) = _$PluginActiveSessionCopyWithImpl;
@useResult
$Res call({
 String id, bool mainAgentRunning, bool awaitingInput, bool isRetrying, List<String> childSessionIds, List<PluginBackgroundCommand> backgroundCommands
});




}
/// @nodoc
class _$PluginActiveSessionCopyWithImpl<$Res>
    implements $PluginActiveSessionCopyWith<$Res> {
  _$PluginActiveSessionCopyWithImpl(this._self, this._then);

  final PluginActiveSession _self;
  final $Res Function(PluginActiveSession) _then;

/// Create a copy of PluginActiveSession
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? mainAgentRunning = null,Object? awaitingInput = null,Object? isRetrying = null,Object? childSessionIds = null,Object? backgroundCommands = null,}) {
  return _then(PluginActiveSession(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,mainAgentRunning: null == mainAgentRunning ? _self.mainAgentRunning : mainAgentRunning // ignore: cast_nullable_to_non_nullable
as bool,awaitingInput: null == awaitingInput ? _self.awaitingInput : awaitingInput // ignore: cast_nullable_to_non_nullable
as bool,isRetrying: null == isRetrying ? _self.isRetrying : isRetrying // ignore: cast_nullable_to_non_nullable
as bool,childSessionIds: null == childSessionIds ? _self.childSessionIds : childSessionIds // ignore: cast_nullable_to_non_nullable
as List<String>,backgroundCommands: null == backgroundCommands ? _self.backgroundCommands : backgroundCommands // ignore: cast_nullable_to_non_nullable
as List<PluginBackgroundCommand>,
  ));
}

}



/// @nodoc
@JsonSerializable(createFactory: false)

class _PluginActiveSession implements PluginActiveSession {
  const _PluginActiveSession({required this.id, this.mainAgentRunning = false, this.awaitingInput = false, this.isRetrying = false,  List<String> childSessionIds = const [],  List<PluginBackgroundCommand> backgroundCommands = const []}): _childSessionIds = childSessionIds,_backgroundCommands = backgroundCommands;
  

@override final  String id;
/// Whether the main agent itself works. A command it left running in the
/// background is not its work: it reports in [backgroundCommands].
@override@JsonKey() final  bool mainAgentRunning;
@override@JsonKey() final  bool awaitingInput;
@override@JsonKey() final  bool isRetrying;
 final  List<String> _childSessionIds;
@override@JsonKey() List<String> get childSessionIds {
  if (_childSessionIds is EqualUnmodifiableListView) return _childSessionIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_childSessionIds);
}

/// Shell commands left running in the background while the main agent
/// does not run; empty while it runs.
 final  List<PluginBackgroundCommand> _backgroundCommands;
/// Shell commands left running in the background while the main agent
/// does not run; empty while it runs.
@override@JsonKey() List<PluginBackgroundCommand> get backgroundCommands {
  if (_backgroundCommands is EqualUnmodifiableListView) return _backgroundCommands;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_backgroundCommands);
}


/// Create a copy of PluginActiveSession
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PluginActiveSessionCopyWith<_PluginActiveSession> get copyWith => __$PluginActiveSessionCopyWithImpl<_PluginActiveSession>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PluginActiveSessionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PluginActiveSession&&(identical(other.id, id) || other.id == id)&&(identical(other.mainAgentRunning, mainAgentRunning) || other.mainAgentRunning == mainAgentRunning)&&(identical(other.awaitingInput, awaitingInput) || other.awaitingInput == awaitingInput)&&(identical(other.isRetrying, isRetrying) || other.isRetrying == isRetrying)&&const DeepCollectionEquality().equals(other.childSessionIds, _childSessionIds)&&const DeepCollectionEquality().equals(other.backgroundCommands, _backgroundCommands));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,mainAgentRunning,awaitingInput,isRetrying,const DeepCollectionEquality().hash(_childSessionIds),const DeepCollectionEquality().hash(_backgroundCommands));
}

@override
String toString() {
    return 'PluginActiveSession(id: $id, mainAgentRunning: $mainAgentRunning, awaitingInput: $awaitingInput, isRetrying: $isRetrying, childSessionIds: $childSessionIds, backgroundCommands: $backgroundCommands)';
}


}

/// @nodoc
abstract mixin class _$PluginActiveSessionCopyWith<$Res> implements $PluginActiveSessionCopyWith<$Res> {
  factory _$PluginActiveSessionCopyWith(_PluginActiveSession value, $Res Function(_PluginActiveSession) _then) = __$PluginActiveSessionCopyWithImpl;
@override @useResult
$Res call({
 String id, bool mainAgentRunning, bool awaitingInput, bool isRetrying, List<String> childSessionIds, List<PluginBackgroundCommand> backgroundCommands
});




}
/// @nodoc
class __$PluginActiveSessionCopyWithImpl<$Res>
    implements _$PluginActiveSessionCopyWith<$Res> {
  __$PluginActiveSessionCopyWithImpl(this._self, this._then);

  final _PluginActiveSession _self;
  final $Res Function(_PluginActiveSession) _then;

/// Create a copy of PluginActiveSession
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? mainAgentRunning = null,Object? awaitingInput = null,Object? isRetrying = null,Object? childSessionIds = null,Object? backgroundCommands = null,}) {
  return _then(_PluginActiveSession(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,mainAgentRunning: null == mainAgentRunning ? _self.mainAgentRunning : mainAgentRunning // ignore: cast_nullable_to_non_nullable
as bool,awaitingInput: null == awaitingInput ? _self.awaitingInput : awaitingInput // ignore: cast_nullable_to_non_nullable
as bool,isRetrying: null == isRetrying ? _self.isRetrying : isRetrying // ignore: cast_nullable_to_non_nullable
as bool,childSessionIds: null == childSessionIds ? _self._childSessionIds : childSessionIds // ignore: cast_nullable_to_non_nullable
as List<String>,backgroundCommands: null == backgroundCommands ? _self._backgroundCommands : backgroundCommands // ignore: cast_nullable_to_non_nullable
as List<PluginBackgroundCommand>,
  ));
}


}

/// @nodoc
mixin _$PluginBackgroundCommand {

/// The harness's id for the command, opaque outside the plugin; what
/// `BackgroundCommandStopPluginApi.stopBackgroundCommand` takes.
 String get id;/// The command line, or null when the harness reports none.
 String? get command;/// When the plugin saw the command start, or null when unknown.
 DateTime? get startedAt;/// Whether `BackgroundCommandStopPluginApi.stopBackgroundCommand` can stop
/// this command alone.
 bool get stoppable;
/// Create a copy of PluginBackgroundCommand
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PluginBackgroundCommandCopyWith<PluginBackgroundCommand> get copyWith => _$PluginBackgroundCommandCopyWithImpl<PluginBackgroundCommand>(this as PluginBackgroundCommand, _$identity);

  /// Serializes this PluginBackgroundCommand to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PluginBackgroundCommand;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginBackgroundCommand&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.command, _this.command) || other.command == _this.command)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.stoppable, _this.stoppable) || other.stoppable == _this.stoppable));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PluginBackgroundCommand;
  return Object.hash(runtimeType,_this.id,_this.command,_this.startedAt,_this.stoppable);
}

@override
String toString() {
  final _this = this as PluginBackgroundCommand;
  return 'PluginBackgroundCommand(id: ${_this.id}, command: ${_this.command}, startedAt: ${_this.startedAt}, stoppable: ${_this.stoppable})';
}


}

/// @nodoc
abstract mixin class $PluginBackgroundCommandCopyWith<$Res>  {
  factory $PluginBackgroundCommandCopyWith(PluginBackgroundCommand value, $Res Function(PluginBackgroundCommand) _then) = _$PluginBackgroundCommandCopyWithImpl;
@useResult
$Res call({
 String id, String? command, DateTime? startedAt, bool stoppable
});




}
/// @nodoc
class _$PluginBackgroundCommandCopyWithImpl<$Res>
    implements $PluginBackgroundCommandCopyWith<$Res> {
  _$PluginBackgroundCommandCopyWithImpl(this._self, this._then);

  final PluginBackgroundCommand _self;
  final $Res Function(PluginBackgroundCommand) _then;

/// Create a copy of PluginBackgroundCommand
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? command = freezed,Object? startedAt = freezed,Object? stoppable = null,}) {
  return _then(PluginBackgroundCommand(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,stoppable: null == stoppable ? _self.stoppable : stoppable // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable(createFactory: false)

class _PluginBackgroundCommand implements PluginBackgroundCommand {
  const _PluginBackgroundCommand({required this.id, required this.command, required this.startedAt, required this.stoppable});
  

/// The harness's id for the command, opaque outside the plugin; what
/// `BackgroundCommandStopPluginApi.stopBackgroundCommand` takes.
@override final  String id;
/// The command line, or null when the harness reports none.
@override final  String? command;
/// When the plugin saw the command start, or null when unknown.
@override final  DateTime? startedAt;
/// Whether `BackgroundCommandStopPluginApi.stopBackgroundCommand` can stop
/// this command alone.
@override final  bool stoppable;

/// Create a copy of PluginBackgroundCommand
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PluginBackgroundCommandCopyWith<_PluginBackgroundCommand> get copyWith => __$PluginBackgroundCommandCopyWithImpl<_PluginBackgroundCommand>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PluginBackgroundCommandToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PluginBackgroundCommand&&(identical(other.id, id) || other.id == id)&&(identical(other.command, command) || other.command == command)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.stoppable, stoppable) || other.stoppable == stoppable));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,command,startedAt,stoppable);
}

@override
String toString() {
    return 'PluginBackgroundCommand(id: $id, command: $command, startedAt: $startedAt, stoppable: $stoppable)';
}


}

/// @nodoc
abstract mixin class _$PluginBackgroundCommandCopyWith<$Res> implements $PluginBackgroundCommandCopyWith<$Res> {
  factory _$PluginBackgroundCommandCopyWith(_PluginBackgroundCommand value, $Res Function(_PluginBackgroundCommand) _then) = __$PluginBackgroundCommandCopyWithImpl;
@override @useResult
$Res call({
 String id, String? command, DateTime? startedAt, bool stoppable
});




}
/// @nodoc
class __$PluginBackgroundCommandCopyWithImpl<$Res>
    implements _$PluginBackgroundCommandCopyWith<$Res> {
  __$PluginBackgroundCommandCopyWithImpl(this._self, this._then);

  final _PluginBackgroundCommand _self;
  final $Res Function(_PluginBackgroundCommand) _then;

/// Create a copy of PluginBackgroundCommand
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? command = freezed,Object? startedAt = freezed,Object? stoppable = null,}) {
  return _then(_PluginBackgroundCommand(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,stoppable: null == stoppable ? _self.stoppable : stoppable // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
