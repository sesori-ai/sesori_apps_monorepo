// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'queued_prompt.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$QueuedSessionPrompt {

/// The prompt id: client-supplied `SendPromptRequest.promptId`, or a
/// bridge-generated fallback for clients that predate it.
 String get id;@JsonKey(unknownEnumValue: QueuedPromptDispatchState.unknown) QueuedPromptDispatchState get dispatchState;/// User-visible prompt text. Null for an attachment-only prompt — never
/// an empty string.
 String? get text;/// Bare slash-command name for a command send, without the leading `/`.
/// Null for a plain prompt.
 String? get command;/// Source of [command] when the bridge knows it. Null for a plain prompt
/// and from bridges that cannot name invocations.
@JsonKey(unknownEnumValue: CommandSource.unknown) CommandSource? get commandSource;/// The handoff stamp the prompt's user message will carry when the bridge
/// sent it to send one session into another; null for every other prompt.
/// Clients that predate it ignore the key.
 MessageHandoff? get handoff;/// Number of file attachments carried by the prompt.
 int get attachmentCount;/// Bridge acceptance time in milliseconds since the Unix epoch.
 int get createdAt;
/// Create a copy of QueuedSessionPrompt
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QueuedSessionPromptCopyWith<QueuedSessionPrompt> get copyWith => _$QueuedSessionPromptCopyWithImpl<QueuedSessionPrompt>(this as QueuedSessionPrompt, _$identity);

  /// Serializes this QueuedSessionPrompt to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as QueuedSessionPrompt;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QueuedSessionPrompt&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.dispatchState, _this.dispatchState) || other.dispatchState == _this.dispatchState)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.command, _this.command) || other.command == _this.command)&&(identical(other.commandSource, _this.commandSource) || other.commandSource == _this.commandSource)&&(identical(other.handoff, _this.handoff) || other.handoff == _this.handoff)&&(identical(other.attachmentCount, _this.attachmentCount) || other.attachmentCount == _this.attachmentCount)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as QueuedSessionPrompt;
  return Object.hash(runtimeType,_this.id,_this.dispatchState,_this.text,_this.command,_this.commandSource,_this.handoff,_this.attachmentCount,_this.createdAt);
}

@override
String toString() {
  final _this = this as QueuedSessionPrompt;
  return 'QueuedSessionPrompt(id: ${_this.id}, dispatchState: ${_this.dispatchState}, text: ${_this.text}, command: ${_this.command}, commandSource: ${_this.commandSource}, handoff: ${_this.handoff}, attachmentCount: ${_this.attachmentCount}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $QueuedSessionPromptCopyWith<$Res>  {
  factory $QueuedSessionPromptCopyWith(QueuedSessionPrompt value, $Res Function(QueuedSessionPrompt) _then) = _$QueuedSessionPromptCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(unknownEnumValue: QueuedPromptDispatchState.unknown) QueuedPromptDispatchState dispatchState, String? text, String? command,@JsonKey(unknownEnumValue: CommandSource.unknown) CommandSource? commandSource, MessageHandoff? handoff, int attachmentCount, int createdAt
});


$MessageHandoffCopyWith<$Res>? get handoff;

}
/// @nodoc
class _$QueuedSessionPromptCopyWithImpl<$Res>
    implements $QueuedSessionPromptCopyWith<$Res> {
  _$QueuedSessionPromptCopyWithImpl(this._self, this._then);

  final QueuedSessionPrompt _self;
  final $Res Function(QueuedSessionPrompt) _then;

/// Create a copy of QueuedSessionPrompt
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? dispatchState = null,Object? text = freezed,Object? command = freezed,Object? commandSource = freezed,Object? handoff = freezed,Object? attachmentCount = null,Object? createdAt = null,}) {
  return _then(QueuedSessionPrompt(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,dispatchState: null == dispatchState ? _self.dispatchState : dispatchState // ignore: cast_nullable_to_non_nullable
as QueuedPromptDispatchState,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,commandSource: freezed == commandSource ? _self.commandSource : commandSource // ignore: cast_nullable_to_non_nullable
as CommandSource?,handoff: freezed == handoff ? _self.handoff : handoff // ignore: cast_nullable_to_non_nullable
as MessageHandoff?,attachmentCount: null == attachmentCount ? _self.attachmentCount : attachmentCount // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of QueuedSessionPrompt
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MessageHandoffCopyWith<$Res>? get handoff {
    if (_self.handoff == null) {
    return null;
  }

  return $MessageHandoffCopyWith<$Res>(_self.handoff!, (value) {
    return _then(_self.copyWith(handoff: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _QueuedSessionPrompt implements QueuedSessionPrompt {
  const _QueuedSessionPrompt({required this.id, @JsonKey(unknownEnumValue: QueuedPromptDispatchState.unknown) this.dispatchState = QueuedPromptDispatchState.unknown, required this.text, required this.command, @JsonKey(unknownEnumValue: CommandSource.unknown) required this.commandSource, required this.handoff, this.attachmentCount = 0, required this.createdAt});
  factory _QueuedSessionPrompt.fromJson(Map<String, dynamic> json) => _$QueuedSessionPromptFromJson(json);

/// The prompt id: client-supplied `SendPromptRequest.promptId`, or a
/// bridge-generated fallback for clients that predate it.
@override final  String id;
@override@JsonKey(unknownEnumValue: QueuedPromptDispatchState.unknown) final  QueuedPromptDispatchState dispatchState;
/// User-visible prompt text. Null for an attachment-only prompt — never
/// an empty string.
@override final  String? text;
/// Bare slash-command name for a command send, without the leading `/`.
/// Null for a plain prompt.
@override final  String? command;
/// Source of [command] when the bridge knows it. Null for a plain prompt
/// and from bridges that cannot name invocations.
@override@JsonKey(unknownEnumValue: CommandSource.unknown) final  CommandSource? commandSource;
/// The handoff stamp the prompt's user message will carry when the bridge
/// sent it to send one session into another; null for every other prompt.
/// Clients that predate it ignore the key.
@override final  MessageHandoff? handoff;
/// Number of file attachments carried by the prompt.
@override@JsonKey() final  int attachmentCount;
/// Bridge acceptance time in milliseconds since the Unix epoch.
@override final  int createdAt;

/// Create a copy of QueuedSessionPrompt
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QueuedSessionPromptCopyWith<_QueuedSessionPrompt> get copyWith => __$QueuedSessionPromptCopyWithImpl<_QueuedSessionPrompt>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$QueuedSessionPromptToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _QueuedSessionPrompt&&(identical(other.id, id) || other.id == id)&&(identical(other.dispatchState, dispatchState) || other.dispatchState == dispatchState)&&(identical(other.text, text) || other.text == text)&&(identical(other.command, command) || other.command == command)&&(identical(other.commandSource, commandSource) || other.commandSource == commandSource)&&(identical(other.handoff, handoff) || other.handoff == handoff)&&(identical(other.attachmentCount, attachmentCount) || other.attachmentCount == attachmentCount)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,dispatchState,text,command,commandSource,handoff,attachmentCount,createdAt);
}

@override
String toString() {
    return 'QueuedSessionPrompt(id: $id, dispatchState: $dispatchState, text: $text, command: $command, commandSource: $commandSource, handoff: $handoff, attachmentCount: $attachmentCount, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$QueuedSessionPromptCopyWith<$Res> implements $QueuedSessionPromptCopyWith<$Res> {
  factory _$QueuedSessionPromptCopyWith(_QueuedSessionPrompt value, $Res Function(_QueuedSessionPrompt) _then) = __$QueuedSessionPromptCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(unknownEnumValue: QueuedPromptDispatchState.unknown) QueuedPromptDispatchState dispatchState, String? text, String? command,@JsonKey(unknownEnumValue: CommandSource.unknown) CommandSource? commandSource, MessageHandoff? handoff, int attachmentCount, int createdAt
});


@override $MessageHandoffCopyWith<$Res>? get handoff;

}
/// @nodoc
class __$QueuedSessionPromptCopyWithImpl<$Res>
    implements _$QueuedSessionPromptCopyWith<$Res> {
  __$QueuedSessionPromptCopyWithImpl(this._self, this._then);

  final _QueuedSessionPrompt _self;
  final $Res Function(_QueuedSessionPrompt) _then;

/// Create a copy of QueuedSessionPrompt
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? dispatchState = null,Object? text = freezed,Object? command = freezed,Object? commandSource = freezed,Object? handoff = freezed,Object? attachmentCount = null,Object? createdAt = null,}) {
  return _then(_QueuedSessionPrompt(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,dispatchState: null == dispatchState ? _self.dispatchState : dispatchState // ignore: cast_nullable_to_non_nullable
as QueuedPromptDispatchState,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,commandSource: freezed == commandSource ? _self.commandSource : commandSource // ignore: cast_nullable_to_non_nullable
as CommandSource?,handoff: freezed == handoff ? _self.handoff : handoff // ignore: cast_nullable_to_non_nullable
as MessageHandoff?,attachmentCount: null == attachmentCount ? _self.attachmentCount : attachmentCount // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of QueuedSessionPrompt
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MessageHandoffCopyWith<$Res>? get handoff {
    if (_self.handoff == null) {
    return null;
  }

  return $MessageHandoffCopyWith<$Res>(_self.handoff!, (value) {
    return _then(_self.copyWith(handoff: value));
  });
}
}


/// @nodoc
mixin _$QueuedPromptResponse {

 List<QueuedSessionPrompt> get data;
/// Create a copy of QueuedPromptResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QueuedPromptResponseCopyWith<QueuedPromptResponse> get copyWith => _$QueuedPromptResponseCopyWithImpl<QueuedPromptResponse>(this as QueuedPromptResponse, _$identity);

  /// Serializes this QueuedPromptResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as QueuedPromptResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QueuedPromptResponse&&const DeepCollectionEquality().equals(other.data, _this.data));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as QueuedPromptResponse;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.data));
}

@override
String toString() {
  final _this = this as QueuedPromptResponse;
  return 'QueuedPromptResponse(data: ${_this.data})';
}


}

/// @nodoc
abstract mixin class $QueuedPromptResponseCopyWith<$Res>  {
  factory $QueuedPromptResponseCopyWith(QueuedPromptResponse value, $Res Function(QueuedPromptResponse) _then) = _$QueuedPromptResponseCopyWithImpl;
@useResult
$Res call({
 List<QueuedSessionPrompt> data
});




}
/// @nodoc
class _$QueuedPromptResponseCopyWithImpl<$Res>
    implements $QueuedPromptResponseCopyWith<$Res> {
  _$QueuedPromptResponseCopyWithImpl(this._self, this._then);

  final QueuedPromptResponse _self;
  final $Res Function(QueuedPromptResponse) _then;

/// Create a copy of QueuedPromptResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? data = null,}) {
  return _then(QueuedPromptResponse(
data: null == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as List<QueuedSessionPrompt>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _QueuedPromptResponse implements QueuedPromptResponse {
  const _QueuedPromptResponse({required  List<QueuedSessionPrompt> data}): _data = data;
  factory _QueuedPromptResponse.fromJson(Map<String, dynamic> json) => _$QueuedPromptResponseFromJson(json);

 final  List<QueuedSessionPrompt> _data;
@override List<QueuedSessionPrompt> get data {
  if (_data is EqualUnmodifiableListView) return _data;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_data);
}


/// Create a copy of QueuedPromptResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QueuedPromptResponseCopyWith<_QueuedPromptResponse> get copyWith => __$QueuedPromptResponseCopyWithImpl<_QueuedPromptResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$QueuedPromptResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _QueuedPromptResponse&&const DeepCollectionEquality().equals(other.data, _data));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_data));
}

@override
String toString() {
    return 'QueuedPromptResponse(data: $data)';
}


}

/// @nodoc
abstract mixin class _$QueuedPromptResponseCopyWith<$Res> implements $QueuedPromptResponseCopyWith<$Res> {
  factory _$QueuedPromptResponseCopyWith(_QueuedPromptResponse value, $Res Function(_QueuedPromptResponse) _then) = __$QueuedPromptResponseCopyWithImpl;
@override @useResult
$Res call({
 List<QueuedSessionPrompt> data
});




}
/// @nodoc
class __$QueuedPromptResponseCopyWithImpl<$Res>
    implements _$QueuedPromptResponseCopyWith<$Res> {
  __$QueuedPromptResponseCopyWithImpl(this._self, this._then);

  final _QueuedPromptResponse _self;
  final $Res Function(_QueuedPromptResponse) _then;

/// Create a copy of QueuedPromptResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? data = null,}) {
  return _then(_QueuedPromptResponse(
data: null == data ? _self._data : data // ignore: cast_nullable_to_non_nullable
as List<QueuedSessionPrompt>,
  ));
}


}


/// @nodoc
mixin _$CancelQueuedPromptRequest {

 String get sessionId; String get promptId;
/// Create a copy of CancelQueuedPromptRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CancelQueuedPromptRequestCopyWith<CancelQueuedPromptRequest> get copyWith => _$CancelQueuedPromptRequestCopyWithImpl<CancelQueuedPromptRequest>(this as CancelQueuedPromptRequest, _$identity);

  /// Serializes this CancelQueuedPromptRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CancelQueuedPromptRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CancelQueuedPromptRequest&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.promptId, _this.promptId) || other.promptId == _this.promptId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CancelQueuedPromptRequest;
  return Object.hash(runtimeType,_this.sessionId,_this.promptId);
}

@override
String toString() {
  final _this = this as CancelQueuedPromptRequest;
  return 'CancelQueuedPromptRequest(sessionId: ${_this.sessionId}, promptId: ${_this.promptId})';
}


}

/// @nodoc
abstract mixin class $CancelQueuedPromptRequestCopyWith<$Res>  {
  factory $CancelQueuedPromptRequestCopyWith(CancelQueuedPromptRequest value, $Res Function(CancelQueuedPromptRequest) _then) = _$CancelQueuedPromptRequestCopyWithImpl;
@useResult
$Res call({
 String sessionId, String promptId
});




}
/// @nodoc
class _$CancelQueuedPromptRequestCopyWithImpl<$Res>
    implements $CancelQueuedPromptRequestCopyWith<$Res> {
  _$CancelQueuedPromptRequestCopyWithImpl(this._self, this._then);

  final CancelQueuedPromptRequest _self;
  final $Res Function(CancelQueuedPromptRequest) _then;

/// Create a copy of CancelQueuedPromptRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? promptId = null,}) {
  return _then(CancelQueuedPromptRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,promptId: null == promptId ? _self.promptId : promptId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _CancelQueuedPromptRequest implements CancelQueuedPromptRequest {
  const _CancelQueuedPromptRequest({required this.sessionId, required this.promptId});
  factory _CancelQueuedPromptRequest.fromJson(Map<String, dynamic> json) => _$CancelQueuedPromptRequestFromJson(json);

@override final  String sessionId;
@override final  String promptId;

/// Create a copy of CancelQueuedPromptRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CancelQueuedPromptRequestCopyWith<_CancelQueuedPromptRequest> get copyWith => __$CancelQueuedPromptRequestCopyWithImpl<_CancelQueuedPromptRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CancelQueuedPromptRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CancelQueuedPromptRequest&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.promptId, promptId) || other.promptId == promptId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,promptId);
}

@override
String toString() {
    return 'CancelQueuedPromptRequest(sessionId: $sessionId, promptId: $promptId)';
}


}

/// @nodoc
abstract mixin class _$CancelQueuedPromptRequestCopyWith<$Res> implements $CancelQueuedPromptRequestCopyWith<$Res> {
  factory _$CancelQueuedPromptRequestCopyWith(_CancelQueuedPromptRequest value, $Res Function(_CancelQueuedPromptRequest) _then) = __$CancelQueuedPromptRequestCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, String promptId
});




}
/// @nodoc
class __$CancelQueuedPromptRequestCopyWithImpl<$Res>
    implements _$CancelQueuedPromptRequestCopyWith<$Res> {
  __$CancelQueuedPromptRequestCopyWithImpl(this._self, this._then);

  final _CancelQueuedPromptRequest _self;
  final $Res Function(_CancelQueuedPromptRequest) _then;

/// Create a copy of CancelQueuedPromptRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? promptId = null,}) {
  return _then(_CancelQueuedPromptRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,promptId: null == promptId ? _self.promptId : promptId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$RetryQueuedPromptRequest {

 String get sessionId; String get promptId;
/// Create a copy of RetryQueuedPromptRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RetryQueuedPromptRequestCopyWith<RetryQueuedPromptRequest> get copyWith => _$RetryQueuedPromptRequestCopyWithImpl<RetryQueuedPromptRequest>(this as RetryQueuedPromptRequest, _$identity);

  /// Serializes this RetryQueuedPromptRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RetryQueuedPromptRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RetryQueuedPromptRequest&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.promptId, _this.promptId) || other.promptId == _this.promptId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RetryQueuedPromptRequest;
  return Object.hash(runtimeType,_this.sessionId,_this.promptId);
}

@override
String toString() {
  final _this = this as RetryQueuedPromptRequest;
  return 'RetryQueuedPromptRequest(sessionId: ${_this.sessionId}, promptId: ${_this.promptId})';
}


}

/// @nodoc
abstract mixin class $RetryQueuedPromptRequestCopyWith<$Res>  {
  factory $RetryQueuedPromptRequestCopyWith(RetryQueuedPromptRequest value, $Res Function(RetryQueuedPromptRequest) _then) = _$RetryQueuedPromptRequestCopyWithImpl;
@useResult
$Res call({
 String sessionId, String promptId
});




}
/// @nodoc
class _$RetryQueuedPromptRequestCopyWithImpl<$Res>
    implements $RetryQueuedPromptRequestCopyWith<$Res> {
  _$RetryQueuedPromptRequestCopyWithImpl(this._self, this._then);

  final RetryQueuedPromptRequest _self;
  final $Res Function(RetryQueuedPromptRequest) _then;

/// Create a copy of RetryQueuedPromptRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? promptId = null,}) {
  return _then(RetryQueuedPromptRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,promptId: null == promptId ? _self.promptId : promptId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _RetryQueuedPromptRequest implements RetryQueuedPromptRequest {
  const _RetryQueuedPromptRequest({required this.sessionId, required this.promptId});
  factory _RetryQueuedPromptRequest.fromJson(Map<String, dynamic> json) => _$RetryQueuedPromptRequestFromJson(json);

@override final  String sessionId;
@override final  String promptId;

/// Create a copy of RetryQueuedPromptRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RetryQueuedPromptRequestCopyWith<_RetryQueuedPromptRequest> get copyWith => __$RetryQueuedPromptRequestCopyWithImpl<_RetryQueuedPromptRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RetryQueuedPromptRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RetryQueuedPromptRequest&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.promptId, promptId) || other.promptId == promptId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,promptId);
}

@override
String toString() {
    return 'RetryQueuedPromptRequest(sessionId: $sessionId, promptId: $promptId)';
}


}

/// @nodoc
abstract mixin class _$RetryQueuedPromptRequestCopyWith<$Res> implements $RetryQueuedPromptRequestCopyWith<$Res> {
  factory _$RetryQueuedPromptRequestCopyWith(_RetryQueuedPromptRequest value, $Res Function(_RetryQueuedPromptRequest) _then) = __$RetryQueuedPromptRequestCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, String promptId
});




}
/// @nodoc
class __$RetryQueuedPromptRequestCopyWithImpl<$Res>
    implements _$RetryQueuedPromptRequestCopyWith<$Res> {
  __$RetryQueuedPromptRequestCopyWithImpl(this._self, this._then);

  final _RetryQueuedPromptRequest _self;
  final $Res Function(_RetryQueuedPromptRequest) _then;

/// Create a copy of RetryQueuedPromptRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? promptId = null,}) {
  return _then(_RetryQueuedPromptRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,promptId: null == promptId ? _self.promptId : promptId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
