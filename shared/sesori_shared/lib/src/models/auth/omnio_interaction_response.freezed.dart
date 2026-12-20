// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'omnio_interaction_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OmnioInteractionResponse {

 String get interactionId;/// Where the phone posts its SDP offer.
 String get webrtcUrl;/// The TURN servers the peer connection must relay through.
 List<OmnioIceServer> get iceServers;/// Single-use key that admits one connection to this interaction only.
 String get tempApiKey;/// The key stops admitting a connection after this time.
 DateTime get expiresAt;
/// Create a copy of OmnioInteractionResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioInteractionResponseCopyWith<OmnioInteractionResponse> get copyWith => _$OmnioInteractionResponseCopyWithImpl<OmnioInteractionResponse>(this as OmnioInteractionResponse, _$identity);

  /// Serializes this OmnioInteractionResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OmnioInteractionResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioInteractionResponse&&(identical(other.interactionId, _this.interactionId) || other.interactionId == _this.interactionId)&&(identical(other.webrtcUrl, _this.webrtcUrl) || other.webrtcUrl == _this.webrtcUrl)&&const DeepCollectionEquality().equals(other.iceServers, _this.iceServers)&&(identical(other.tempApiKey, _this.tempApiKey) || other.tempApiKey == _this.tempApiKey)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmnioInteractionResponse;
  return Object.hash(runtimeType,_this.interactionId,_this.webrtcUrl,const DeepCollectionEquality().hash(_this.iceServers),_this.tempApiKey,_this.expiresAt);
}

@override
String toString() {
  final _this = this as OmnioInteractionResponse;
  return 'OmnioInteractionResponse(interactionId: ${_this.interactionId}, webrtcUrl: ${_this.webrtcUrl}, iceServers: ${_this.iceServers}, tempApiKey: ${_this.tempApiKey}, expiresAt: ${_this.expiresAt})';
}


}

/// @nodoc
abstract mixin class $OmnioInteractionResponseCopyWith<$Res>  {
  factory $OmnioInteractionResponseCopyWith(OmnioInteractionResponse value, $Res Function(OmnioInteractionResponse) _then) = _$OmnioInteractionResponseCopyWithImpl;
@useResult
$Res call({
 String interactionId, String webrtcUrl, List<OmnioIceServer> iceServers, String tempApiKey, DateTime expiresAt
});




}
/// @nodoc
class _$OmnioInteractionResponseCopyWithImpl<$Res>
    implements $OmnioInteractionResponseCopyWith<$Res> {
  _$OmnioInteractionResponseCopyWithImpl(this._self, this._then);

  final OmnioInteractionResponse _self;
  final $Res Function(OmnioInteractionResponse) _then;

/// Create a copy of OmnioInteractionResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? interactionId = null,Object? webrtcUrl = null,Object? iceServers = null,Object? tempApiKey = null,Object? expiresAt = null,}) {
  return _then(OmnioInteractionResponse(
interactionId: null == interactionId ? _self.interactionId : interactionId // ignore: cast_nullable_to_non_nullable
as String,webrtcUrl: null == webrtcUrl ? _self.webrtcUrl : webrtcUrl // ignore: cast_nullable_to_non_nullable
as String,iceServers: null == iceServers ? _self.iceServers : iceServers // ignore: cast_nullable_to_non_nullable
as List<OmnioIceServer>,tempApiKey: null == tempApiKey ? _self.tempApiKey : tempApiKey // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _OmnioInteractionResponse implements OmnioInteractionResponse {
  const _OmnioInteractionResponse({required this.interactionId, required this.webrtcUrl, required  List<OmnioIceServer> iceServers, required this.tempApiKey, required this.expiresAt}): _iceServers = iceServers;
  factory _OmnioInteractionResponse.fromJson(Map<String, dynamic> json) => _$OmnioInteractionResponseFromJson(json);

@override final  String interactionId;
/// Where the phone posts its SDP offer.
@override final  String webrtcUrl;
/// The TURN servers the peer connection must relay through.
 final  List<OmnioIceServer> _iceServers;
/// The TURN servers the peer connection must relay through.
@override List<OmnioIceServer> get iceServers {
  if (_iceServers is EqualUnmodifiableListView) return _iceServers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_iceServers);
}

/// Single-use key that admits one connection to this interaction only.
@override final  String tempApiKey;
/// The key stops admitting a connection after this time.
@override final  DateTime expiresAt;

/// Create a copy of OmnioInteractionResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmnioInteractionResponseCopyWith<_OmnioInteractionResponse> get copyWith => __$OmnioInteractionResponseCopyWithImpl<_OmnioInteractionResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OmnioInteractionResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmnioInteractionResponse&&(identical(other.interactionId, interactionId) || other.interactionId == interactionId)&&(identical(other.webrtcUrl, webrtcUrl) || other.webrtcUrl == webrtcUrl)&&const DeepCollectionEquality().equals(other.iceServers, _iceServers)&&(identical(other.tempApiKey, tempApiKey) || other.tempApiKey == tempApiKey)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,interactionId,webrtcUrl,const DeepCollectionEquality().hash(_iceServers),tempApiKey,expiresAt);
}

@override
String toString() {
    return 'OmnioInteractionResponse(interactionId: $interactionId, webrtcUrl: $webrtcUrl, iceServers: $iceServers, tempApiKey: $tempApiKey, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$OmnioInteractionResponseCopyWith<$Res> implements $OmnioInteractionResponseCopyWith<$Res> {
  factory _$OmnioInteractionResponseCopyWith(_OmnioInteractionResponse value, $Res Function(_OmnioInteractionResponse) _then) = __$OmnioInteractionResponseCopyWithImpl;
@override @useResult
$Res call({
 String interactionId, String webrtcUrl, List<OmnioIceServer> iceServers, String tempApiKey, DateTime expiresAt
});




}
/// @nodoc
class __$OmnioInteractionResponseCopyWithImpl<$Res>
    implements _$OmnioInteractionResponseCopyWith<$Res> {
  __$OmnioInteractionResponseCopyWithImpl(this._self, this._then);

  final _OmnioInteractionResponse _self;
  final $Res Function(_OmnioInteractionResponse) _then;

/// Create a copy of OmnioInteractionResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? interactionId = null,Object? webrtcUrl = null,Object? iceServers = null,Object? tempApiKey = null,Object? expiresAt = null,}) {
  return _then(_OmnioInteractionResponse(
interactionId: null == interactionId ? _self.interactionId : interactionId // ignore: cast_nullable_to_non_nullable
as String,webrtcUrl: null == webrtcUrl ? _self.webrtcUrl : webrtcUrl // ignore: cast_nullable_to_non_nullable
as String,iceServers: null == iceServers ? _self._iceServers : iceServers // ignore: cast_nullable_to_non_nullable
as List<OmnioIceServer>,tempApiKey: null == tempApiKey ? _self.tempApiKey : tempApiKey // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$OmnioIceServer {

 List<String> get urls; String? get username; String? get credential;
/// Create a copy of OmnioIceServer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmnioIceServerCopyWith<OmnioIceServer> get copyWith => _$OmnioIceServerCopyWithImpl<OmnioIceServer>(this as OmnioIceServer, _$identity);

  /// Serializes this OmnioIceServer to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OmnioIceServer;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmnioIceServer&&const DeepCollectionEquality().equals(other.urls, _this.urls)&&(identical(other.username, _this.username) || other.username == _this.username)&&(identical(other.credential, _this.credential) || other.credential == _this.credential));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmnioIceServer;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.urls),_this.username,_this.credential);
}

@override
String toString() {
  final _this = this as OmnioIceServer;
  return 'OmnioIceServer(urls: ${_this.urls}, username: ${_this.username}, credential: ${_this.credential})';
}


}

/// @nodoc
abstract mixin class $OmnioIceServerCopyWith<$Res>  {
  factory $OmnioIceServerCopyWith(OmnioIceServer value, $Res Function(OmnioIceServer) _then) = _$OmnioIceServerCopyWithImpl;
@useResult
$Res call({
 List<String> urls, String? username, String? credential
});




}
/// @nodoc
class _$OmnioIceServerCopyWithImpl<$Res>
    implements $OmnioIceServerCopyWith<$Res> {
  _$OmnioIceServerCopyWithImpl(this._self, this._then);

  final OmnioIceServer _self;
  final $Res Function(OmnioIceServer) _then;

/// Create a copy of OmnioIceServer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? urls = null,Object? username = freezed,Object? credential = freezed,}) {
  return _then(OmnioIceServer(
urls: null == urls ? _self.urls : urls // ignore: cast_nullable_to_non_nullable
as List<String>,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,credential: freezed == credential ? _self.credential : credential // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _OmnioIceServer implements OmnioIceServer {
  const _OmnioIceServer({required  List<String> urls, required this.username, required this.credential}): _urls = urls;
  factory _OmnioIceServer.fromJson(Map<String, dynamic> json) => _$OmnioIceServerFromJson(json);

 final  List<String> _urls;
@override List<String> get urls {
  if (_urls is EqualUnmodifiableListView) return _urls;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_urls);
}

@override final  String? username;
@override final  String? credential;

/// Create a copy of OmnioIceServer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmnioIceServerCopyWith<_OmnioIceServer> get copyWith => __$OmnioIceServerCopyWithImpl<_OmnioIceServer>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OmnioIceServerToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmnioIceServer&&const DeepCollectionEquality().equals(other.urls, _urls)&&(identical(other.username, username) || other.username == username)&&(identical(other.credential, credential) || other.credential == credential));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_urls),username,credential);
}

@override
String toString() {
    return 'OmnioIceServer(urls: $urls, username: $username, credential: $credential)';
}


}

/// @nodoc
abstract mixin class _$OmnioIceServerCopyWith<$Res> implements $OmnioIceServerCopyWith<$Res> {
  factory _$OmnioIceServerCopyWith(_OmnioIceServer value, $Res Function(_OmnioIceServer) _then) = __$OmnioIceServerCopyWithImpl;
@override @useResult
$Res call({
 List<String> urls, String? username, String? credential
});




}
/// @nodoc
class __$OmnioIceServerCopyWithImpl<$Res>
    implements _$OmnioIceServerCopyWith<$Res> {
  __$OmnioIceServerCopyWithImpl(this._self, this._then);

  final _OmnioIceServer _self;
  final $Res Function(_OmnioIceServer) _then;

/// Create a copy of OmnioIceServer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? urls = null,Object? username = freezed,Object? credential = freezed,}) {
  return _then(_OmnioIceServer(
urls: null == urls ? _self._urls : urls // ignore: cast_nullable_to_non_nullable
as List<String>,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,credential: freezed == credential ? _self.credential : credential // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
