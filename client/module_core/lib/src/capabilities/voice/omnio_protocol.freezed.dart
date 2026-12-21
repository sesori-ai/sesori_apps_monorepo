// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'omnio_protocol.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
OmnioServerMessage _$OmnioServerMessageFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'interaction_ready':
          return OmnioInteractionReady.fromJson(
            json
          );
                case 'interaction_ended':
          return OmnioInteractionEnded.fromJson(
            json
          );
                case 'error':
          return OmnioError.fromJson(
            json
          );
                case 'message_rejected':
          return OmnioMessageRejected.fromJson(
            json
          );
                case 'user_hearing':
          return OmnioUserHearing.fromJson(
            json
          );
                case 'user_input':
          return OmnioUserInput.fromJson(
            json
          );
                case 'event_recorded':
          return OmnioEventRecorded.fromJson(
            json
          );
                case 'user_text_rejected':
          return OmnioUserTextRejected.fromJson(
            json
          );
                case 'event_rejected':
          return OmnioEventRejected.fromJson(
            json
          );
                case 'state_rejected':
          return OmnioStateRejected.fromJson(
            json
          );
                case 'agent_output_start':
          return OmnioAgentOutputStart.fromJson(
            json
          );
                case 'agent_output_text':
          return OmnioAgentOutputText.fromJson(
            json
          );
                case 'agent_output_audio':
          return OmnioAgentOutputAudio.fromJson(
            json
          );
                case 'agent_output_text_end':
          return OmnioAgentOutputTextEnd.fromJson(
            json
          );
                case 'agent_output_end':
          return OmnioAgentOutputEnd.fromJson(
            json
          );
                case 'agent_output_cancel':
          return OmnioAgentOutputCancel.fromJson(
            json
          );
                case 'agent_output_heard':
          return OmnioAgentOutputHeard.fromJson(
            json
          );
                case 'playback_position':
          return OmnioPlaybackPosition.fromJson(
            json
          );
                case 'tool_start':
          return OmnioToolStart.fromJson(
            json
          );
                case 'tool_call':
          return OmnioToolCall.fromJson(
            json
          );
                case 'tool_pending':
          return OmnioToolPending.fromJson(
            json
          );
                case 'tool_cancel':
          return OmnioToolCancel.fromJson(
            json
          );
                case 'tool_result':
          return OmnioToolOutcome.fromJson(
            json
          );
                case 'ice_restart':
          return OmnioIceRestart.fromJson(
            json
          );
        
          default:
            return OmnioUnknownMessage.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$OmnioServerMessage {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioServerMessage);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'OmnioServerMessage()';
}


}

/// @nodoc
class $OmnioServerMessageCopyWith<$Res>  {
$OmnioServerMessageCopyWith(OmnioServerMessage _, $Res Function(OmnioServerMessage) __);
}



/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioInteractionReady implements OmnioServerMessage {
  const OmnioInteractionReady({@JsonKey(name: "interaction_id") required this.interactionId,  String? $type}): $type = $type ?? 'interaction_ready';
  factory OmnioInteractionReady.fromJson(Map<String, dynamic> json) => _$OmnioInteractionReadyFromJson(json);

@JsonKey(name: "interaction_id") final  String interactionId;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioInteractionReadyCopyWith<OmnioInteractionReady> get copyWith => _$OmnioInteractionReadyCopyWithImpl<OmnioInteractionReady>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioInteractionReady&&(identical(other.interactionId, interactionId) || other.interactionId == interactionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,interactionId);
}

@override
String toString() {
    return 'OmnioServerMessage.interactionReady(interactionId: $interactionId)';
}


}

/// @nodoc
abstract mixin class $OmnioInteractionReadyCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioInteractionReadyCopyWith(OmnioInteractionReady value, $Res Function(OmnioInteractionReady) _then) = _$OmnioInteractionReadyCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "interaction_id") String interactionId
});




}
/// @nodoc
class _$OmnioInteractionReadyCopyWithImpl<$Res>
    implements $OmnioInteractionReadyCopyWith<$Res> {
  _$OmnioInteractionReadyCopyWithImpl(this._self, this._then);

  final OmnioInteractionReady _self;
  final $Res Function(OmnioInteractionReady) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? interactionId = null,}) {
  return _then(OmnioInteractionReady(
interactionId: null == interactionId ? _self.interactionId : interactionId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioInteractionEnded implements OmnioServerMessage {
  const OmnioInteractionEnded({@JsonKey(unknownEnumValue: OmnioEndReason.unknown) required this.reason, required this.message,  String? $type}): $type = $type ?? 'interaction_ended';
  factory OmnioInteractionEnded.fromJson(Map<String, dynamic> json) => _$OmnioInteractionEndedFromJson(json);

@JsonKey(unknownEnumValue: OmnioEndReason.unknown) final  OmnioEndReason reason;
 final  String? message;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioInteractionEndedCopyWith<OmnioInteractionEnded> get copyWith => _$OmnioInteractionEndedCopyWithImpl<OmnioInteractionEnded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioInteractionEnded&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason,message);
}

@override
String toString() {
    return 'OmnioServerMessage.interactionEnded(reason: $reason, message: $message)';
}


}

/// @nodoc
abstract mixin class $OmnioInteractionEndedCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioInteractionEndedCopyWith(OmnioInteractionEnded value, $Res Function(OmnioInteractionEnded) _then) = _$OmnioInteractionEndedCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: OmnioEndReason.unknown) OmnioEndReason reason, String? message
});




}
/// @nodoc
class _$OmnioInteractionEndedCopyWithImpl<$Res>
    implements $OmnioInteractionEndedCopyWith<$Res> {
  _$OmnioInteractionEndedCopyWithImpl(this._self, this._then);

  final OmnioInteractionEnded _self;
  final $Res Function(OmnioInteractionEnded) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,Object? message = freezed,}) {
  return _then(OmnioInteractionEnded(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as OmnioEndReason,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioError implements OmnioServerMessage {
  const OmnioError({@JsonKey(name: "error_type") required this.errorType, @JsonKey(name: "error_message") required this.errorMessage,  String? $type}): $type = $type ?? 'error';
  factory OmnioError.fromJson(Map<String, dynamic> json) => _$OmnioErrorFromJson(json);

@JsonKey(name: "error_type") final  String errorType;
@JsonKey(name: "error_message") final  String errorMessage;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioErrorCopyWith<OmnioError> get copyWith => _$OmnioErrorCopyWithImpl<OmnioError>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioError&&(identical(other.errorType, errorType) || other.errorType == errorType)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,errorType,errorMessage);
}

@override
String toString() {
    return 'OmnioServerMessage.error(errorType: $errorType, errorMessage: $errorMessage)';
}


}

/// @nodoc
abstract mixin class $OmnioErrorCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioErrorCopyWith(OmnioError value, $Res Function(OmnioError) _then) = _$OmnioErrorCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "error_type") String errorType,@JsonKey(name: "error_message") String errorMessage
});




}
/// @nodoc
class _$OmnioErrorCopyWithImpl<$Res>
    implements $OmnioErrorCopyWith<$Res> {
  _$OmnioErrorCopyWithImpl(this._self, this._then);

  final OmnioError _self;
  final $Res Function(OmnioError) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? errorType = null,Object? errorMessage = null,}) {
  return _then(OmnioError(
errorType: null == errorType ? _self.errorType : errorType // ignore: cast_nullable_to_non_nullable
as String,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioMessageRejected implements OmnioServerMessage {
  const OmnioMessageRejected({required this.reason, required this.message, @JsonKey(name: "message_type") required this.messageType,  String? $type}): $type = $type ?? 'message_rejected';
  factory OmnioMessageRejected.fromJson(Map<String, dynamic> json) => _$OmnioMessageRejectedFromJson(json);

 final  String reason;
 final  String message;
@JsonKey(name: "message_type") final  String? messageType;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioMessageRejectedCopyWith<OmnioMessageRejected> get copyWith => _$OmnioMessageRejectedCopyWithImpl<OmnioMessageRejected>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioMessageRejected&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.message, message) || other.message == message)&&(identical(other.messageType, messageType) || other.messageType == messageType));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason,message,messageType);
}

@override
String toString() {
    return 'OmnioServerMessage.messageRejected(reason: $reason, message: $message, messageType: $messageType)';
}


}

/// @nodoc
abstract mixin class $OmnioMessageRejectedCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioMessageRejectedCopyWith(OmnioMessageRejected value, $Res Function(OmnioMessageRejected) _then) = _$OmnioMessageRejectedCopyWithImpl;
@useResult
$Res call({
 String reason, String message,@JsonKey(name: "message_type") String? messageType
});




}
/// @nodoc
class _$OmnioMessageRejectedCopyWithImpl<$Res>
    implements $OmnioMessageRejectedCopyWith<$Res> {
  _$OmnioMessageRejectedCopyWithImpl(this._self, this._then);

  final OmnioMessageRejected _self;
  final $Res Function(OmnioMessageRejected) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,Object? message = null,Object? messageType = freezed,}) {
  return _then(OmnioMessageRejected(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,messageType: freezed == messageType ? _self.messageType : messageType // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioUserHearing implements OmnioServerMessage {
  const OmnioUserHearing({ String? $type}): $type = $type ?? 'user_hearing';
  factory OmnioUserHearing.fromJson(Map<String, dynamic> json) => _$OmnioUserHearingFromJson(json);



@JsonKey(name: 'type')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioUserHearing);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'OmnioServerMessage.userHearing()';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioUserInput implements OmnioServerMessage {
  const OmnioUserInput({required this.text, required this.typed,  String? $type}): $type = $type ?? 'user_input';
  factory OmnioUserInput.fromJson(Map<String, dynamic> json) => _$OmnioUserInputFromJson(json);

 final  String text;
 final  bool typed;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioUserInputCopyWith<OmnioUserInput> get copyWith => _$OmnioUserInputCopyWithImpl<OmnioUserInput>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioUserInput&&(identical(other.text, text) || other.text == text)&&(identical(other.typed, typed) || other.typed == typed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,text,typed);
}

@override
String toString() {
    return 'OmnioServerMessage.userInput(text: $text, typed: $typed)';
}


}

/// @nodoc
abstract mixin class $OmnioUserInputCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioUserInputCopyWith(OmnioUserInput value, $Res Function(OmnioUserInput) _then) = _$OmnioUserInputCopyWithImpl;
@useResult
$Res call({
 String text, bool typed
});




}
/// @nodoc
class _$OmnioUserInputCopyWithImpl<$Res>
    implements $OmnioUserInputCopyWith<$Res> {
  _$OmnioUserInputCopyWithImpl(this._self, this._then);

  final OmnioUserInput _self;
  final $Res Function(OmnioUserInput) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? text = null,Object? typed = null,}) {
  return _then(OmnioUserInput(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,typed: null == typed ? _self.typed : typed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioEventRecorded implements OmnioServerMessage {
  const OmnioEventRecorded({ String? $type}): $type = $type ?? 'event_recorded';
  factory OmnioEventRecorded.fromJson(Map<String, dynamic> json) => _$OmnioEventRecordedFromJson(json);



@JsonKey(name: 'type')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioEventRecorded);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'OmnioServerMessage.eventRecorded()';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioUserTextRejected implements OmnioServerMessage {
  const OmnioUserTextRejected({required this.reason, required this.message,  String? $type}): $type = $type ?? 'user_text_rejected';
  factory OmnioUserTextRejected.fromJson(Map<String, dynamic> json) => _$OmnioUserTextRejectedFromJson(json);

 final  String reason;
 final  String message;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioUserTextRejectedCopyWith<OmnioUserTextRejected> get copyWith => _$OmnioUserTextRejectedCopyWithImpl<OmnioUserTextRejected>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioUserTextRejected&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason,message);
}

@override
String toString() {
    return 'OmnioServerMessage.userTextRejected(reason: $reason, message: $message)';
}


}

/// @nodoc
abstract mixin class $OmnioUserTextRejectedCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioUserTextRejectedCopyWith(OmnioUserTextRejected value, $Res Function(OmnioUserTextRejected) _then) = _$OmnioUserTextRejectedCopyWithImpl;
@useResult
$Res call({
 String reason, String message
});




}
/// @nodoc
class _$OmnioUserTextRejectedCopyWithImpl<$Res>
    implements $OmnioUserTextRejectedCopyWith<$Res> {
  _$OmnioUserTextRejectedCopyWithImpl(this._self, this._then);

  final OmnioUserTextRejected _self;
  final $Res Function(OmnioUserTextRejected) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,Object? message = null,}) {
  return _then(OmnioUserTextRejected(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioEventRejected implements OmnioServerMessage {
  const OmnioEventRejected({required this.reason, required this.message,  String? $type}): $type = $type ?? 'event_rejected';
  factory OmnioEventRejected.fromJson(Map<String, dynamic> json) => _$OmnioEventRejectedFromJson(json);

 final  String reason;
 final  String message;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioEventRejectedCopyWith<OmnioEventRejected> get copyWith => _$OmnioEventRejectedCopyWithImpl<OmnioEventRejected>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioEventRejected&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason,message);
}

@override
String toString() {
    return 'OmnioServerMessage.eventRejected(reason: $reason, message: $message)';
}


}

/// @nodoc
abstract mixin class $OmnioEventRejectedCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioEventRejectedCopyWith(OmnioEventRejected value, $Res Function(OmnioEventRejected) _then) = _$OmnioEventRejectedCopyWithImpl;
@useResult
$Res call({
 String reason, String message
});




}
/// @nodoc
class _$OmnioEventRejectedCopyWithImpl<$Res>
    implements $OmnioEventRejectedCopyWith<$Res> {
  _$OmnioEventRejectedCopyWithImpl(this._self, this._then);

  final OmnioEventRejected _self;
  final $Res Function(OmnioEventRejected) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,Object? message = null,}) {
  return _then(OmnioEventRejected(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioStateRejected implements OmnioServerMessage {
  const OmnioStateRejected({required this.reason, required this.name, required this.message,  String? $type}): $type = $type ?? 'state_rejected';
  factory OmnioStateRejected.fromJson(Map<String, dynamic> json) => _$OmnioStateRejectedFromJson(json);

 final  String reason;
 final  String name;
 final  String message;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioStateRejectedCopyWith<OmnioStateRejected> get copyWith => _$OmnioStateRejectedCopyWithImpl<OmnioStateRejected>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioStateRejected&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.name, name) || other.name == name)&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason,name,message);
}

@override
String toString() {
    return 'OmnioServerMessage.stateRejected(reason: $reason, name: $name, message: $message)';
}


}

/// @nodoc
abstract mixin class $OmnioStateRejectedCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioStateRejectedCopyWith(OmnioStateRejected value, $Res Function(OmnioStateRejected) _then) = _$OmnioStateRejectedCopyWithImpl;
@useResult
$Res call({
 String reason, String name, String message
});




}
/// @nodoc
class _$OmnioStateRejectedCopyWithImpl<$Res>
    implements $OmnioStateRejectedCopyWith<$Res> {
  _$OmnioStateRejectedCopyWithImpl(this._self, this._then);

  final OmnioStateRejected _self;
  final $Res Function(OmnioStateRejected) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,Object? name = null,Object? message = null,}) {
  return _then(OmnioStateRejected(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioAgentOutputStart implements OmnioServerMessage {
  const OmnioAgentOutputStart({@JsonKey(name: "output_index") required this.outputIndex,  String? $type}): $type = $type ?? 'agent_output_start';
  factory OmnioAgentOutputStart.fromJson(Map<String, dynamic> json) => _$OmnioAgentOutputStartFromJson(json);

@JsonKey(name: "output_index") final  int outputIndex;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioAgentOutputStartCopyWith<OmnioAgentOutputStart> get copyWith => _$OmnioAgentOutputStartCopyWithImpl<OmnioAgentOutputStart>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioAgentOutputStart&&(identical(other.outputIndex, outputIndex) || other.outputIndex == outputIndex));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,outputIndex);
}

@override
String toString() {
    return 'OmnioServerMessage.agentOutputStart(outputIndex: $outputIndex)';
}


}

/// @nodoc
abstract mixin class $OmnioAgentOutputStartCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioAgentOutputStartCopyWith(OmnioAgentOutputStart value, $Res Function(OmnioAgentOutputStart) _then) = _$OmnioAgentOutputStartCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "output_index") int outputIndex
});




}
/// @nodoc
class _$OmnioAgentOutputStartCopyWithImpl<$Res>
    implements $OmnioAgentOutputStartCopyWith<$Res> {
  _$OmnioAgentOutputStartCopyWithImpl(this._self, this._then);

  final OmnioAgentOutputStart _self;
  final $Res Function(OmnioAgentOutputStart) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? outputIndex = null,}) {
  return _then(OmnioAgentOutputStart(
outputIndex: null == outputIndex ? _self.outputIndex : outputIndex // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioAgentOutputText implements OmnioServerMessage {
  const OmnioAgentOutputText({@JsonKey(name: "output_index") required this.outputIndex, required this.text,  String? $type}): $type = $type ?? 'agent_output_text';
  factory OmnioAgentOutputText.fromJson(Map<String, dynamic> json) => _$OmnioAgentOutputTextFromJson(json);

@JsonKey(name: "output_index") final  int outputIndex;
 final  String text;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioAgentOutputTextCopyWith<OmnioAgentOutputText> get copyWith => _$OmnioAgentOutputTextCopyWithImpl<OmnioAgentOutputText>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioAgentOutputText&&(identical(other.outputIndex, outputIndex) || other.outputIndex == outputIndex)&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,outputIndex,text);
}

@override
String toString() {
    return 'OmnioServerMessage.agentOutputText(outputIndex: $outputIndex, text: $text)';
}


}

/// @nodoc
abstract mixin class $OmnioAgentOutputTextCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioAgentOutputTextCopyWith(OmnioAgentOutputText value, $Res Function(OmnioAgentOutputText) _then) = _$OmnioAgentOutputTextCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "output_index") int outputIndex, String text
});




}
/// @nodoc
class _$OmnioAgentOutputTextCopyWithImpl<$Res>
    implements $OmnioAgentOutputTextCopyWith<$Res> {
  _$OmnioAgentOutputTextCopyWithImpl(this._self, this._then);

  final OmnioAgentOutputText _self;
  final $Res Function(OmnioAgentOutputText) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? outputIndex = null,Object? text = null,}) {
  return _then(OmnioAgentOutputText(
outputIndex: null == outputIndex ? _self.outputIndex : outputIndex // ignore: cast_nullable_to_non_nullable
as int,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioAgentOutputAudio implements OmnioServerMessage {
  const OmnioAgentOutputAudio({@JsonKey(name: "output_index") required this.outputIndex,  String? $type}): $type = $type ?? 'agent_output_audio';
  factory OmnioAgentOutputAudio.fromJson(Map<String, dynamic> json) => _$OmnioAgentOutputAudioFromJson(json);

@JsonKey(name: "output_index") final  int outputIndex;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioAgentOutputAudioCopyWith<OmnioAgentOutputAudio> get copyWith => _$OmnioAgentOutputAudioCopyWithImpl<OmnioAgentOutputAudio>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioAgentOutputAudio&&(identical(other.outputIndex, outputIndex) || other.outputIndex == outputIndex));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,outputIndex);
}

@override
String toString() {
    return 'OmnioServerMessage.agentOutputAudio(outputIndex: $outputIndex)';
}


}

/// @nodoc
abstract mixin class $OmnioAgentOutputAudioCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioAgentOutputAudioCopyWith(OmnioAgentOutputAudio value, $Res Function(OmnioAgentOutputAudio) _then) = _$OmnioAgentOutputAudioCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "output_index") int outputIndex
});




}
/// @nodoc
class _$OmnioAgentOutputAudioCopyWithImpl<$Res>
    implements $OmnioAgentOutputAudioCopyWith<$Res> {
  _$OmnioAgentOutputAudioCopyWithImpl(this._self, this._then);

  final OmnioAgentOutputAudio _self;
  final $Res Function(OmnioAgentOutputAudio) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? outputIndex = null,}) {
  return _then(OmnioAgentOutputAudio(
outputIndex: null == outputIndex ? _self.outputIndex : outputIndex // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioAgentOutputTextEnd implements OmnioServerMessage {
  const OmnioAgentOutputTextEnd({@JsonKey(name: "output_index") required this.outputIndex, required this.text,  String? $type}): $type = $type ?? 'agent_output_text_end';
  factory OmnioAgentOutputTextEnd.fromJson(Map<String, dynamic> json) => _$OmnioAgentOutputTextEndFromJson(json);

@JsonKey(name: "output_index") final  int outputIndex;
 final  String text;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioAgentOutputTextEndCopyWith<OmnioAgentOutputTextEnd> get copyWith => _$OmnioAgentOutputTextEndCopyWithImpl<OmnioAgentOutputTextEnd>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioAgentOutputTextEnd&&(identical(other.outputIndex, outputIndex) || other.outputIndex == outputIndex)&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,outputIndex,text);
}

@override
String toString() {
    return 'OmnioServerMessage.agentOutputTextEnd(outputIndex: $outputIndex, text: $text)';
}


}

/// @nodoc
abstract mixin class $OmnioAgentOutputTextEndCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioAgentOutputTextEndCopyWith(OmnioAgentOutputTextEnd value, $Res Function(OmnioAgentOutputTextEnd) _then) = _$OmnioAgentOutputTextEndCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "output_index") int outputIndex, String text
});




}
/// @nodoc
class _$OmnioAgentOutputTextEndCopyWithImpl<$Res>
    implements $OmnioAgentOutputTextEndCopyWith<$Res> {
  _$OmnioAgentOutputTextEndCopyWithImpl(this._self, this._then);

  final OmnioAgentOutputTextEnd _self;
  final $Res Function(OmnioAgentOutputTextEnd) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? outputIndex = null,Object? text = null,}) {
  return _then(OmnioAgentOutputTextEnd(
outputIndex: null == outputIndex ? _self.outputIndex : outputIndex // ignore: cast_nullable_to_non_nullable
as int,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioAgentOutputEnd implements OmnioServerMessage {
  const OmnioAgentOutputEnd({@JsonKey(name: "output_index") required this.outputIndex,  String? $type}): $type = $type ?? 'agent_output_end';
  factory OmnioAgentOutputEnd.fromJson(Map<String, dynamic> json) => _$OmnioAgentOutputEndFromJson(json);

@JsonKey(name: "output_index") final  int outputIndex;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioAgentOutputEndCopyWith<OmnioAgentOutputEnd> get copyWith => _$OmnioAgentOutputEndCopyWithImpl<OmnioAgentOutputEnd>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioAgentOutputEnd&&(identical(other.outputIndex, outputIndex) || other.outputIndex == outputIndex));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,outputIndex);
}

@override
String toString() {
    return 'OmnioServerMessage.agentOutputEnd(outputIndex: $outputIndex)';
}


}

/// @nodoc
abstract mixin class $OmnioAgentOutputEndCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioAgentOutputEndCopyWith(OmnioAgentOutputEnd value, $Res Function(OmnioAgentOutputEnd) _then) = _$OmnioAgentOutputEndCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "output_index") int outputIndex
});




}
/// @nodoc
class _$OmnioAgentOutputEndCopyWithImpl<$Res>
    implements $OmnioAgentOutputEndCopyWith<$Res> {
  _$OmnioAgentOutputEndCopyWithImpl(this._self, this._then);

  final OmnioAgentOutputEnd _self;
  final $Res Function(OmnioAgentOutputEnd) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? outputIndex = null,}) {
  return _then(OmnioAgentOutputEnd(
outputIndex: null == outputIndex ? _self.outputIndex : outputIndex // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioAgentOutputCancel implements OmnioServerMessage {
  const OmnioAgentOutputCancel({@JsonKey(name: "output_index") required this.outputIndex, @JsonKey(unknownEnumValue: OmnioOutputCancelCause.unknown) required this.cause,  String? $type}): $type = $type ?? 'agent_output_cancel';
  factory OmnioAgentOutputCancel.fromJson(Map<String, dynamic> json) => _$OmnioAgentOutputCancelFromJson(json);

@JsonKey(name: "output_index") final  int outputIndex;
@JsonKey(unknownEnumValue: OmnioOutputCancelCause.unknown) final  OmnioOutputCancelCause cause;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioAgentOutputCancelCopyWith<OmnioAgentOutputCancel> get copyWith => _$OmnioAgentOutputCancelCopyWithImpl<OmnioAgentOutputCancel>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioAgentOutputCancel&&(identical(other.outputIndex, outputIndex) || other.outputIndex == outputIndex)&&(identical(other.cause, cause) || other.cause == cause));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,outputIndex,cause);
}

@override
String toString() {
    return 'OmnioServerMessage.agentOutputCancel(outputIndex: $outputIndex, cause: $cause)';
}


}

/// @nodoc
abstract mixin class $OmnioAgentOutputCancelCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioAgentOutputCancelCopyWith(OmnioAgentOutputCancel value, $Res Function(OmnioAgentOutputCancel) _then) = _$OmnioAgentOutputCancelCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "output_index") int outputIndex,@JsonKey(unknownEnumValue: OmnioOutputCancelCause.unknown) OmnioOutputCancelCause cause
});




}
/// @nodoc
class _$OmnioAgentOutputCancelCopyWithImpl<$Res>
    implements $OmnioAgentOutputCancelCopyWith<$Res> {
  _$OmnioAgentOutputCancelCopyWithImpl(this._self, this._then);

  final OmnioAgentOutputCancel _self;
  final $Res Function(OmnioAgentOutputCancel) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? outputIndex = null,Object? cause = null,}) {
  return _then(OmnioAgentOutputCancel(
outputIndex: null == outputIndex ? _self.outputIndex : outputIndex // ignore: cast_nullable_to_non_nullable
as int,cause: null == cause ? _self.cause : cause // ignore: cast_nullable_to_non_nullable
as OmnioOutputCancelCause,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioAgentOutputHeard implements OmnioServerMessage {
  const OmnioAgentOutputHeard({@JsonKey(name: "output_index") required this.outputIndex, required this.text,  String? $type}): $type = $type ?? 'agent_output_heard';
  factory OmnioAgentOutputHeard.fromJson(Map<String, dynamic> json) => _$OmnioAgentOutputHeardFromJson(json);

@JsonKey(name: "output_index") final  int outputIndex;
 final  String text;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioAgentOutputHeardCopyWith<OmnioAgentOutputHeard> get copyWith => _$OmnioAgentOutputHeardCopyWithImpl<OmnioAgentOutputHeard>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioAgentOutputHeard&&(identical(other.outputIndex, outputIndex) || other.outputIndex == outputIndex)&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,outputIndex,text);
}

@override
String toString() {
    return 'OmnioServerMessage.agentOutputHeard(outputIndex: $outputIndex, text: $text)';
}


}

/// @nodoc
abstract mixin class $OmnioAgentOutputHeardCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioAgentOutputHeardCopyWith(OmnioAgentOutputHeard value, $Res Function(OmnioAgentOutputHeard) _then) = _$OmnioAgentOutputHeardCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "output_index") int outputIndex, String text
});




}
/// @nodoc
class _$OmnioAgentOutputHeardCopyWithImpl<$Res>
    implements $OmnioAgentOutputHeardCopyWith<$Res> {
  _$OmnioAgentOutputHeardCopyWithImpl(this._self, this._then);

  final OmnioAgentOutputHeard _self;
  final $Res Function(OmnioAgentOutputHeard) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? outputIndex = null,Object? text = null,}) {
  return _then(OmnioAgentOutputHeard(
outputIndex: null == outputIndex ? _self.outputIndex : outputIndex // ignore: cast_nullable_to_non_nullable
as int,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioPlaybackPosition implements OmnioServerMessage {
  const OmnioPlaybackPosition({@JsonKey(name: "output_index") required this.outputIndex, @JsonKey(name: "played_s") required this.playedS, required this.done,  String? $type}): $type = $type ?? 'playback_position';
  factory OmnioPlaybackPosition.fromJson(Map<String, dynamic> json) => _$OmnioPlaybackPositionFromJson(json);

@JsonKey(name: "output_index") final  int outputIndex;
@JsonKey(name: "played_s") final  double playedS;
 final  bool done;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioPlaybackPositionCopyWith<OmnioPlaybackPosition> get copyWith => _$OmnioPlaybackPositionCopyWithImpl<OmnioPlaybackPosition>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioPlaybackPosition&&(identical(other.outputIndex, outputIndex) || other.outputIndex == outputIndex)&&(identical(other.playedS, playedS) || other.playedS == playedS)&&(identical(other.done, done) || other.done == done));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,outputIndex,playedS,done);
}

@override
String toString() {
    return 'OmnioServerMessage.playbackPosition(outputIndex: $outputIndex, playedS: $playedS, done: $done)';
}


}

/// @nodoc
abstract mixin class $OmnioPlaybackPositionCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioPlaybackPositionCopyWith(OmnioPlaybackPosition value, $Res Function(OmnioPlaybackPosition) _then) = _$OmnioPlaybackPositionCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "output_index") int outputIndex,@JsonKey(name: "played_s") double playedS, bool done
});




}
/// @nodoc
class _$OmnioPlaybackPositionCopyWithImpl<$Res>
    implements $OmnioPlaybackPositionCopyWith<$Res> {
  _$OmnioPlaybackPositionCopyWithImpl(this._self, this._then);

  final OmnioPlaybackPosition _self;
  final $Res Function(OmnioPlaybackPosition) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? outputIndex = null,Object? playedS = null,Object? done = null,}) {
  return _then(OmnioPlaybackPosition(
outputIndex: null == outputIndex ? _self.outputIndex : outputIndex // ignore: cast_nullable_to_non_nullable
as int,playedS: null == playedS ? _self.playedS : playedS // ignore: cast_nullable_to_non_nullable
as double,done: null == done ? _self.done : done // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioToolStart implements OmnioServerMessage {
  const OmnioToolStart({@JsonKey(name: "call_id") required this.callId, required this.name,  String? $type}): $type = $type ?? 'tool_start';
  factory OmnioToolStart.fromJson(Map<String, dynamic> json) => _$OmnioToolStartFromJson(json);

@JsonKey(name: "call_id") final  String callId;
 final  String name;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioToolStartCopyWith<OmnioToolStart> get copyWith => _$OmnioToolStartCopyWithImpl<OmnioToolStart>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioToolStart&&(identical(other.callId, callId) || other.callId == callId)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,callId,name);
}

@override
String toString() {
    return 'OmnioServerMessage.toolStart(callId: $callId, name: $name)';
}


}

/// @nodoc
abstract mixin class $OmnioToolStartCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioToolStartCopyWith(OmnioToolStart value, $Res Function(OmnioToolStart) _then) = _$OmnioToolStartCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "call_id") String callId, String name
});




}
/// @nodoc
class _$OmnioToolStartCopyWithImpl<$Res>
    implements $OmnioToolStartCopyWith<$Res> {
  _$OmnioToolStartCopyWithImpl(this._self, this._then);

  final OmnioToolStart _self;
  final $Res Function(OmnioToolStart) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? callId = null,Object? name = null,}) {
  return _then(OmnioToolStart(
callId: null == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioToolCall implements OmnioServerMessage {
  const OmnioToolCall({@JsonKey(name: "call_id") required this.callId, required this.name, required this.arguments,  String? $type}): $type = $type ?? 'tool_call';
  factory OmnioToolCall.fromJson(Map<String, dynamic> json) => _$OmnioToolCallFromJson(json);

@JsonKey(name: "call_id") final  String callId;
 final  String name;
/// The arguments, as JSON text.
 final  String arguments;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioToolCallCopyWith<OmnioToolCall> get copyWith => _$OmnioToolCallCopyWithImpl<OmnioToolCall>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioToolCall&&(identical(other.callId, callId) || other.callId == callId)&&(identical(other.name, name) || other.name == name)&&(identical(other.arguments, arguments) || other.arguments == arguments));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,callId,name,arguments);
}

@override
String toString() {
    return 'OmnioServerMessage.toolCall(callId: $callId, name: $name, arguments: $arguments)';
}


}

/// @nodoc
abstract mixin class $OmnioToolCallCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioToolCallCopyWith(OmnioToolCall value, $Res Function(OmnioToolCall) _then) = _$OmnioToolCallCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "call_id") String callId, String name, String arguments
});




}
/// @nodoc
class _$OmnioToolCallCopyWithImpl<$Res>
    implements $OmnioToolCallCopyWith<$Res> {
  _$OmnioToolCallCopyWithImpl(this._self, this._then);

  final OmnioToolCall _self;
  final $Res Function(OmnioToolCall) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? callId = null,Object? name = null,Object? arguments = null,}) {
  return _then(OmnioToolCall(
callId: null == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,arguments: null == arguments ? _self.arguments : arguments // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioToolPending implements OmnioServerMessage {
  const OmnioToolPending({@JsonKey(name: "call_id") required this.callId,  String? $type}): $type = $type ?? 'tool_pending';
  factory OmnioToolPending.fromJson(Map<String, dynamic> json) => _$OmnioToolPendingFromJson(json);

@JsonKey(name: "call_id") final  String callId;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioToolPendingCopyWith<OmnioToolPending> get copyWith => _$OmnioToolPendingCopyWithImpl<OmnioToolPending>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioToolPending&&(identical(other.callId, callId) || other.callId == callId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,callId);
}

@override
String toString() {
    return 'OmnioServerMessage.toolPending(callId: $callId)';
}


}

/// @nodoc
abstract mixin class $OmnioToolPendingCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioToolPendingCopyWith(OmnioToolPending value, $Res Function(OmnioToolPending) _then) = _$OmnioToolPendingCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "call_id") String callId
});




}
/// @nodoc
class _$OmnioToolPendingCopyWithImpl<$Res>
    implements $OmnioToolPendingCopyWith<$Res> {
  _$OmnioToolPendingCopyWithImpl(this._self, this._then);

  final OmnioToolPending _self;
  final $Res Function(OmnioToolPending) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? callId = null,}) {
  return _then(OmnioToolPending(
callId: null == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioToolCancel implements OmnioServerMessage {
  const OmnioToolCancel({@JsonKey(name: "call_id") required this.callId,  String? $type}): $type = $type ?? 'tool_cancel';
  factory OmnioToolCancel.fromJson(Map<String, dynamic> json) => _$OmnioToolCancelFromJson(json);

@JsonKey(name: "call_id") final  String callId;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioToolCancelCopyWith<OmnioToolCancel> get copyWith => _$OmnioToolCancelCopyWithImpl<OmnioToolCancel>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioToolCancel&&(identical(other.callId, callId) || other.callId == callId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,callId);
}

@override
String toString() {
    return 'OmnioServerMessage.toolCancel(callId: $callId)';
}


}

/// @nodoc
abstract mixin class $OmnioToolCancelCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioToolCancelCopyWith(OmnioToolCancel value, $Res Function(OmnioToolCancel) _then) = _$OmnioToolCancelCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "call_id") String callId
});




}
/// @nodoc
class _$OmnioToolCancelCopyWithImpl<$Res>
    implements $OmnioToolCancelCopyWith<$Res> {
  _$OmnioToolCancelCopyWithImpl(this._self, this._then);

  final OmnioToolCancel _self;
  final $Res Function(OmnioToolCancel) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? callId = null,}) {
  return _then(OmnioToolCancel(
callId: null == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioToolOutcome implements OmnioServerMessage {
  const OmnioToolOutcome({@JsonKey(name: "call_id") required this.callId, required this.status,  String? $type}): $type = $type ?? 'tool_result';
  factory OmnioToolOutcome.fromJson(Map<String, dynamic> json) => _$OmnioToolOutcomeFromJson(json);

@JsonKey(name: "call_id") final  String callId;
 final  String status;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioToolOutcomeCopyWith<OmnioToolOutcome> get copyWith => _$OmnioToolOutcomeCopyWithImpl<OmnioToolOutcome>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioToolOutcome&&(identical(other.callId, callId) || other.callId == callId)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,callId,status);
}

@override
String toString() {
    return 'OmnioServerMessage.toolOutcome(callId: $callId, status: $status)';
}


}

/// @nodoc
abstract mixin class $OmnioToolOutcomeCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioToolOutcomeCopyWith(OmnioToolOutcome value, $Res Function(OmnioToolOutcome) _then) = _$OmnioToolOutcomeCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "call_id") String callId, String status
});




}
/// @nodoc
class _$OmnioToolOutcomeCopyWithImpl<$Res>
    implements $OmnioToolOutcomeCopyWith<$Res> {
  _$OmnioToolOutcomeCopyWithImpl(this._self, this._then);

  final OmnioToolOutcome _self;
  final $Res Function(OmnioToolOutcome) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? callId = null,Object? status = null,}) {
  return _then(OmnioToolOutcome(
callId: null == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioIceRestart implements OmnioServerMessage {
  const OmnioIceRestart({required this.reason,  String? $type}): $type = $type ?? 'ice_restart';
  factory OmnioIceRestart.fromJson(Map<String, dynamic> json) => _$OmnioIceRestartFromJson(json);

 final  String reason;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioIceRestartCopyWith<OmnioIceRestart> get copyWith => _$OmnioIceRestartCopyWithImpl<OmnioIceRestart>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioIceRestart&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'OmnioServerMessage.iceRestart(reason: $reason)';
}


}

/// @nodoc
abstract mixin class $OmnioIceRestartCopyWith<$Res> implements $OmnioServerMessageCopyWith<$Res> {
  factory $OmnioIceRestartCopyWith(OmnioIceRestart value, $Res Function(OmnioIceRestart) _then) = _$OmnioIceRestartCopyWithImpl;
@useResult
$Res call({
 String reason
});




}
/// @nodoc
class _$OmnioIceRestartCopyWithImpl<$Res>
    implements $OmnioIceRestartCopyWith<$Res> {
  _$OmnioIceRestartCopyWithImpl(this._self, this._then);

  final OmnioIceRestart _self;
  final $Res Function(OmnioIceRestart) _then;

/// Create a copy of OmnioServerMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,}) {
  return _then(OmnioIceRestart(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class OmnioUnknownMessage implements OmnioServerMessage {
  const OmnioUnknownMessage({ String? $type}): $type = $type ?? 'unknown';
  factory OmnioUnknownMessage.fromJson(Map<String, dynamic> json) => _$OmnioUnknownMessageFromJson(json);



@JsonKey(name: 'type')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioUnknownMessage);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'OmnioServerMessage.unknown()';
}


}




/// @nodoc
mixin _$OmnioClientMessage {



  /// Serializes this OmnioClientMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioClientMessage);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'OmnioClientMessage()';
}


}

/// @nodoc
class $OmnioClientMessageCopyWith<$Res>  {
$OmnioClientMessageCopyWith(OmnioClientMessage _, $Res Function(OmnioClientMessage) __);
}



/// @nodoc
@JsonSerializable(createFactory: false)

class OmnioClientToolResult implements OmnioClientMessage {
  const OmnioClientToolResult({@JsonKey(name: "call_id") required this.callId, required this.result,  String? $type}): $type = $type ?? 'tool_result';
  

@JsonKey(name: "call_id") final  String callId;
 final  String result;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioClientMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioClientToolResultCopyWith<OmnioClientToolResult> get copyWith => _$OmnioClientToolResultCopyWithImpl<OmnioClientToolResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OmnioClientToolResultToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioClientToolResult&&(identical(other.callId, callId) || other.callId == callId)&&(identical(other.result, result) || other.result == result));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,callId,result);
}

@override
String toString() {
    return 'OmnioClientMessage.toolResult(callId: $callId, result: $result)';
}


}

/// @nodoc
abstract mixin class $OmnioClientToolResultCopyWith<$Res> implements $OmnioClientMessageCopyWith<$Res> {
  factory $OmnioClientToolResultCopyWith(OmnioClientToolResult value, $Res Function(OmnioClientToolResult) _then) = _$OmnioClientToolResultCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "call_id") String callId, String result
});




}
/// @nodoc
class _$OmnioClientToolResultCopyWithImpl<$Res>
    implements $OmnioClientToolResultCopyWith<$Res> {
  _$OmnioClientToolResultCopyWithImpl(this._self, this._then);

  final OmnioClientToolResult _self;
  final $Res Function(OmnioClientToolResult) _then;

/// Create a copy of OmnioClientMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? callId = null,Object? result = null,}) {
  return _then(OmnioClientToolResult(
callId: null == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String,result: null == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createFactory: false)

class OmnioClientToolError implements OmnioClientMessage {
  const OmnioClientToolError({@JsonKey(name: "call_id") required this.callId, required this.error,  String? $type}): $type = $type ?? 'tool_result';
  

@JsonKey(name: "call_id") final  String callId;
 final  String error;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioClientMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioClientToolErrorCopyWith<OmnioClientToolError> get copyWith => _$OmnioClientToolErrorCopyWithImpl<OmnioClientToolError>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OmnioClientToolErrorToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioClientToolError&&(identical(other.callId, callId) || other.callId == callId)&&(identical(other.error, error) || other.error == error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,callId,error);
}

@override
String toString() {
    return 'OmnioClientMessage.toolError(callId: $callId, error: $error)';
}


}

/// @nodoc
abstract mixin class $OmnioClientToolErrorCopyWith<$Res> implements $OmnioClientMessageCopyWith<$Res> {
  factory $OmnioClientToolErrorCopyWith(OmnioClientToolError value, $Res Function(OmnioClientToolError) _then) = _$OmnioClientToolErrorCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "call_id") String callId, String error
});




}
/// @nodoc
class _$OmnioClientToolErrorCopyWithImpl<$Res>
    implements $OmnioClientToolErrorCopyWith<$Res> {
  _$OmnioClientToolErrorCopyWithImpl(this._self, this._then);

  final OmnioClientToolError _self;
  final $Res Function(OmnioClientToolError) _then;

/// Create a copy of OmnioClientMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? callId = null,Object? error = null,}) {
  return _then(OmnioClientToolError(
callId: null == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String,error: null == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createFactory: false)

class OmnioClientStop implements OmnioClientMessage {
  const OmnioClientStop({ String? $type}): $type = $type ?? 'stop';
  



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$OmnioClientStopToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioClientStop);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'OmnioClientMessage.stop()';
}


}




/// @nodoc
@JsonSerializable(createFactory: false)

class OmnioClientState implements OmnioClientMessage {
  const OmnioClientState({required this.name, required this.content,  String? $type}): $type = $type ?? 'state';
  

 final  String name;
 final  String content;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioClientMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioClientStateCopyWith<OmnioClientState> get copyWith => _$OmnioClientStateCopyWithImpl<OmnioClientState>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OmnioClientStateToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioClientState&&(identical(other.name, name) || other.name == name)&&(identical(other.content, content) || other.content == content));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,content);
}

@override
String toString() {
    return 'OmnioClientMessage.state(name: $name, content: $content)';
}


}

/// @nodoc
abstract mixin class $OmnioClientStateCopyWith<$Res> implements $OmnioClientMessageCopyWith<$Res> {
  factory $OmnioClientStateCopyWith(OmnioClientState value, $Res Function(OmnioClientState) _then) = _$OmnioClientStateCopyWithImpl;
@useResult
$Res call({
 String name, String content
});




}
/// @nodoc
class _$OmnioClientStateCopyWithImpl<$Res>
    implements $OmnioClientStateCopyWith<$Res> {
  _$OmnioClientStateCopyWithImpl(this._self, this._then);

  final OmnioClientState _self;
  final $Res Function(OmnioClientState) _then;

/// Create a copy of OmnioClientMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? name = null,Object? content = null,}) {
  return _then(OmnioClientState(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,content: null == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createFactory: false)

class OmnioClientEvent implements OmnioClientMessage {
  const OmnioClientEvent({required this.source, required this.content,  String? $type}): $type = $type ?? 'event';
  

 final  OmnioEventSource source;
 final  String content;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of OmnioClientMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioClientEventCopyWith<OmnioClientEvent> get copyWith => _$OmnioClientEventCopyWithImpl<OmnioClientEvent>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OmnioClientEventToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioClientEvent&&(identical(other.source, source) || other.source == source)&&(identical(other.content, content) || other.content == content));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,source,content);
}

@override
String toString() {
    return 'OmnioClientMessage.event(source: $source, content: $content)';
}


}

/// @nodoc
abstract mixin class $OmnioClientEventCopyWith<$Res> implements $OmnioClientMessageCopyWith<$Res> {
  factory $OmnioClientEventCopyWith(OmnioClientEvent value, $Res Function(OmnioClientEvent) _then) = _$OmnioClientEventCopyWithImpl;
@useResult
$Res call({
 OmnioEventSource source, String content
});




}
/// @nodoc
class _$OmnioClientEventCopyWithImpl<$Res>
    implements $OmnioClientEventCopyWith<$Res> {
  _$OmnioClientEventCopyWithImpl(this._self, this._then);

  final OmnioClientEvent _self;
  final $Res Function(OmnioClientEvent) _then;

/// Create a copy of OmnioClientMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? source = null,Object? content = null,}) {
  return _then(OmnioClientEvent(
source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as OmnioEventSource,content: null == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$OmnioAskOrchestratorArguments {

 String get message;
/// Create a copy of OmnioAskOrchestratorArguments
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioAskOrchestratorArgumentsCopyWith<OmnioAskOrchestratorArguments> get copyWith => _$OmnioAskOrchestratorArgumentsCopyWithImpl<OmnioAskOrchestratorArguments>(this as OmnioAskOrchestratorArguments, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OmnioAskOrchestratorArguments;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioAskOrchestratorArguments&&(identical(other.message, _this.message) || other.message == _this.message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmnioAskOrchestratorArguments;
  return Object.hash(runtimeType,_this.message);
}

@override
String toString() {
  final _this = this as OmnioAskOrchestratorArguments;
  return 'OmnioAskOrchestratorArguments(message: ${_this.message})';
}


}

/// @nodoc
abstract mixin class $OmnioAskOrchestratorArgumentsCopyWith<$Res>  {
  factory $OmnioAskOrchestratorArgumentsCopyWith(OmnioAskOrchestratorArguments value, $Res Function(OmnioAskOrchestratorArguments) _then) = _$OmnioAskOrchestratorArgumentsCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class _$OmnioAskOrchestratorArgumentsCopyWithImpl<$Res>
    implements $OmnioAskOrchestratorArgumentsCopyWith<$Res> {
  _$OmnioAskOrchestratorArgumentsCopyWithImpl(this._self, this._then);

  final OmnioAskOrchestratorArguments _self;
  final $Res Function(OmnioAskOrchestratorArguments) _then;

/// Create a copy of OmnioAskOrchestratorArguments
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? message = null,}) {
  return _then(OmnioAskOrchestratorArguments(
message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _OmnioAskOrchestratorArguments implements OmnioAskOrchestratorArguments {
  const _OmnioAskOrchestratorArguments({required this.message});
  factory _OmnioAskOrchestratorArguments.fromJson(Map<String, dynamic> json) => _$OmnioAskOrchestratorArgumentsFromJson(json);

@override final  String message;

/// Create a copy of OmnioAskOrchestratorArguments
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmnioAskOrchestratorArgumentsCopyWith<_OmnioAskOrchestratorArguments> get copyWith => __$OmnioAskOrchestratorArgumentsCopyWithImpl<_OmnioAskOrchestratorArguments>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmnioAskOrchestratorArguments&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,message);
}

@override
String toString() {
    return 'OmnioAskOrchestratorArguments(message: $message)';
}


}

/// @nodoc
abstract mixin class _$OmnioAskOrchestratorArgumentsCopyWith<$Res> implements $OmnioAskOrchestratorArgumentsCopyWith<$Res> {
  factory _$OmnioAskOrchestratorArgumentsCopyWith(_OmnioAskOrchestratorArguments value, $Res Function(_OmnioAskOrchestratorArguments) _then) = __$OmnioAskOrchestratorArgumentsCopyWithImpl;
@override @useResult
$Res call({
 String message
});




}
/// @nodoc
class __$OmnioAskOrchestratorArgumentsCopyWithImpl<$Res>
    implements _$OmnioAskOrchestratorArgumentsCopyWith<$Res> {
  __$OmnioAskOrchestratorArgumentsCopyWithImpl(this._self, this._then);

  final _OmnioAskOrchestratorArguments _self;
  final $Res Function(_OmnioAskOrchestratorArguments) _then;

/// Create a copy of OmnioAskOrchestratorArguments
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(_OmnioAskOrchestratorArguments(
message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
