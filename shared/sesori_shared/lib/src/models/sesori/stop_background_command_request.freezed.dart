// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'stop_background_command_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StopBackgroundCommandRequest {

/// The root session the command belongs to.
 String get sessionId;/// An [ActiveSessionBackgroundCommand.id].
 String get commandId;
/// Create a copy of StopBackgroundCommandRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StopBackgroundCommandRequestCopyWith<StopBackgroundCommandRequest> get copyWith => _$StopBackgroundCommandRequestCopyWithImpl<StopBackgroundCommandRequest>(this as StopBackgroundCommandRequest, _$identity);

  /// Serializes this StopBackgroundCommandRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as StopBackgroundCommandRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StopBackgroundCommandRequest&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.commandId, _this.commandId) || other.commandId == _this.commandId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StopBackgroundCommandRequest;
  return Object.hash(runtimeType,_this.sessionId,_this.commandId);
}

@override
String toString() {
  final _this = this as StopBackgroundCommandRequest;
  return 'StopBackgroundCommandRequest(sessionId: ${_this.sessionId}, commandId: ${_this.commandId})';
}


}

/// @nodoc
abstract mixin class $StopBackgroundCommandRequestCopyWith<$Res>  {
  factory $StopBackgroundCommandRequestCopyWith(StopBackgroundCommandRequest value, $Res Function(StopBackgroundCommandRequest) _then) = _$StopBackgroundCommandRequestCopyWithImpl;
@useResult
$Res call({
 String sessionId, String commandId
});




}
/// @nodoc
class _$StopBackgroundCommandRequestCopyWithImpl<$Res>
    implements $StopBackgroundCommandRequestCopyWith<$Res> {
  _$StopBackgroundCommandRequestCopyWithImpl(this._self, this._then);

  final StopBackgroundCommandRequest _self;
  final $Res Function(StopBackgroundCommandRequest) _then;

/// Create a copy of StopBackgroundCommandRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? commandId = null,}) {
  return _then(StopBackgroundCommandRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,commandId: null == commandId ? _self.commandId : commandId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _StopBackgroundCommandRequest implements StopBackgroundCommandRequest {
  const _StopBackgroundCommandRequest({required this.sessionId, required this.commandId});
  factory _StopBackgroundCommandRequest.fromJson(Map<String, dynamic> json) => _$StopBackgroundCommandRequestFromJson(json);

/// The root session the command belongs to.
@override final  String sessionId;
/// An [ActiveSessionBackgroundCommand.id].
@override final  String commandId;

/// Create a copy of StopBackgroundCommandRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StopBackgroundCommandRequestCopyWith<_StopBackgroundCommandRequest> get copyWith => __$StopBackgroundCommandRequestCopyWithImpl<_StopBackgroundCommandRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StopBackgroundCommandRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StopBackgroundCommandRequest&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.commandId, commandId) || other.commandId == commandId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,commandId);
}

@override
String toString() {
    return 'StopBackgroundCommandRequest(sessionId: $sessionId, commandId: $commandId)';
}


}

/// @nodoc
abstract mixin class _$StopBackgroundCommandRequestCopyWith<$Res> implements $StopBackgroundCommandRequestCopyWith<$Res> {
  factory _$StopBackgroundCommandRequestCopyWith(_StopBackgroundCommandRequest value, $Res Function(_StopBackgroundCommandRequest) _then) = __$StopBackgroundCommandRequestCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, String commandId
});




}
/// @nodoc
class __$StopBackgroundCommandRequestCopyWithImpl<$Res>
    implements _$StopBackgroundCommandRequestCopyWith<$Res> {
  __$StopBackgroundCommandRequestCopyWithImpl(this._self, this._then);

  final _StopBackgroundCommandRequest _self;
  final $Res Function(_StopBackgroundCommandRequest) _then;

/// Create a copy of StopBackgroundCommandRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? commandId = null,}) {
  return _then(_StopBackgroundCommandRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,commandId: null == commandId ? _self.commandId : commandId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

StopBackgroundCommandResponse _$StopBackgroundCommandResponseFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'stopped':
          return StopBackgroundCommandStopped.fromJson(
            json
          );
                case 'refused':
          return StopBackgroundCommandRefused.fromJson(
            json
          );
        
          default:
            return StopBackgroundCommandUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$StopBackgroundCommandResponse {



  /// Serializes this StopBackgroundCommandResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StopBackgroundCommandResponse);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'StopBackgroundCommandResponse()';
}


}





/// @nodoc
@JsonSerializable()

class StopBackgroundCommandStopped implements StopBackgroundCommandResponse {
  const StopBackgroundCommandStopped({ String? $type}): $type = $type ?? 'stopped';
  factory StopBackgroundCommandStopped.fromJson(Map<String, dynamic> json) => _$StopBackgroundCommandStoppedFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$StopBackgroundCommandStoppedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StopBackgroundCommandStopped);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'StopBackgroundCommandResponse.stopped()';
}


}




/// @nodoc
@JsonSerializable()

class StopBackgroundCommandRefused implements StopBackgroundCommandResponse {
  const StopBackgroundCommandRefused({required this.reason,  String? $type}): $type = $type ?? 'refused';
  factory StopBackgroundCommandRefused.fromJson(Map<String, dynamic> json) => _$StopBackgroundCommandRefusedFromJson(json);

/// Why, as a sentence for the user: the harness plugin's, or the
/// bridge's when the harness cannot stop a command at all.
 final  String reason;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$StopBackgroundCommandRefusedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StopBackgroundCommandRefused&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'StopBackgroundCommandResponse.refused(reason: $reason)';
}


}




/// @nodoc
@JsonSerializable()

class StopBackgroundCommandUnknown implements StopBackgroundCommandResponse {
  const StopBackgroundCommandUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory StopBackgroundCommandUnknown.fromJson(Map<String, dynamic> json) => _$StopBackgroundCommandUnknownFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$StopBackgroundCommandUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StopBackgroundCommandUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'StopBackgroundCommandResponse.unknown()';
}


}




// dart format on
