// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'control_message.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
ControlMessage _$ControlMessageFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'token_request':
          return ControlTokenRequest.fromJson(
            json
          );
                case 'token_response':
          return ControlTokenResponse.fromJson(
            json
          );
                case 'token_retry_later':
          return ControlTokenRetryLater.fromJson(
            json
          );
                case 'status':
          return ControlStatus.fromJson(
            json
          );
                case 'prompt_request':
          return ControlPromptRequest.fromJson(
            json
          );
                case 'prompt_response':
          return ControlPromptResponse.fromJson(
            json
          );
                case 'shutdown':
          return ControlShutdown.fromJson(
            json
          );
                case 'unregister_and_exit':
          return ControlUnregisterAndExit.fromJson(
            json
          );
                case 'registered':
          return ControlRegistered.fromJson(
            json
          );
                case 'update_availability':
          return ControlUpdateAvailability.fromJson(
            json
          );
                case 'check_for_updates':
          return ControlCheckForUpdates.fromJson(
            json
          );
                case 'update_check_finished':
          return ControlUpdateCheckFinished.fromJson(
            json
          );
                case 'restart_to_update':
          return ControlRestartToUpdate.fromJson(
            json
          );
                case 'restart_impact_request':
          return ControlRestartImpactRequest.fromJson(
            json
          );
                case 'restart_impact_response':
          return ControlRestartImpactResponse.fromJson(
            json
          );
                case 'restart_when_idle':
          return ControlRestartWhenIdle.fromJson(
            json
          );
                case 'cancel_scheduled_restart':
          return ControlCancelScheduledRestart.fromJson(
            json
          );
                case 'update_offer':
          return ControlUpdateOffer.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'type',
  'ControlMessage',
  'Invalid union type "${json['type']}"!'
);
        }
      
}

/// @nodoc
mixin _$ControlMessage {



  /// Serializes this ControlMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlMessage);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ControlMessage()';
}


}

/// @nodoc
class $ControlMessageCopyWith<$Res>  {
$ControlMessageCopyWith(ControlMessage _, $Res Function(ControlMessage) __);
}



/// @nodoc
@JsonSerializable()

class ControlTokenRequest implements ControlMessage {
  const ControlTokenRequest({required this.id, this.forceRefresh = false,  String? $type}): $type = $type ?? 'token_request';
  factory ControlTokenRequest.fromJson(Map<String, dynamic> json) => _$ControlTokenRequestFromJson(json);

 final  String id;
@JsonKey() final  bool forceRefresh;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlTokenRequestCopyWith<ControlTokenRequest> get copyWith => _$ControlTokenRequestCopyWithImpl<ControlTokenRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlTokenRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlTokenRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.forceRefresh, forceRefresh) || other.forceRefresh == forceRefresh));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,forceRefresh);
}

@override
String toString() {
    return 'ControlMessage.tokenRequest(id: $id, forceRefresh: $forceRefresh)';
}


}

/// @nodoc
abstract mixin class $ControlTokenRequestCopyWith<$Res> implements $ControlMessageCopyWith<$Res> {
  factory $ControlTokenRequestCopyWith(ControlTokenRequest value, $Res Function(ControlTokenRequest) _then) = _$ControlTokenRequestCopyWithImpl;
@useResult
$Res call({
 String id, bool forceRefresh
});




}
/// @nodoc
class _$ControlTokenRequestCopyWithImpl<$Res>
    implements $ControlTokenRequestCopyWith<$Res> {
  _$ControlTokenRequestCopyWithImpl(this._self, this._then);

  final ControlTokenRequest _self;
  final $Res Function(ControlTokenRequest) _then;

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? forceRefresh = null,}) {
  return _then(ControlTokenRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,forceRefresh: null == forceRefresh ? _self.forceRefresh : forceRefresh // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
@JsonSerializable()

class ControlTokenResponse implements ControlMessage {
  const ControlTokenResponse({required this.id, required this.accessToken,  String? $type}): $type = $type ?? 'token_response';
  factory ControlTokenResponse.fromJson(Map<String, dynamic> json) => _$ControlTokenResponseFromJson(json);

 final  String id;
 final  String? accessToken;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlTokenResponseCopyWith<ControlTokenResponse> get copyWith => _$ControlTokenResponseCopyWithImpl<ControlTokenResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlTokenResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlTokenResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.accessToken, accessToken) || other.accessToken == accessToken));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,accessToken);
}

@override
String toString() {
    return 'ControlMessage.tokenResponse(id: $id, accessToken: $accessToken)';
}


}

/// @nodoc
abstract mixin class $ControlTokenResponseCopyWith<$Res> implements $ControlMessageCopyWith<$Res> {
  factory $ControlTokenResponseCopyWith(ControlTokenResponse value, $Res Function(ControlTokenResponse) _then) = _$ControlTokenResponseCopyWithImpl;
@useResult
$Res call({
 String id, String? accessToken
});




}
/// @nodoc
class _$ControlTokenResponseCopyWithImpl<$Res>
    implements $ControlTokenResponseCopyWith<$Res> {
  _$ControlTokenResponseCopyWithImpl(this._self, this._then);

  final ControlTokenResponse _self;
  final $Res Function(ControlTokenResponse) _then;

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? accessToken = freezed,}) {
  return _then(ControlTokenResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,accessToken: freezed == accessToken ? _self.accessToken : accessToken // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class ControlTokenRetryLater implements ControlMessage {
  const ControlTokenRetryLater({required this.id,  String? $type}): $type = $type ?? 'token_retry_later';
  factory ControlTokenRetryLater.fromJson(Map<String, dynamic> json) => _$ControlTokenRetryLaterFromJson(json);

 final  String id;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlTokenRetryLaterCopyWith<ControlTokenRetryLater> get copyWith => _$ControlTokenRetryLaterCopyWithImpl<ControlTokenRetryLater>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlTokenRetryLaterToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlTokenRetryLater&&(identical(other.id, id) || other.id == id));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id);
}

@override
String toString() {
    return 'ControlMessage.tokenRetryLater(id: $id)';
}


}

/// @nodoc
abstract mixin class $ControlTokenRetryLaterCopyWith<$Res> implements $ControlMessageCopyWith<$Res> {
  factory $ControlTokenRetryLaterCopyWith(ControlTokenRetryLater value, $Res Function(ControlTokenRetryLater) _then) = _$ControlTokenRetryLaterCopyWithImpl;
@useResult
$Res call({
 String id
});




}
/// @nodoc
class _$ControlTokenRetryLaterCopyWithImpl<$Res>
    implements $ControlTokenRetryLaterCopyWith<$Res> {
  _$ControlTokenRetryLaterCopyWithImpl(this._self, this._then);

  final ControlTokenRetryLater _self;
  final $Res Function(ControlTokenRetryLater) _then;

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,}) {
  return _then(ControlTokenRetryLater(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class ControlStatus implements ControlMessage {
  const ControlStatus({required this.startup, required this.relay, required  List<ControlUnhealthyPlugin> unhealthyPlugins, this.activeSessionCount = 0,  String? $type}): _unhealthyPlugins = unhealthyPlugins,$type = $type ?? 'status';
  factory ControlStatus.fromJson(Map<String, dynamic> json) => _$ControlStatusFromJson(json);

 final  ControlStartupState startup;
 final  ControlRelayConnectionState relay;
 final  List<ControlUnhealthyPlugin> _unhealthyPlugins;
 List<ControlUnhealthyPlugin> get unhealthyPlugins {
  if (_unhealthyPlugins is EqualUnmodifiableListView) return _unhealthyPlugins;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_unhealthyPlugins);
}

@JsonKey() final  int activeSessionCount;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlStatusCopyWith<ControlStatus> get copyWith => _$ControlStatusCopyWithImpl<ControlStatus>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlStatusToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlStatus&&(identical(other.startup, startup) || other.startup == startup)&&(identical(other.relay, relay) || other.relay == relay)&&const DeepCollectionEquality().equals(other.unhealthyPlugins, _unhealthyPlugins)&&(identical(other.activeSessionCount, activeSessionCount) || other.activeSessionCount == activeSessionCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,startup,relay,const DeepCollectionEquality().hash(_unhealthyPlugins),activeSessionCount);
}

@override
String toString() {
    return 'ControlMessage.status(startup: $startup, relay: $relay, unhealthyPlugins: $unhealthyPlugins, activeSessionCount: $activeSessionCount)';
}


}

/// @nodoc
abstract mixin class $ControlStatusCopyWith<$Res> implements $ControlMessageCopyWith<$Res> {
  factory $ControlStatusCopyWith(ControlStatus value, $Res Function(ControlStatus) _then) = _$ControlStatusCopyWithImpl;
@useResult
$Res call({
 ControlStartupState startup, ControlRelayConnectionState relay, List<ControlUnhealthyPlugin> unhealthyPlugins, int activeSessionCount
});




}
/// @nodoc
class _$ControlStatusCopyWithImpl<$Res>
    implements $ControlStatusCopyWith<$Res> {
  _$ControlStatusCopyWithImpl(this._self, this._then);

  final ControlStatus _self;
  final $Res Function(ControlStatus) _then;

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? startup = null,Object? relay = null,Object? unhealthyPlugins = null,Object? activeSessionCount = null,}) {
  return _then(ControlStatus(
startup: null == startup ? _self.startup : startup // ignore: cast_nullable_to_non_nullable
as ControlStartupState,relay: null == relay ? _self.relay : relay // ignore: cast_nullable_to_non_nullable
as ControlRelayConnectionState,unhealthyPlugins: null == unhealthyPlugins ? _self._unhealthyPlugins : unhealthyPlugins // ignore: cast_nullable_to_non_nullable
as List<ControlUnhealthyPlugin>,activeSessionCount: null == activeSessionCount ? _self.activeSessionCount : activeSessionCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class ControlPromptRequest implements ControlMessage {
  const ControlPromptRequest({required this.id, required this.message,  String? $type}): $type = $type ?? 'prompt_request';
  factory ControlPromptRequest.fromJson(Map<String, dynamic> json) => _$ControlPromptRequestFromJson(json);

 final  String id;
 final  String? message;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlPromptRequestCopyWith<ControlPromptRequest> get copyWith => _$ControlPromptRequestCopyWithImpl<ControlPromptRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlPromptRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlPromptRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,message);
}

@override
String toString() {
    return 'ControlMessage.promptRequest(id: $id, message: $message)';
}


}

/// @nodoc
abstract mixin class $ControlPromptRequestCopyWith<$Res> implements $ControlMessageCopyWith<$Res> {
  factory $ControlPromptRequestCopyWith(ControlPromptRequest value, $Res Function(ControlPromptRequest) _then) = _$ControlPromptRequestCopyWithImpl;
@useResult
$Res call({
 String id, String? message
});




}
/// @nodoc
class _$ControlPromptRequestCopyWithImpl<$Res>
    implements $ControlPromptRequestCopyWith<$Res> {
  _$ControlPromptRequestCopyWithImpl(this._self, this._then);

  final ControlPromptRequest _self;
  final $Res Function(ControlPromptRequest) _then;

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? message = freezed,}) {
  return _then(ControlPromptRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class ControlPromptResponse implements ControlMessage {
  const ControlPromptResponse({required this.id, required this.accepted,  String? $type}): $type = $type ?? 'prompt_response';
  factory ControlPromptResponse.fromJson(Map<String, dynamic> json) => _$ControlPromptResponseFromJson(json);

 final  String id;
 final  bool accepted;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlPromptResponseCopyWith<ControlPromptResponse> get copyWith => _$ControlPromptResponseCopyWithImpl<ControlPromptResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlPromptResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlPromptResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.accepted, accepted) || other.accepted == accepted));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,accepted);
}

@override
String toString() {
    return 'ControlMessage.promptResponse(id: $id, accepted: $accepted)';
}


}

/// @nodoc
abstract mixin class $ControlPromptResponseCopyWith<$Res> implements $ControlMessageCopyWith<$Res> {
  factory $ControlPromptResponseCopyWith(ControlPromptResponse value, $Res Function(ControlPromptResponse) _then) = _$ControlPromptResponseCopyWithImpl;
@useResult
$Res call({
 String id, bool accepted
});




}
/// @nodoc
class _$ControlPromptResponseCopyWithImpl<$Res>
    implements $ControlPromptResponseCopyWith<$Res> {
  _$ControlPromptResponseCopyWithImpl(this._self, this._then);

  final ControlPromptResponse _self;
  final $Res Function(ControlPromptResponse) _then;

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? accepted = null,}) {
  return _then(ControlPromptResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,accepted: null == accepted ? _self.accepted : accepted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
@JsonSerializable()

class ControlShutdown implements ControlMessage {
  const ControlShutdown({ String? $type}): $type = $type ?? 'shutdown';
  factory ControlShutdown.fromJson(Map<String, dynamic> json) => _$ControlShutdownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$ControlShutdownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlShutdown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ControlMessage.shutdown()';
}


}




/// @nodoc
@JsonSerializable()

class ControlUnregisterAndExit implements ControlMessage {
  const ControlUnregisterAndExit({ String? $type}): $type = $type ?? 'unregister_and_exit';
  factory ControlUnregisterAndExit.fromJson(Map<String, dynamic> json) => _$ControlUnregisterAndExitFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$ControlUnregisterAndExitToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlUnregisterAndExit);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ControlMessage.unregisterAndExit()';
}


}




/// @nodoc
@JsonSerializable()

class ControlRegistered implements ControlMessage {
  const ControlRegistered({required this.bridgeId, required this.identityKey,  String? $type}): $type = $type ?? 'registered';
  factory ControlRegistered.fromJson(Map<String, dynamic> json) => _$ControlRegisteredFromJson(json);

 final  String bridgeId;
 final  String identityKey;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlRegisteredCopyWith<ControlRegistered> get copyWith => _$ControlRegisteredCopyWithImpl<ControlRegistered>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlRegisteredToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlRegistered&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.identityKey, identityKey) || other.identityKey == identityKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId,identityKey);
}

@override
String toString() {
    return 'ControlMessage.registered(bridgeId: $bridgeId, identityKey: $identityKey)';
}


}

/// @nodoc
abstract mixin class $ControlRegisteredCopyWith<$Res> implements $ControlMessageCopyWith<$Res> {
  factory $ControlRegisteredCopyWith(ControlRegistered value, $Res Function(ControlRegistered) _then) = _$ControlRegisteredCopyWithImpl;
@useResult
$Res call({
 String bridgeId, String identityKey
});




}
/// @nodoc
class _$ControlRegisteredCopyWithImpl<$Res>
    implements $ControlRegisteredCopyWith<$Res> {
  _$ControlRegisteredCopyWithImpl(this._self, this._then);

  final ControlRegistered _self;
  final $Res Function(ControlRegistered) _then;

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,Object? identityKey = null,}) {
  return _then(ControlRegistered(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,identityKey: null == identityKey ? _self.identityKey : identityKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class ControlUpdateAvailability implements ControlMessage {
  const ControlUpdateAvailability({required this.ready,  String? $type}): $type = $type ?? 'update_availability';
  factory ControlUpdateAvailability.fromJson(Map<String, dynamic> json) => _$ControlUpdateAvailabilityFromJson(json);

 final  DesktopUpdateVersion? ready;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlUpdateAvailabilityCopyWith<ControlUpdateAvailability> get copyWith => _$ControlUpdateAvailabilityCopyWithImpl<ControlUpdateAvailability>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlUpdateAvailabilityToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlUpdateAvailability&&(identical(other.ready, ready) || other.ready == ready));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,ready);
}

@override
String toString() {
    return 'ControlMessage.updateAvailability(ready: $ready)';
}


}

/// @nodoc
abstract mixin class $ControlUpdateAvailabilityCopyWith<$Res> implements $ControlMessageCopyWith<$Res> {
  factory $ControlUpdateAvailabilityCopyWith(ControlUpdateAvailability value, $Res Function(ControlUpdateAvailability) _then) = _$ControlUpdateAvailabilityCopyWithImpl;
@useResult
$Res call({
 DesktopUpdateVersion? ready
});


$DesktopUpdateVersionCopyWith<$Res>? get ready;

}
/// @nodoc
class _$ControlUpdateAvailabilityCopyWithImpl<$Res>
    implements $ControlUpdateAvailabilityCopyWith<$Res> {
  _$ControlUpdateAvailabilityCopyWithImpl(this._self, this._then);

  final ControlUpdateAvailability _self;
  final $Res Function(ControlUpdateAvailability) _then;

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? ready = freezed,}) {
  return _then(ControlUpdateAvailability(
ready: freezed == ready ? _self.ready : ready // ignore: cast_nullable_to_non_nullable
as DesktopUpdateVersion?,
  ));
}

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DesktopUpdateVersionCopyWith<$Res>? get ready {
    if (_self.ready == null) {
    return null;
  }

  return $DesktopUpdateVersionCopyWith<$Res>(_self.ready!, (value) {
    return _then(_self.copyWith(ready: value));
  });
}
}

/// @nodoc
@JsonSerializable()

class ControlCheckForUpdates implements ControlMessage {
  const ControlCheckForUpdates({ String? $type}): $type = $type ?? 'check_for_updates';
  factory ControlCheckForUpdates.fromJson(Map<String, dynamic> json) => _$ControlCheckForUpdatesFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$ControlCheckForUpdatesToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlCheckForUpdates);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ControlMessage.checkForUpdates()';
}


}




/// @nodoc
@JsonSerializable()

class ControlUpdateCheckFinished implements ControlMessage {
  const ControlUpdateCheckFinished({required this.result,  String? $type}): $type = $type ?? 'update_check_finished';
  factory ControlUpdateCheckFinished.fromJson(Map<String, dynamic> json) => _$ControlUpdateCheckFinishedFromJson(json);

 final  DesktopUpdateCheckResult result;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlUpdateCheckFinishedCopyWith<ControlUpdateCheckFinished> get copyWith => _$ControlUpdateCheckFinishedCopyWithImpl<ControlUpdateCheckFinished>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlUpdateCheckFinishedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlUpdateCheckFinished&&(identical(other.result, result) || other.result == result));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,result);
}

@override
String toString() {
    return 'ControlMessage.updateCheckFinished(result: $result)';
}


}

/// @nodoc
abstract mixin class $ControlUpdateCheckFinishedCopyWith<$Res> implements $ControlMessageCopyWith<$Res> {
  factory $ControlUpdateCheckFinishedCopyWith(ControlUpdateCheckFinished value, $Res Function(ControlUpdateCheckFinished) _then) = _$ControlUpdateCheckFinishedCopyWithImpl;
@useResult
$Res call({
 DesktopUpdateCheckResult result
});




}
/// @nodoc
class _$ControlUpdateCheckFinishedCopyWithImpl<$Res>
    implements $ControlUpdateCheckFinishedCopyWith<$Res> {
  _$ControlUpdateCheckFinishedCopyWithImpl(this._self, this._then);

  final ControlUpdateCheckFinished _self;
  final $Res Function(ControlUpdateCheckFinished) _then;

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? result = null,}) {
  return _then(ControlUpdateCheckFinished(
result: null == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as DesktopUpdateCheckResult,
  ));
}


}

/// @nodoc
@JsonSerializable()

class ControlRestartToUpdate implements ControlMessage {
  const ControlRestartToUpdate({ String? $type}): $type = $type ?? 'restart_to_update';
  factory ControlRestartToUpdate.fromJson(Map<String, dynamic> json) => _$ControlRestartToUpdateFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$ControlRestartToUpdateToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlRestartToUpdate);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ControlMessage.restartToUpdate()';
}


}




/// @nodoc
@JsonSerializable()

class ControlRestartImpactRequest implements ControlMessage {
  const ControlRestartImpactRequest({required this.id,  String? $type}): $type = $type ?? 'restart_impact_request';
  factory ControlRestartImpactRequest.fromJson(Map<String, dynamic> json) => _$ControlRestartImpactRequestFromJson(json);

 final  String id;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlRestartImpactRequestCopyWith<ControlRestartImpactRequest> get copyWith => _$ControlRestartImpactRequestCopyWithImpl<ControlRestartImpactRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlRestartImpactRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlRestartImpactRequest&&(identical(other.id, id) || other.id == id));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id);
}

@override
String toString() {
    return 'ControlMessage.restartImpactRequest(id: $id)';
}


}

/// @nodoc
abstract mixin class $ControlRestartImpactRequestCopyWith<$Res> implements $ControlMessageCopyWith<$Res> {
  factory $ControlRestartImpactRequestCopyWith(ControlRestartImpactRequest value, $Res Function(ControlRestartImpactRequest) _then) = _$ControlRestartImpactRequestCopyWithImpl;
@useResult
$Res call({
 String id
});




}
/// @nodoc
class _$ControlRestartImpactRequestCopyWithImpl<$Res>
    implements $ControlRestartImpactRequestCopyWith<$Res> {
  _$ControlRestartImpactRequestCopyWithImpl(this._self, this._then);

  final ControlRestartImpactRequest _self;
  final $Res Function(ControlRestartImpactRequest) _then;

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,}) {
  return _then(ControlRestartImpactRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class ControlRestartImpactResponse implements ControlMessage {
  const ControlRestartImpactResponse({required this.id, required this.impact,  String? $type}): $type = $type ?? 'restart_impact_response';
  factory ControlRestartImpactResponse.fromJson(Map<String, dynamic> json) => _$ControlRestartImpactResponseFromJson(json);

 final  String id;
 final  RestartImpact? impact;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlRestartImpactResponseCopyWith<ControlRestartImpactResponse> get copyWith => _$ControlRestartImpactResponseCopyWithImpl<ControlRestartImpactResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlRestartImpactResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlRestartImpactResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.impact, impact) || other.impact == impact));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,impact);
}

@override
String toString() {
    return 'ControlMessage.restartImpactResponse(id: $id, impact: $impact)';
}


}

/// @nodoc
abstract mixin class $ControlRestartImpactResponseCopyWith<$Res> implements $ControlMessageCopyWith<$Res> {
  factory $ControlRestartImpactResponseCopyWith(ControlRestartImpactResponse value, $Res Function(ControlRestartImpactResponse) _then) = _$ControlRestartImpactResponseCopyWithImpl;
@useResult
$Res call({
 String id, RestartImpact? impact
});


$RestartImpactCopyWith<$Res>? get impact;

}
/// @nodoc
class _$ControlRestartImpactResponseCopyWithImpl<$Res>
    implements $ControlRestartImpactResponseCopyWith<$Res> {
  _$ControlRestartImpactResponseCopyWithImpl(this._self, this._then);

  final ControlRestartImpactResponse _self;
  final $Res Function(ControlRestartImpactResponse) _then;

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? impact = freezed,}) {
  return _then(ControlRestartImpactResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,impact: freezed == impact ? _self.impact : impact // ignore: cast_nullable_to_non_nullable
as RestartImpact?,
  ));
}

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RestartImpactCopyWith<$Res>? get impact {
    if (_self.impact == null) {
    return null;
  }

  return $RestartImpactCopyWith<$Res>(_self.impact!, (value) {
    return _then(_self.copyWith(impact: value));
  });
}
}

/// @nodoc
@JsonSerializable()

class ControlRestartWhenIdle implements ControlMessage {
  const ControlRestartWhenIdle({ String? $type}): $type = $type ?? 'restart_when_idle';
  factory ControlRestartWhenIdle.fromJson(Map<String, dynamic> json) => _$ControlRestartWhenIdleFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$ControlRestartWhenIdleToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlRestartWhenIdle);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ControlMessage.restartWhenIdle()';
}


}




/// @nodoc
@JsonSerializable()

class ControlCancelScheduledRestart implements ControlMessage {
  const ControlCancelScheduledRestart({ String? $type}): $type = $type ?? 'cancel_scheduled_restart';
  factory ControlCancelScheduledRestart.fromJson(Map<String, dynamic> json) => _$ControlCancelScheduledRestartFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$ControlCancelScheduledRestartToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlCancelScheduledRestart);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ControlMessage.cancelScheduledRestart()';
}


}




/// @nodoc
@JsonSerializable()

class ControlUpdateOffer implements ControlMessage {
  const ControlUpdateOffer({required this.offer,  String? $type}): $type = $type ?? 'update_offer';
  factory ControlUpdateOffer.fromJson(Map<String, dynamic> json) => _$ControlUpdateOfferFromJson(json);

 final  DesktopUpdateOffer offer;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlUpdateOfferCopyWith<ControlUpdateOffer> get copyWith => _$ControlUpdateOfferCopyWithImpl<ControlUpdateOffer>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlUpdateOfferToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlUpdateOffer&&(identical(other.offer, offer) || other.offer == offer));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,offer);
}

@override
String toString() {
    return 'ControlMessage.updateOffer(offer: $offer)';
}


}

/// @nodoc
abstract mixin class $ControlUpdateOfferCopyWith<$Res> implements $ControlMessageCopyWith<$Res> {
  factory $ControlUpdateOfferCopyWith(ControlUpdateOffer value, $Res Function(ControlUpdateOffer) _then) = _$ControlUpdateOfferCopyWithImpl;
@useResult
$Res call({
 DesktopUpdateOffer offer
});


$DesktopUpdateOfferCopyWith<$Res> get offer;

}
/// @nodoc
class _$ControlUpdateOfferCopyWithImpl<$Res>
    implements $ControlUpdateOfferCopyWith<$Res> {
  _$ControlUpdateOfferCopyWithImpl(this._self, this._then);

  final ControlUpdateOffer _self;
  final $Res Function(ControlUpdateOffer) _then;

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? offer = null,}) {
  return _then(ControlUpdateOffer(
offer: null == offer ? _self.offer : offer // ignore: cast_nullable_to_non_nullable
as DesktopUpdateOffer,
  ));
}

/// Create a copy of ControlMessage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DesktopUpdateOfferCopyWith<$Res> get offer {
  
  return $DesktopUpdateOfferCopyWith<$Res>(_self.offer, (value) {
    return _then(_self.copyWith(offer: value));
  });
}
}


/// @nodoc
mixin _$ControlUnhealthyPlugin {

 String get displayName; ControlUnhealthyPluginState get state;/// What the user can do about it, when the bridge has a hint.
 String? get actionHint;
/// Create a copy of ControlUnhealthyPlugin
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ControlUnhealthyPluginCopyWith<ControlUnhealthyPlugin> get copyWith => _$ControlUnhealthyPluginCopyWithImpl<ControlUnhealthyPlugin>(this as ControlUnhealthyPlugin, _$identity);

  /// Serializes this ControlUnhealthyPlugin to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ControlUnhealthyPlugin;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ControlUnhealthyPlugin&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.actionHint, _this.actionHint) || other.actionHint == _this.actionHint));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ControlUnhealthyPlugin;
  return Object.hash(runtimeType,_this.displayName,_this.state,_this.actionHint);
}

@override
String toString() {
  final _this = this as ControlUnhealthyPlugin;
  return 'ControlUnhealthyPlugin(displayName: ${_this.displayName}, state: ${_this.state}, actionHint: ${_this.actionHint})';
}


}

/// @nodoc
abstract mixin class $ControlUnhealthyPluginCopyWith<$Res>  {
  factory $ControlUnhealthyPluginCopyWith(ControlUnhealthyPlugin value, $Res Function(ControlUnhealthyPlugin) _then) = _$ControlUnhealthyPluginCopyWithImpl;
@useResult
$Res call({
 String displayName, ControlUnhealthyPluginState state, String? actionHint
});




}
/// @nodoc
class _$ControlUnhealthyPluginCopyWithImpl<$Res>
    implements $ControlUnhealthyPluginCopyWith<$Res> {
  _$ControlUnhealthyPluginCopyWithImpl(this._self, this._then);

  final ControlUnhealthyPlugin _self;
  final $Res Function(ControlUnhealthyPlugin) _then;

/// Create a copy of ControlUnhealthyPlugin
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? displayName = null,Object? state = null,Object? actionHint = freezed,}) {
  return _then(ControlUnhealthyPlugin(
displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as ControlUnhealthyPluginState,actionHint: freezed == actionHint ? _self.actionHint : actionHint // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _ControlUnhealthyPlugin implements ControlUnhealthyPlugin {
  const _ControlUnhealthyPlugin({required this.displayName, required this.state, required this.actionHint});
  factory _ControlUnhealthyPlugin.fromJson(Map<String, dynamic> json) => _$ControlUnhealthyPluginFromJson(json);

@override final  String displayName;
@override final  ControlUnhealthyPluginState state;
/// What the user can do about it, when the bridge has a hint.
@override final  String? actionHint;

/// Create a copy of ControlUnhealthyPlugin
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ControlUnhealthyPluginCopyWith<_ControlUnhealthyPlugin> get copyWith => __$ControlUnhealthyPluginCopyWithImpl<_ControlUnhealthyPlugin>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ControlUnhealthyPluginToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ControlUnhealthyPlugin&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.state, state) || other.state == state)&&(identical(other.actionHint, actionHint) || other.actionHint == actionHint));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,displayName,state,actionHint);
}

@override
String toString() {
    return 'ControlUnhealthyPlugin(displayName: $displayName, state: $state, actionHint: $actionHint)';
}


}

/// @nodoc
abstract mixin class _$ControlUnhealthyPluginCopyWith<$Res> implements $ControlUnhealthyPluginCopyWith<$Res> {
  factory _$ControlUnhealthyPluginCopyWith(_ControlUnhealthyPlugin value, $Res Function(_ControlUnhealthyPlugin) _then) = __$ControlUnhealthyPluginCopyWithImpl;
@override @useResult
$Res call({
 String displayName, ControlUnhealthyPluginState state, String? actionHint
});




}
/// @nodoc
class __$ControlUnhealthyPluginCopyWithImpl<$Res>
    implements _$ControlUnhealthyPluginCopyWith<$Res> {
  __$ControlUnhealthyPluginCopyWithImpl(this._self, this._then);

  final _ControlUnhealthyPlugin _self;
  final $Res Function(_ControlUnhealthyPlugin) _then;

/// Create a copy of ControlUnhealthyPlugin
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? displayName = null,Object? state = null,Object? actionHint = freezed,}) {
  return _then(_ControlUnhealthyPlugin(
displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as ControlUnhealthyPluginState,actionHint: freezed == actionHint ? _self.actionHint : actionHint // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
