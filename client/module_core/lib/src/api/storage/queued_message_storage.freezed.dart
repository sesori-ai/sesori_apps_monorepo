// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'queued_message_storage.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StoredQueuedMessages {

 Map<String, List<StoredQueuedMessage>> get sessions;
/// Create a copy of StoredQueuedMessages
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoredQueuedMessagesCopyWith<StoredQueuedMessages> get copyWith => _$StoredQueuedMessagesCopyWithImpl<StoredQueuedMessages>(this as StoredQueuedMessages, _$identity);

  /// Serializes this StoredQueuedMessages to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as StoredQueuedMessages;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoredQueuedMessages&&const DeepCollectionEquality().equals(other.sessions, _this.sessions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StoredQueuedMessages;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.sessions));
}

@override
String toString() {
  final _this = this as StoredQueuedMessages;
  return 'StoredQueuedMessages(sessions: ${_this.sessions})';
}


}

/// @nodoc
abstract mixin class $StoredQueuedMessagesCopyWith<$Res>  {
  factory $StoredQueuedMessagesCopyWith(StoredQueuedMessages value, $Res Function(StoredQueuedMessages) _then) = _$StoredQueuedMessagesCopyWithImpl;
@useResult
$Res call({
 Map<String, List<StoredQueuedMessage>> sessions
});




}
/// @nodoc
class _$StoredQueuedMessagesCopyWithImpl<$Res>
    implements $StoredQueuedMessagesCopyWith<$Res> {
  _$StoredQueuedMessagesCopyWithImpl(this._self, this._then);

  final StoredQueuedMessages _self;
  final $Res Function(StoredQueuedMessages) _then;

/// Create a copy of StoredQueuedMessages
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessions = null,}) {
  return _then(StoredQueuedMessages(
sessions: null == sessions ? _self.sessions : sessions // ignore: cast_nullable_to_non_nullable
as Map<String, List<StoredQueuedMessage>>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _StoredQueuedMessages implements StoredQueuedMessages {
  const _StoredQueuedMessages({required  Map<String, List<StoredQueuedMessage>> sessions}): _sessions = sessions;
  factory _StoredQueuedMessages.fromJson(Map<String, dynamic> json) => _$StoredQueuedMessagesFromJson(json);

 final  Map<String, List<StoredQueuedMessage>> _sessions;
@override Map<String, List<StoredQueuedMessage>> get sessions {
  if (_sessions is EqualUnmodifiableMapView) return _sessions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_sessions);
}


/// Create a copy of StoredQueuedMessages
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StoredQueuedMessagesCopyWith<_StoredQueuedMessages> get copyWith => __$StoredQueuedMessagesCopyWithImpl<_StoredQueuedMessages>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StoredQueuedMessagesToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StoredQueuedMessages&&const DeepCollectionEquality().equals(other.sessions, _sessions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_sessions));
}

@override
String toString() {
    return 'StoredQueuedMessages(sessions: $sessions)';
}


}

/// @nodoc
abstract mixin class _$StoredQueuedMessagesCopyWith<$Res> implements $StoredQueuedMessagesCopyWith<$Res> {
  factory _$StoredQueuedMessagesCopyWith(_StoredQueuedMessages value, $Res Function(_StoredQueuedMessages) _then) = __$StoredQueuedMessagesCopyWithImpl;
@override @useResult
$Res call({
 Map<String, List<StoredQueuedMessage>> sessions
});




}
/// @nodoc
class __$StoredQueuedMessagesCopyWithImpl<$Res>
    implements _$StoredQueuedMessagesCopyWith<$Res> {
  __$StoredQueuedMessagesCopyWithImpl(this._self, this._then);

  final _StoredQueuedMessages _self;
  final $Res Function(_StoredQueuedMessages) _then;

/// Create a copy of StoredQueuedMessages
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessions = null,}) {
  return _then(_StoredQueuedMessages(
sessions: null == sessions ? _self._sessions : sessions // ignore: cast_nullable_to_non_nullable
as Map<String, List<StoredQueuedMessage>>,
  ));
}


}


/// @nodoc
mixin _$StoredQueuedMessage {

 String get promptId; String get text; bool get dictated; String? get command; CommandSource? get commandSource; String? get agent; AgentModel? get agentModel; bool get fastMode;/// How many attachments it was sent with. They are not stored.
 int get attachmentCount;/// When the user pressed Send, in epoch milliseconds.
 int get queuedAt;/// When it first left the app, in epoch milliseconds; null while it never
/// did.
 int? get firstSentAt;/// Whether the bridge accepted it before its harness stopped working and
/// dropped it.
 bool get accepted;/// Whether the bridge was asked to drop it and gave no clear answer.
 bool get removalUnclear;
/// Create a copy of StoredQueuedMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoredQueuedMessageCopyWith<StoredQueuedMessage> get copyWith => _$StoredQueuedMessageCopyWithImpl<StoredQueuedMessage>(this as StoredQueuedMessage, _$identity);

  /// Serializes this StoredQueuedMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as StoredQueuedMessage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoredQueuedMessage&&(identical(other.promptId, _this.promptId) || other.promptId == _this.promptId)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.dictated, _this.dictated) || other.dictated == _this.dictated)&&(identical(other.command, _this.command) || other.command == _this.command)&&(identical(other.commandSource, _this.commandSource) || other.commandSource == _this.commandSource)&&(identical(other.agent, _this.agent) || other.agent == _this.agent)&&(identical(other.agentModel, _this.agentModel) || other.agentModel == _this.agentModel)&&(identical(other.fastMode, _this.fastMode) || other.fastMode == _this.fastMode)&&(identical(other.attachmentCount, _this.attachmentCount) || other.attachmentCount == _this.attachmentCount)&&(identical(other.queuedAt, _this.queuedAt) || other.queuedAt == _this.queuedAt)&&(identical(other.firstSentAt, _this.firstSentAt) || other.firstSentAt == _this.firstSentAt)&&(identical(other.accepted, _this.accepted) || other.accepted == _this.accepted)&&(identical(other.removalUnclear, _this.removalUnclear) || other.removalUnclear == _this.removalUnclear));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StoredQueuedMessage;
  return Object.hash(runtimeType,_this.promptId,_this.text,_this.dictated,_this.command,_this.commandSource,_this.agent,_this.agentModel,_this.fastMode,_this.attachmentCount,_this.queuedAt,_this.firstSentAt,_this.accepted,_this.removalUnclear);
}

@override
String toString() {
  final _this = this as StoredQueuedMessage;
  return 'StoredQueuedMessage(promptId: ${_this.promptId}, text: ${_this.text}, dictated: ${_this.dictated}, command: ${_this.command}, commandSource: ${_this.commandSource}, agent: ${_this.agent}, agentModel: ${_this.agentModel}, fastMode: ${_this.fastMode}, attachmentCount: ${_this.attachmentCount}, queuedAt: ${_this.queuedAt}, firstSentAt: ${_this.firstSentAt}, accepted: ${_this.accepted}, removalUnclear: ${_this.removalUnclear})';
}


}

/// @nodoc
abstract mixin class $StoredQueuedMessageCopyWith<$Res>  {
  factory $StoredQueuedMessageCopyWith(StoredQueuedMessage value, $Res Function(StoredQueuedMessage) _then) = _$StoredQueuedMessageCopyWithImpl;
@useResult
$Res call({
 String promptId, String text, bool dictated, String? command, CommandSource? commandSource, String? agent, AgentModel? agentModel, bool fastMode, int attachmentCount, int queuedAt, int? firstSentAt, bool accepted, bool removalUnclear
});


$AgentModelCopyWith<$Res>? get agentModel;

}
/// @nodoc
class _$StoredQueuedMessageCopyWithImpl<$Res>
    implements $StoredQueuedMessageCopyWith<$Res> {
  _$StoredQueuedMessageCopyWithImpl(this._self, this._then);

  final StoredQueuedMessage _self;
  final $Res Function(StoredQueuedMessage) _then;

/// Create a copy of StoredQueuedMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? promptId = null,Object? text = null,Object? dictated = null,Object? command = freezed,Object? commandSource = freezed,Object? agent = freezed,Object? agentModel = freezed,Object? fastMode = null,Object? attachmentCount = null,Object? queuedAt = null,Object? firstSentAt = freezed,Object? accepted = null,Object? removalUnclear = null,}) {
  return _then(StoredQueuedMessage(
promptId: null == promptId ? _self.promptId : promptId // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,dictated: null == dictated ? _self.dictated : dictated // ignore: cast_nullable_to_non_nullable
as bool,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,commandSource: freezed == commandSource ? _self.commandSource : commandSource // ignore: cast_nullable_to_non_nullable
as CommandSource?,agent: freezed == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as String?,agentModel: freezed == agentModel ? _self.agentModel : agentModel // ignore: cast_nullable_to_non_nullable
as AgentModel?,fastMode: null == fastMode ? _self.fastMode : fastMode // ignore: cast_nullable_to_non_nullable
as bool,attachmentCount: null == attachmentCount ? _self.attachmentCount : attachmentCount // ignore: cast_nullable_to_non_nullable
as int,queuedAt: null == queuedAt ? _self.queuedAt : queuedAt // ignore: cast_nullable_to_non_nullable
as int,firstSentAt: freezed == firstSentAt ? _self.firstSentAt : firstSentAt // ignore: cast_nullable_to_non_nullable
as int?,accepted: null == accepted ? _self.accepted : accepted // ignore: cast_nullable_to_non_nullable
as bool,removalUnclear: null == removalUnclear ? _self.removalUnclear : removalUnclear // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of StoredQueuedMessage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AgentModelCopyWith<$Res>? get agentModel {
    if (_self.agentModel == null) {
    return null;
  }

  return $AgentModelCopyWith<$Res>(_self.agentModel!, (value) {
    return _then(_self.copyWith(agentModel: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _StoredQueuedMessage implements StoredQueuedMessage {
  const _StoredQueuedMessage({required this.promptId, required this.text, required this.dictated, required this.command, required this.commandSource, required this.agent, required this.agentModel, required this.fastMode, required this.attachmentCount, required this.queuedAt, required this.firstSentAt, this.accepted = false, this.removalUnclear = false});
  factory _StoredQueuedMessage.fromJson(Map<String, dynamic> json) => _$StoredQueuedMessageFromJson(json);

@override final  String promptId;
@override final  String text;
@override final  bool dictated;
@override final  String? command;
@override final  CommandSource? commandSource;
@override final  String? agent;
@override final  AgentModel? agentModel;
@override final  bool fastMode;
/// How many attachments it was sent with. They are not stored.
@override final  int attachmentCount;
/// When the user pressed Send, in epoch milliseconds.
@override final  int queuedAt;
/// When it first left the app, in epoch milliseconds; null while it never
/// did.
@override final  int? firstSentAt;
/// Whether the bridge accepted it before its harness stopped working and
/// dropped it.
@override@JsonKey() final  bool accepted;
/// Whether the bridge was asked to drop it and gave no clear answer.
@override@JsonKey() final  bool removalUnclear;

/// Create a copy of StoredQueuedMessage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StoredQueuedMessageCopyWith<_StoredQueuedMessage> get copyWith => __$StoredQueuedMessageCopyWithImpl<_StoredQueuedMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StoredQueuedMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StoredQueuedMessage&&(identical(other.promptId, promptId) || other.promptId == promptId)&&(identical(other.text, text) || other.text == text)&&(identical(other.dictated, dictated) || other.dictated == dictated)&&(identical(other.command, command) || other.command == command)&&(identical(other.commandSource, commandSource) || other.commandSource == commandSource)&&(identical(other.agent, agent) || other.agent == agent)&&(identical(other.agentModel, agentModel) || other.agentModel == agentModel)&&(identical(other.fastMode, fastMode) || other.fastMode == fastMode)&&(identical(other.attachmentCount, attachmentCount) || other.attachmentCount == attachmentCount)&&(identical(other.queuedAt, queuedAt) || other.queuedAt == queuedAt)&&(identical(other.firstSentAt, firstSentAt) || other.firstSentAt == firstSentAt)&&(identical(other.accepted, accepted) || other.accepted == accepted)&&(identical(other.removalUnclear, removalUnclear) || other.removalUnclear == removalUnclear));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,promptId,text,dictated,command,commandSource,agent,agentModel,fastMode,attachmentCount,queuedAt,firstSentAt,accepted,removalUnclear);
}

@override
String toString() {
    return 'StoredQueuedMessage(promptId: $promptId, text: $text, dictated: $dictated, command: $command, commandSource: $commandSource, agent: $agent, agentModel: $agentModel, fastMode: $fastMode, attachmentCount: $attachmentCount, queuedAt: $queuedAt, firstSentAt: $firstSentAt, accepted: $accepted, removalUnclear: $removalUnclear)';
}


}

/// @nodoc
abstract mixin class _$StoredQueuedMessageCopyWith<$Res> implements $StoredQueuedMessageCopyWith<$Res> {
  factory _$StoredQueuedMessageCopyWith(_StoredQueuedMessage value, $Res Function(_StoredQueuedMessage) _then) = __$StoredQueuedMessageCopyWithImpl;
@override @useResult
$Res call({
 String promptId, String text, bool dictated, String? command, CommandSource? commandSource, String? agent, AgentModel? agentModel, bool fastMode, int attachmentCount, int queuedAt, int? firstSentAt, bool accepted, bool removalUnclear
});


@override $AgentModelCopyWith<$Res>? get agentModel;

}
/// @nodoc
class __$StoredQueuedMessageCopyWithImpl<$Res>
    implements _$StoredQueuedMessageCopyWith<$Res> {
  __$StoredQueuedMessageCopyWithImpl(this._self, this._then);

  final _StoredQueuedMessage _self;
  final $Res Function(_StoredQueuedMessage) _then;

/// Create a copy of StoredQueuedMessage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? promptId = null,Object? text = null,Object? dictated = null,Object? command = freezed,Object? commandSource = freezed,Object? agent = freezed,Object? agentModel = freezed,Object? fastMode = null,Object? attachmentCount = null,Object? queuedAt = null,Object? firstSentAt = freezed,Object? accepted = null,Object? removalUnclear = null,}) {
  return _then(_StoredQueuedMessage(
promptId: null == promptId ? _self.promptId : promptId // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,dictated: null == dictated ? _self.dictated : dictated // ignore: cast_nullable_to_non_nullable
as bool,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,commandSource: freezed == commandSource ? _self.commandSource : commandSource // ignore: cast_nullable_to_non_nullable
as CommandSource?,agent: freezed == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as String?,agentModel: freezed == agentModel ? _self.agentModel : agentModel // ignore: cast_nullable_to_non_nullable
as AgentModel?,fastMode: null == fastMode ? _self.fastMode : fastMode // ignore: cast_nullable_to_non_nullable
as bool,attachmentCount: null == attachmentCount ? _self.attachmentCount : attachmentCount // ignore: cast_nullable_to_non_nullable
as int,queuedAt: null == queuedAt ? _self.queuedAt : queuedAt // ignore: cast_nullable_to_non_nullable
as int,firstSentAt: freezed == firstSentAt ? _self.firstSentAt : firstSentAt // ignore: cast_nullable_to_non_nullable
as int?,accepted: null == accepted ? _self.accepted : accepted // ignore: cast_nullable_to_non_nullable
as bool,removalUnclear: null == removalUnclear ? _self.removalUnclear : removalUnclear // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of StoredQueuedMessage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AgentModelCopyWith<$Res>? get agentModel {
    if (_self.agentModel == null) {
    return null;
  }

  return $AgentModelCopyWith<$Res>(_self.agentModel!, (value) {
    return _then(_self.copyWith(agentModel: value));
  });
}
}

// dart format on
