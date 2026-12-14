// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'messages.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
RelayMessage _$RelayMessageFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'request':
          return RelayRequest.fromJson(
            json
          );
                case 'response':
          return RelayResponse.fromJson(
            json
          );
                case 'sse_event':
          return RelaySseEvent.fromJson(
            json
          );
                case 'sse_subscribe':
          return RelaySseSubscribe.fromJson(
            json
          );
                case 'sse_unsubscribe':
          return RelaySseUnsubscribe.fromJson(
            json
          );
                case 'session_view':
          return RelaySessionView.fromJson(
            json
          );
                case 'project_view':
          return RelayProjectView.fromJson(
            json
          );
                case 'key_exchange':
          return RelayKeyExchange.fromJson(
            json
          );
                case 'ready':
          return RelayReady.fromJson(
            json
          );
                case 'key_exchange_rejected':
          return RelayKeyExchangeRejected.fromJson(
            json
          );
                case 'resume':
          return RelayResume.fromJson(
            json
          );
                case 'resume_ack':
          return RelayResumeAck.fromJson(
            json
          );
                case 'rekey_required':
          return RelayRekeyRequired.fromJson(
            json
          );
                case 'bridge_connection_notification_policy':
          return RelayBridgeConnectionNotificationPolicy.fromJson(
            json
          );
                case 'bridge_connection_observed':
          return RelayBridgeConnectionObserved.fromJson(
            json
          );
                case 'auth':
          return AuthRelayMessage.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'type',
  'RelayMessage',
  'Invalid union type "${json['type']}"!'
);
        }
      
}

/// @nodoc
mixin _$RelayMessage {



  /// Serializes this RelayMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayMessage);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'RelayMessage()';
}


}

/// @nodoc
class $RelayMessageCopyWith<$Res>  {
$RelayMessageCopyWith(RelayMessage _, $Res Function(RelayMessage) __);
}



/// @nodoc
@JsonSerializable()

class RelayRequest implements RelayMessage {
  const RelayRequest({required this.id, required this.method, required this.path, required  Map<String, String> headers, required this.body, this.acceptsDeflatedResponse = false,  String? $type}): _headers = headers,$type = $type ?? 'request';
  factory RelayRequest.fromJson(Map<String, dynamic> json) => _$RelayRequestFromJson(json);

 final  String id;
 final  String method;
 final  String path;
 final  Map<String, String> _headers;
 Map<String, String> get headers {
  if (_headers is EqualUnmodifiableMapView) return _headers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_headers);
}

 final  String? body;
@JsonKey() final  bool acceptsDeflatedResponse;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RelayRequestCopyWith<RelayRequest> get copyWith => _$RelayRequestCopyWithImpl<RelayRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RelayRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.method, method) || other.method == method)&&(identical(other.path, path) || other.path == path)&&const DeepCollectionEquality().equals(other.headers, _headers)&&(identical(other.body, body) || other.body == body)&&(identical(other.acceptsDeflatedResponse, acceptsDeflatedResponse) || other.acceptsDeflatedResponse == acceptsDeflatedResponse));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,method,path,const DeepCollectionEquality().hash(_headers),body,acceptsDeflatedResponse);
}

@override
String toString() {
    return 'RelayMessage.request(id: $id, method: $method, path: $path, headers: $headers, body: $body, acceptsDeflatedResponse: $acceptsDeflatedResponse)';
}


}

/// @nodoc
abstract mixin class $RelayRequestCopyWith<$Res> implements $RelayMessageCopyWith<$Res> {
  factory $RelayRequestCopyWith(RelayRequest value, $Res Function(RelayRequest) _then) = _$RelayRequestCopyWithImpl;
@useResult
$Res call({
 String id, String method, String path, Map<String, String> headers, String? body, bool acceptsDeflatedResponse
});




}
/// @nodoc
class _$RelayRequestCopyWithImpl<$Res>
    implements $RelayRequestCopyWith<$Res> {
  _$RelayRequestCopyWithImpl(this._self, this._then);

  final RelayRequest _self;
  final $Res Function(RelayRequest) _then;

/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? method = null,Object? path = null,Object? headers = null,Object? body = freezed,Object? acceptsDeflatedResponse = null,}) {
  return _then(RelayRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,headers: null == headers ? _self._headers : headers // ignore: cast_nullable_to_non_nullable
as Map<String, String>,body: freezed == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String?,acceptsDeflatedResponse: null == acceptsDeflatedResponse ? _self.acceptsDeflatedResponse : acceptsDeflatedResponse // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
@JsonSerializable()

class RelayResponse implements RelayMessage {
  const RelayResponse({required this.id, required this.status, required  Map<String, String> headers, required this.body,  String? $type}): _headers = headers,$type = $type ?? 'response';
  factory RelayResponse.fromJson(Map<String, dynamic> json) => _$RelayResponseFromJson(json);

 final  String id;
 final  int status;
 final  Map<String, String> _headers;
 Map<String, String> get headers {
  if (_headers is EqualUnmodifiableMapView) return _headers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_headers);
}

 final  String? body;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RelayResponseCopyWith<RelayResponse> get copyWith => _$RelayResponseCopyWithImpl<RelayResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RelayResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.headers, _headers)&&(identical(other.body, body) || other.body == body));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,status,const DeepCollectionEquality().hash(_headers),body);
}

@override
String toString() {
    return 'RelayMessage.response(id: $id, status: $status, headers: $headers, body: $body)';
}


}

/// @nodoc
abstract mixin class $RelayResponseCopyWith<$Res> implements $RelayMessageCopyWith<$Res> {
  factory $RelayResponseCopyWith(RelayResponse value, $Res Function(RelayResponse) _then) = _$RelayResponseCopyWithImpl;
@useResult
$Res call({
 String id, int status, Map<String, String> headers, String? body
});




}
/// @nodoc
class _$RelayResponseCopyWithImpl<$Res>
    implements $RelayResponseCopyWith<$Res> {
  _$RelayResponseCopyWithImpl(this._self, this._then);

  final RelayResponse _self;
  final $Res Function(RelayResponse) _then;

/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? status = null,Object? headers = null,Object? body = freezed,}) {
  return _then(RelayResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as int,headers: null == headers ? _self._headers : headers // ignore: cast_nullable_to_non_nullable
as Map<String, String>,body: freezed == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class RelaySseEvent implements RelayMessage {
  const RelaySseEvent({required this.data,  String? $type}): $type = $type ?? 'sse_event';
  factory RelaySseEvent.fromJson(Map<String, dynamic> json) => _$RelaySseEventFromJson(json);

 final  String data;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RelaySseEventCopyWith<RelaySseEvent> get copyWith => _$RelaySseEventCopyWithImpl<RelaySseEvent>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RelaySseEventToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelaySseEvent&&(identical(other.data, data) || other.data == data));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,data);
}

@override
String toString() {
    return 'RelayMessage.sseEvent(data: $data)';
}


}

/// @nodoc
abstract mixin class $RelaySseEventCopyWith<$Res> implements $RelayMessageCopyWith<$Res> {
  factory $RelaySseEventCopyWith(RelaySseEvent value, $Res Function(RelaySseEvent) _then) = _$RelaySseEventCopyWithImpl;
@useResult
$Res call({
 String data
});




}
/// @nodoc
class _$RelaySseEventCopyWithImpl<$Res>
    implements $RelaySseEventCopyWith<$Res> {
  _$RelaySseEventCopyWithImpl(this._self, this._then);

  final RelaySseEvent _self;
  final $Res Function(RelaySseEvent) _then;

/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? data = null,}) {
  return _then(RelaySseEvent(
data: null == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class RelaySseSubscribe implements RelayMessage {
  const RelaySseSubscribe({required this.path, this.attachmentDelivery = MessageAttachmentDelivery.inline, this.acceptsDeflatedEvents = false,  String? $type}): $type = $type ?? 'sse_subscribe';
  factory RelaySseSubscribe.fromJson(Map<String, dynamic> json) => _$RelaySseSubscribeFromJson(json);

 final  String path;
@JsonKey() final  MessageAttachmentDelivery attachmentDelivery;
@JsonKey() final  bool acceptsDeflatedEvents;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RelaySseSubscribeCopyWith<RelaySseSubscribe> get copyWith => _$RelaySseSubscribeCopyWithImpl<RelaySseSubscribe>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RelaySseSubscribeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelaySseSubscribe&&(identical(other.path, path) || other.path == path)&&(identical(other.attachmentDelivery, attachmentDelivery) || other.attachmentDelivery == attachmentDelivery)&&(identical(other.acceptsDeflatedEvents, acceptsDeflatedEvents) || other.acceptsDeflatedEvents == acceptsDeflatedEvents));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,path,attachmentDelivery,acceptsDeflatedEvents);
}

@override
String toString() {
    return 'RelayMessage.sseSubscribe(path: $path, attachmentDelivery: $attachmentDelivery, acceptsDeflatedEvents: $acceptsDeflatedEvents)';
}


}

/// @nodoc
abstract mixin class $RelaySseSubscribeCopyWith<$Res> implements $RelayMessageCopyWith<$Res> {
  factory $RelaySseSubscribeCopyWith(RelaySseSubscribe value, $Res Function(RelaySseSubscribe) _then) = _$RelaySseSubscribeCopyWithImpl;
@useResult
$Res call({
 String path, MessageAttachmentDelivery attachmentDelivery, bool acceptsDeflatedEvents
});




}
/// @nodoc
class _$RelaySseSubscribeCopyWithImpl<$Res>
    implements $RelaySseSubscribeCopyWith<$Res> {
  _$RelaySseSubscribeCopyWithImpl(this._self, this._then);

  final RelaySseSubscribe _self;
  final $Res Function(RelaySseSubscribe) _then;

/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? path = null,Object? attachmentDelivery = null,Object? acceptsDeflatedEvents = null,}) {
  return _then(RelaySseSubscribe(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,attachmentDelivery: null == attachmentDelivery ? _self.attachmentDelivery : attachmentDelivery // ignore: cast_nullable_to_non_nullable
as MessageAttachmentDelivery,acceptsDeflatedEvents: null == acceptsDeflatedEvents ? _self.acceptsDeflatedEvents : acceptsDeflatedEvents // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
@JsonSerializable()

class RelaySseUnsubscribe implements RelayMessage {
  const RelaySseUnsubscribe({ String? $type}): $type = $type ?? 'sse_unsubscribe';
  factory RelaySseUnsubscribe.fromJson(Map<String, dynamic> json) => _$RelaySseUnsubscribeFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$RelaySseUnsubscribeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelaySseUnsubscribe);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'RelayMessage.sseUnsubscribe()';
}


}




/// @nodoc
@JsonSerializable()

class RelaySessionView implements RelayMessage {
  const RelaySessionView({required this.sessionId,  String? $type}): $type = $type ?? 'session_view';
  factory RelaySessionView.fromJson(Map<String, dynamic> json) => _$RelaySessionViewFromJson(json);

 final  String? sessionId;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RelaySessionViewCopyWith<RelaySessionView> get copyWith => _$RelaySessionViewCopyWithImpl<RelaySessionView>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RelaySessionViewToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelaySessionView&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId);
}

@override
String toString() {
    return 'RelayMessage.sessionView(sessionId: $sessionId)';
}


}

/// @nodoc
abstract mixin class $RelaySessionViewCopyWith<$Res> implements $RelayMessageCopyWith<$Res> {
  factory $RelaySessionViewCopyWith(RelaySessionView value, $Res Function(RelaySessionView) _then) = _$RelaySessionViewCopyWithImpl;
@useResult
$Res call({
 String? sessionId
});




}
/// @nodoc
class _$RelaySessionViewCopyWithImpl<$Res>
    implements $RelaySessionViewCopyWith<$Res> {
  _$RelaySessionViewCopyWithImpl(this._self, this._then);

  final RelaySessionView _self;
  final $Res Function(RelaySessionView) _then;

/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? sessionId = freezed,}) {
  return _then(RelaySessionView(
sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class RelayProjectView implements RelayMessage {
  const RelayProjectView({required this.projectId,  String? $type}): $type = $type ?? 'project_view';
  factory RelayProjectView.fromJson(Map<String, dynamic> json) => _$RelayProjectViewFromJson(json);

 final  String? projectId;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RelayProjectViewCopyWith<RelayProjectView> get copyWith => _$RelayProjectViewCopyWithImpl<RelayProjectView>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RelayProjectViewToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayProjectView&&(identical(other.projectId, projectId) || other.projectId == projectId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,projectId);
}

@override
String toString() {
    return 'RelayMessage.projectView(projectId: $projectId)';
}


}

/// @nodoc
abstract mixin class $RelayProjectViewCopyWith<$Res> implements $RelayMessageCopyWith<$Res> {
  factory $RelayProjectViewCopyWith(RelayProjectView value, $Res Function(RelayProjectView) _then) = _$RelayProjectViewCopyWithImpl;
@useResult
$Res call({
 String? projectId
});




}
/// @nodoc
class _$RelayProjectViewCopyWithImpl<$Res>
    implements $RelayProjectViewCopyWith<$Res> {
  _$RelayProjectViewCopyWithImpl(this._self, this._then);

  final RelayProjectView _self;
  final $Res Function(RelayProjectView) _then;

/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? projectId = freezed,}) {
  return _then(RelayProjectView(
projectId: freezed == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class RelayKeyExchange implements RelayMessage {
  const RelayKeyExchange({required this.publicKey, required this.deviceKey, required this.signature,  String? $type}): $type = $type ?? 'key_exchange';
  factory RelayKeyExchange.fromJson(Map<String, dynamic> json) => _$RelayKeyExchangeFromJson(json);

 final  String publicKey;
 final  String? deviceKey;
 final  String? signature;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RelayKeyExchangeCopyWith<RelayKeyExchange> get copyWith => _$RelayKeyExchangeCopyWithImpl<RelayKeyExchange>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RelayKeyExchangeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayKeyExchange&&(identical(other.publicKey, publicKey) || other.publicKey == publicKey)&&(identical(other.deviceKey, deviceKey) || other.deviceKey == deviceKey)&&(identical(other.signature, signature) || other.signature == signature));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,publicKey,deviceKey,signature);
}

@override
String toString() {
    return 'RelayMessage.keyExchange(publicKey: $publicKey, deviceKey: $deviceKey, signature: $signature)';
}


}

/// @nodoc
abstract mixin class $RelayKeyExchangeCopyWith<$Res> implements $RelayMessageCopyWith<$Res> {
  factory $RelayKeyExchangeCopyWith(RelayKeyExchange value, $Res Function(RelayKeyExchange) _then) = _$RelayKeyExchangeCopyWithImpl;
@useResult
$Res call({
 String publicKey, String? deviceKey, String? signature
});




}
/// @nodoc
class _$RelayKeyExchangeCopyWithImpl<$Res>
    implements $RelayKeyExchangeCopyWith<$Res> {
  _$RelayKeyExchangeCopyWithImpl(this._self, this._then);

  final RelayKeyExchange _self;
  final $Res Function(RelayKeyExchange) _then;

/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? publicKey = null,Object? deviceKey = freezed,Object? signature = freezed,}) {
  return _then(RelayKeyExchange(
publicKey: null == publicKey ? _self.publicKey : publicKey // ignore: cast_nullable_to_non_nullable
as String,deviceKey: freezed == deviceKey ? _self.deviceKey : deviceKey // ignore: cast_nullable_to_non_nullable
as String?,signature: freezed == signature ? _self.signature : signature // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class RelayReady implements RelayMessage {
  const RelayReady({required this.publicKey, required this.roomKey, required this.bridgeId, required this.identityKey, required this.signature,  String? $type}): $type = $type ?? 'ready';
  factory RelayReady.fromJson(Map<String, dynamic> json) => _$RelayReadyFromJson(json);

 final  String publicKey;
 final  String roomKey;
 final  String? bridgeId;
 final  String? identityKey;
 final  String? signature;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RelayReadyCopyWith<RelayReady> get copyWith => _$RelayReadyCopyWithImpl<RelayReady>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RelayReadyToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayReady&&(identical(other.publicKey, publicKey) || other.publicKey == publicKey)&&(identical(other.roomKey, roomKey) || other.roomKey == roomKey)&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.identityKey, identityKey) || other.identityKey == identityKey)&&(identical(other.signature, signature) || other.signature == signature));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,publicKey,roomKey,bridgeId,identityKey,signature);
}

@override
String toString() {
    return 'RelayMessage.ready(publicKey: $publicKey, roomKey: $roomKey, bridgeId: $bridgeId, identityKey: $identityKey, signature: $signature)';
}


}

/// @nodoc
abstract mixin class $RelayReadyCopyWith<$Res> implements $RelayMessageCopyWith<$Res> {
  factory $RelayReadyCopyWith(RelayReady value, $Res Function(RelayReady) _then) = _$RelayReadyCopyWithImpl;
@useResult
$Res call({
 String publicKey, String roomKey, String? bridgeId, String? identityKey, String? signature
});




}
/// @nodoc
class _$RelayReadyCopyWithImpl<$Res>
    implements $RelayReadyCopyWith<$Res> {
  _$RelayReadyCopyWithImpl(this._self, this._then);

  final RelayReady _self;
  final $Res Function(RelayReady) _then;

/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? publicKey = null,Object? roomKey = null,Object? bridgeId = freezed,Object? identityKey = freezed,Object? signature = freezed,}) {
  return _then(RelayReady(
publicKey: null == publicKey ? _self.publicKey : publicKey // ignore: cast_nullable_to_non_nullable
as String,roomKey: null == roomKey ? _self.roomKey : roomKey // ignore: cast_nullable_to_non_nullable
as String,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,identityKey: freezed == identityKey ? _self.identityKey : identityKey // ignore: cast_nullable_to_non_nullable
as String?,signature: freezed == signature ? _self.signature : signature // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class RelayKeyExchangeRejected implements RelayMessage {
  const RelayKeyExchangeRejected({@JsonKey(unknownEnumValue: KeyExchangeRejectedReason.unknown) required this.reason,  String? $type}): $type = $type ?? 'key_exchange_rejected';
  factory RelayKeyExchangeRejected.fromJson(Map<String, dynamic> json) => _$RelayKeyExchangeRejectedFromJson(json);

@JsonKey(unknownEnumValue: KeyExchangeRejectedReason.unknown) final  KeyExchangeRejectedReason reason;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RelayKeyExchangeRejectedCopyWith<RelayKeyExchangeRejected> get copyWith => _$RelayKeyExchangeRejectedCopyWithImpl<RelayKeyExchangeRejected>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RelayKeyExchangeRejectedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayKeyExchangeRejected&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'RelayMessage.keyExchangeRejected(reason: $reason)';
}


}

/// @nodoc
abstract mixin class $RelayKeyExchangeRejectedCopyWith<$Res> implements $RelayMessageCopyWith<$Res> {
  factory $RelayKeyExchangeRejectedCopyWith(RelayKeyExchangeRejected value, $Res Function(RelayKeyExchangeRejected) _then) = _$RelayKeyExchangeRejectedCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: KeyExchangeRejectedReason.unknown) KeyExchangeRejectedReason reason
});




}
/// @nodoc
class _$RelayKeyExchangeRejectedCopyWithImpl<$Res>
    implements $RelayKeyExchangeRejectedCopyWith<$Res> {
  _$RelayKeyExchangeRejectedCopyWithImpl(this._self, this._then);

  final RelayKeyExchangeRejected _self;
  final $Res Function(RelayKeyExchangeRejected) _then;

/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,}) {
  return _then(RelayKeyExchangeRejected(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as KeyExchangeRejectedReason,
  ));
}


}

/// @nodoc
@JsonSerializable()

class RelayResume implements RelayMessage {
  const RelayResume({ String? $type}): $type = $type ?? 'resume';
  factory RelayResume.fromJson(Map<String, dynamic> json) => _$RelayResumeFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$RelayResumeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayResume);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'RelayMessage.resume()';
}


}




/// @nodoc
@JsonSerializable()

class RelayResumeAck implements RelayMessage {
  const RelayResumeAck({ String? $type}): $type = $type ?? 'resume_ack';
  factory RelayResumeAck.fromJson(Map<String, dynamic> json) => _$RelayResumeAckFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$RelayResumeAckToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayResumeAck);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'RelayMessage.resumeAck()';
}


}




/// @nodoc
@JsonSerializable()

class RelayRekeyRequired implements RelayMessage {
  const RelayRekeyRequired({ String? $type}): $type = $type ?? 'rekey_required';
  factory RelayRekeyRequired.fromJson(Map<String, dynamic> json) => _$RelayRekeyRequiredFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$RelayRekeyRequiredToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayRekeyRequired);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'RelayMessage.rekeyRequired()';
}


}




/// @nodoc
@JsonSerializable()

class RelayBridgeConnectionNotificationPolicy implements RelayMessage {
  const RelayBridgeConnectionNotificationPolicy({required this.policy,  String? $type}): $type = $type ?? 'bridge_connection_notification_policy';
  factory RelayBridgeConnectionNotificationPolicy.fromJson(Map<String, dynamic> json) => _$RelayBridgeConnectionNotificationPolicyFromJson(json);

 final  BridgeConnectionNotificationPolicy policy;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RelayBridgeConnectionNotificationPolicyCopyWith<RelayBridgeConnectionNotificationPolicy> get copyWith => _$RelayBridgeConnectionNotificationPolicyCopyWithImpl<RelayBridgeConnectionNotificationPolicy>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RelayBridgeConnectionNotificationPolicyToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayBridgeConnectionNotificationPolicy&&(identical(other.policy, policy) || other.policy == policy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,policy);
}

@override
String toString() {
    return 'RelayMessage.bridgeConnectionNotificationPolicy(policy: $policy)';
}


}

/// @nodoc
abstract mixin class $RelayBridgeConnectionNotificationPolicyCopyWith<$Res> implements $RelayMessageCopyWith<$Res> {
  factory $RelayBridgeConnectionNotificationPolicyCopyWith(RelayBridgeConnectionNotificationPolicy value, $Res Function(RelayBridgeConnectionNotificationPolicy) _then) = _$RelayBridgeConnectionNotificationPolicyCopyWithImpl;
@useResult
$Res call({
 BridgeConnectionNotificationPolicy policy
});




}
/// @nodoc
class _$RelayBridgeConnectionNotificationPolicyCopyWithImpl<$Res>
    implements $RelayBridgeConnectionNotificationPolicyCopyWith<$Res> {
  _$RelayBridgeConnectionNotificationPolicyCopyWithImpl(this._self, this._then);

  final RelayBridgeConnectionNotificationPolicy _self;
  final $Res Function(RelayBridgeConnectionNotificationPolicy) _then;

/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? policy = null,}) {
  return _then(RelayBridgeConnectionNotificationPolicy(
policy: null == policy ? _self.policy : policy // ignore: cast_nullable_to_non_nullable
as BridgeConnectionNotificationPolicy,
  ));
}


}

/// @nodoc
@JsonSerializable()

class RelayBridgeConnectionObserved implements RelayMessage {
  const RelayBridgeConnectionObserved({required this.deviceId,  String? $type}): $type = $type ?? 'bridge_connection_observed';
  factory RelayBridgeConnectionObserved.fromJson(Map<String, dynamic> json) => _$RelayBridgeConnectionObservedFromJson(json);

 final  String deviceId;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RelayBridgeConnectionObservedCopyWith<RelayBridgeConnectionObserved> get copyWith => _$RelayBridgeConnectionObservedCopyWithImpl<RelayBridgeConnectionObserved>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RelayBridgeConnectionObservedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayBridgeConnectionObserved&&(identical(other.deviceId, deviceId) || other.deviceId == deviceId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,deviceId);
}

@override
String toString() {
    return 'RelayMessage.bridgeConnectionObserved(deviceId: $deviceId)';
}


}

/// @nodoc
abstract mixin class $RelayBridgeConnectionObservedCopyWith<$Res> implements $RelayMessageCopyWith<$Res> {
  factory $RelayBridgeConnectionObservedCopyWith(RelayBridgeConnectionObserved value, $Res Function(RelayBridgeConnectionObserved) _then) = _$RelayBridgeConnectionObservedCopyWithImpl;
@useResult
$Res call({
 String deviceId
});




}
/// @nodoc
class _$RelayBridgeConnectionObservedCopyWithImpl<$Res>
    implements $RelayBridgeConnectionObservedCopyWith<$Res> {
  _$RelayBridgeConnectionObservedCopyWithImpl(this._self, this._then);

  final RelayBridgeConnectionObserved _self;
  final $Res Function(RelayBridgeConnectionObserved) _then;

/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? deviceId = null,}) {
  return _then(RelayBridgeConnectionObserved(
deviceId: null == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class AuthRelayMessage implements RelayMessage {
  const AuthRelayMessage({required this.token, required this.role, required this.bridgeId, required this.connectionNotificationPolicy,  String? $type}): $type = $type ?? 'auth';
  factory AuthRelayMessage.fromJson(Map<String, dynamic> json) => _$AuthRelayMessageFromJson(json);

 final  String token;
 final  String role;
 final  String? bridgeId;
 final  BridgeConnectionNotificationPolicy? connectionNotificationPolicy;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AuthRelayMessageCopyWith<AuthRelayMessage> get copyWith => _$AuthRelayMessageCopyWithImpl<AuthRelayMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AuthRelayMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthRelayMessage&&(identical(other.token, token) || other.token == token)&&(identical(other.role, role) || other.role == role)&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.connectionNotificationPolicy, connectionNotificationPolicy) || other.connectionNotificationPolicy == connectionNotificationPolicy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,token,role,bridgeId,connectionNotificationPolicy);
}

@override
String toString() {
    return 'RelayMessage.auth(token: $token, role: $role, bridgeId: $bridgeId, connectionNotificationPolicy: $connectionNotificationPolicy)';
}


}

/// @nodoc
abstract mixin class $AuthRelayMessageCopyWith<$Res> implements $RelayMessageCopyWith<$Res> {
  factory $AuthRelayMessageCopyWith(AuthRelayMessage value, $Res Function(AuthRelayMessage) _then) = _$AuthRelayMessageCopyWithImpl;
@useResult
$Res call({
 String token, String role, String? bridgeId, BridgeConnectionNotificationPolicy? connectionNotificationPolicy
});




}
/// @nodoc
class _$AuthRelayMessageCopyWithImpl<$Res>
    implements $AuthRelayMessageCopyWith<$Res> {
  _$AuthRelayMessageCopyWithImpl(this._self, this._then);

  final AuthRelayMessage _self;
  final $Res Function(AuthRelayMessage) _then;

/// Create a copy of RelayMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? token = null,Object? role = null,Object? bridgeId = freezed,Object? connectionNotificationPolicy = freezed,}) {
  return _then(AuthRelayMessage(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,connectionNotificationPolicy: freezed == connectionNotificationPolicy ? _self.connectionNotificationPolicy : connectionNotificationPolicy // ignore: cast_nullable_to_non_nullable
as BridgeConnectionNotificationPolicy?,
  ));
}


}

RelayNoticeMessage _$RelayNoticeMessageFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'bridge_connected':
          return BridgeConnectedMessage.fromJson(
            json
          );
                case 'bridge_disconnected':
          return BridgeDisconnectedMessage.fromJson(
            json
          );
                case 'bridge_presence':
          return BridgePresenceMessage.fromJson(
            json
          );
        
          default:
            return UnknownRelayNoticeMessage.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$RelayNoticeMessage {



  /// Serializes this RelayNoticeMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayNoticeMessage);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'RelayNoticeMessage()';
}


}

/// @nodoc
class $RelayNoticeMessageCopyWith<$Res>  {
$RelayNoticeMessageCopyWith(RelayNoticeMessage _, $Res Function(RelayNoticeMessage) __);
}



/// @nodoc
@JsonSerializable()

class BridgeConnectedMessage implements RelayNoticeMessage {
  const BridgeConnectedMessage({required this.bridgeId,  String? $type}): $type = $type ?? 'bridge_connected';
  factory BridgeConnectedMessage.fromJson(Map<String, dynamic> json) => _$BridgeConnectedMessageFromJson(json);

 final  String? bridgeId;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayNoticeMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BridgeConnectedMessageCopyWith<BridgeConnectedMessage> get copyWith => _$BridgeConnectedMessageCopyWithImpl<BridgeConnectedMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BridgeConnectedMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BridgeConnectedMessage&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId);
}

@override
String toString() {
    return 'RelayNoticeMessage.bridgeConnected(bridgeId: $bridgeId)';
}


}

/// @nodoc
abstract mixin class $BridgeConnectedMessageCopyWith<$Res> implements $RelayNoticeMessageCopyWith<$Res> {
  factory $BridgeConnectedMessageCopyWith(BridgeConnectedMessage value, $Res Function(BridgeConnectedMessage) _then) = _$BridgeConnectedMessageCopyWithImpl;
@useResult
$Res call({
 String? bridgeId
});




}
/// @nodoc
class _$BridgeConnectedMessageCopyWithImpl<$Res>
    implements $BridgeConnectedMessageCopyWith<$Res> {
  _$BridgeConnectedMessageCopyWithImpl(this._self, this._then);

  final BridgeConnectedMessage _self;
  final $Res Function(BridgeConnectedMessage) _then;

/// Create a copy of RelayNoticeMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? bridgeId = freezed,}) {
  return _then(BridgeConnectedMessage(
bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class BridgeDisconnectedMessage implements RelayNoticeMessage {
  const BridgeDisconnectedMessage({required this.bridgeId,  String? $type}): $type = $type ?? 'bridge_disconnected';
  factory BridgeDisconnectedMessage.fromJson(Map<String, dynamic> json) => _$BridgeDisconnectedMessageFromJson(json);

 final  String? bridgeId;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayNoticeMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BridgeDisconnectedMessageCopyWith<BridgeDisconnectedMessage> get copyWith => _$BridgeDisconnectedMessageCopyWithImpl<BridgeDisconnectedMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BridgeDisconnectedMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BridgeDisconnectedMessage&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId);
}

@override
String toString() {
    return 'RelayNoticeMessage.bridgeDisconnected(bridgeId: $bridgeId)';
}


}

/// @nodoc
abstract mixin class $BridgeDisconnectedMessageCopyWith<$Res> implements $RelayNoticeMessageCopyWith<$Res> {
  factory $BridgeDisconnectedMessageCopyWith(BridgeDisconnectedMessage value, $Res Function(BridgeDisconnectedMessage) _then) = _$BridgeDisconnectedMessageCopyWithImpl;
@useResult
$Res call({
 String? bridgeId
});




}
/// @nodoc
class _$BridgeDisconnectedMessageCopyWithImpl<$Res>
    implements $BridgeDisconnectedMessageCopyWith<$Res> {
  _$BridgeDisconnectedMessageCopyWithImpl(this._self, this._then);

  final BridgeDisconnectedMessage _self;
  final $Res Function(BridgeDisconnectedMessage) _then;

/// Create a copy of RelayNoticeMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? bridgeId = freezed,}) {
  return _then(BridgeDisconnectedMessage(
bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class BridgePresenceMessage implements RelayNoticeMessage {
  const BridgePresenceMessage({required this.bridgeId, required this.online,  String? $type}): $type = $type ?? 'bridge_presence';
  factory BridgePresenceMessage.fromJson(Map<String, dynamic> json) => _$BridgePresenceMessageFromJson(json);

 final  String bridgeId;
 final  bool online;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayNoticeMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BridgePresenceMessageCopyWith<BridgePresenceMessage> get copyWith => _$BridgePresenceMessageCopyWithImpl<BridgePresenceMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BridgePresenceMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BridgePresenceMessage&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.online, online) || other.online == online));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId,online);
}

@override
String toString() {
    return 'RelayNoticeMessage.bridgePresence(bridgeId: $bridgeId, online: $online)';
}


}

/// @nodoc
abstract mixin class $BridgePresenceMessageCopyWith<$Res> implements $RelayNoticeMessageCopyWith<$Res> {
  factory $BridgePresenceMessageCopyWith(BridgePresenceMessage value, $Res Function(BridgePresenceMessage) _then) = _$BridgePresenceMessageCopyWithImpl;
@useResult
$Res call({
 String bridgeId, bool online
});




}
/// @nodoc
class _$BridgePresenceMessageCopyWithImpl<$Res>
    implements $BridgePresenceMessageCopyWith<$Res> {
  _$BridgePresenceMessageCopyWithImpl(this._self, this._then);

  final BridgePresenceMessage _self;
  final $Res Function(BridgePresenceMessage) _then;

/// Create a copy of RelayNoticeMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,Object? online = null,}) {
  return _then(BridgePresenceMessage(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
@JsonSerializable()

class UnknownRelayNoticeMessage implements RelayNoticeMessage {
  const UnknownRelayNoticeMessage({ String? $type}): $type = $type ?? 'unknown';
  factory UnknownRelayNoticeMessage.fromJson(Map<String, dynamic> json) => _$UnknownRelayNoticeMessageFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$UnknownRelayNoticeMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is UnknownRelayNoticeMessage);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'RelayNoticeMessage.unknown()';
}


}




RelayControlMessage _$RelayControlMessageFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'phone_connected':
          return PhoneConnectedMessage.fromJson(
            json
          );
                case 'phone_disconnected':
          return PhoneDisconnectedMessage.fromJson(
            json
          );
        
          default:
            return UnknownRelayControlMessage.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$RelayControlMessage {



  /// Serializes this RelayControlMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RelayControlMessage);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'RelayControlMessage()';
}


}

/// @nodoc
class $RelayControlMessageCopyWith<$Res>  {
$RelayControlMessageCopyWith(RelayControlMessage _, $Res Function(RelayControlMessage) __);
}



/// @nodoc
@JsonSerializable()

class PhoneConnectedMessage implements RelayControlMessage {
  const PhoneConnectedMessage({required this.connId,  String? $type}): $type = $type ?? 'phone_connected';
  factory PhoneConnectedMessage.fromJson(Map<String, dynamic> json) => _$PhoneConnectedMessageFromJson(json);

 final  int connId;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhoneConnectedMessageCopyWith<PhoneConnectedMessage> get copyWith => _$PhoneConnectedMessageCopyWithImpl<PhoneConnectedMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PhoneConnectedMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PhoneConnectedMessage&&(identical(other.connId, connId) || other.connId == connId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,connId);
}

@override
String toString() {
    return 'RelayControlMessage.phoneConnected(connId: $connId)';
}


}

/// @nodoc
abstract mixin class $PhoneConnectedMessageCopyWith<$Res> implements $RelayControlMessageCopyWith<$Res> {
  factory $PhoneConnectedMessageCopyWith(PhoneConnectedMessage value, $Res Function(PhoneConnectedMessage) _then) = _$PhoneConnectedMessageCopyWithImpl;
@useResult
$Res call({
 int connId
});




}
/// @nodoc
class _$PhoneConnectedMessageCopyWithImpl<$Res>
    implements $PhoneConnectedMessageCopyWith<$Res> {
  _$PhoneConnectedMessageCopyWithImpl(this._self, this._then);

  final PhoneConnectedMessage _self;
  final $Res Function(PhoneConnectedMessage) _then;

/// Create a copy of RelayControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? connId = null,}) {
  return _then(PhoneConnectedMessage(
connId: null == connId ? _self.connId : connId // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class PhoneDisconnectedMessage implements RelayControlMessage {
  const PhoneDisconnectedMessage({required this.connId,  String? $type}): $type = $type ?? 'phone_disconnected';
  factory PhoneDisconnectedMessage.fromJson(Map<String, dynamic> json) => _$PhoneDisconnectedMessageFromJson(json);

 final  int connId;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of RelayControlMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhoneDisconnectedMessageCopyWith<PhoneDisconnectedMessage> get copyWith => _$PhoneDisconnectedMessageCopyWithImpl<PhoneDisconnectedMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PhoneDisconnectedMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PhoneDisconnectedMessage&&(identical(other.connId, connId) || other.connId == connId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,connId);
}

@override
String toString() {
    return 'RelayControlMessage.phoneDisconnected(connId: $connId)';
}


}

/// @nodoc
abstract mixin class $PhoneDisconnectedMessageCopyWith<$Res> implements $RelayControlMessageCopyWith<$Res> {
  factory $PhoneDisconnectedMessageCopyWith(PhoneDisconnectedMessage value, $Res Function(PhoneDisconnectedMessage) _then) = _$PhoneDisconnectedMessageCopyWithImpl;
@useResult
$Res call({
 int connId
});




}
/// @nodoc
class _$PhoneDisconnectedMessageCopyWithImpl<$Res>
    implements $PhoneDisconnectedMessageCopyWith<$Res> {
  _$PhoneDisconnectedMessageCopyWithImpl(this._self, this._then);

  final PhoneDisconnectedMessage _self;
  final $Res Function(PhoneDisconnectedMessage) _then;

/// Create a copy of RelayControlMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? connId = null,}) {
  return _then(PhoneDisconnectedMessage(
connId: null == connId ? _self.connId : connId // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class UnknownRelayControlMessage implements RelayControlMessage {
  const UnknownRelayControlMessage({ String? $type}): $type = $type ?? 'unknown';
  factory UnknownRelayControlMessage.fromJson(Map<String, dynamic> json) => _$UnknownRelayControlMessageFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$UnknownRelayControlMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is UnknownRelayControlMessage);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'RelayControlMessage.unknown()';
}


}




// dart format on
