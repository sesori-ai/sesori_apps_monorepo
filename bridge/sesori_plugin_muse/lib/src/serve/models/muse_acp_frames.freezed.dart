// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'muse_acp_frames.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$MuseAcpRpcError {

 int get code; String get message;
/// Create a copy of MuseAcpRpcError
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpRpcErrorCopyWith<MuseAcpRpcError> get copyWith => _$MuseAcpRpcErrorCopyWithImpl<MuseAcpRpcError>(this as MuseAcpRpcError, _$identity);

  /// Serializes this MuseAcpRpcError to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as MuseAcpRpcError;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpRpcError&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.message, _this.message) || other.message == _this.message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseAcpRpcError;
  return Object.hash(runtimeType,_this.code,_this.message);
}

@override
String toString() {
  final _this = this as MuseAcpRpcError;
  return 'MuseAcpRpcError(code: ${_this.code}, message: ${_this.message})';
}


}

/// @nodoc
abstract mixin class $MuseAcpRpcErrorCopyWith<$Res>  {
  factory $MuseAcpRpcErrorCopyWith(MuseAcpRpcError value, $Res Function(MuseAcpRpcError) _then) = _$MuseAcpRpcErrorCopyWithImpl;
@useResult
$Res call({
 int code, String message
});




}
/// @nodoc
class _$MuseAcpRpcErrorCopyWithImpl<$Res>
    implements $MuseAcpRpcErrorCopyWith<$Res> {
  _$MuseAcpRpcErrorCopyWithImpl(this._self, this._then);

  final MuseAcpRpcError _self;
  final $Res Function(MuseAcpRpcError) _then;

/// Create a copy of MuseAcpRpcError
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? message = null,}) {
  return _then(MuseAcpRpcError(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as int,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _MuseAcpRpcError implements MuseAcpRpcError {
  const _MuseAcpRpcError({required this.code, required this.message});
  factory _MuseAcpRpcError.fromJson(Map<String, dynamic> json) => _$MuseAcpRpcErrorFromJson(json);

@override final  int code;
@override final  String message;

/// Create a copy of MuseAcpRpcError
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseAcpRpcErrorCopyWith<_MuseAcpRpcError> get copyWith => __$MuseAcpRpcErrorCopyWithImpl<_MuseAcpRpcError>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MuseAcpRpcErrorToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseAcpRpcError&&(identical(other.code, code) || other.code == code)&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,code,message);
}

@override
String toString() {
    return 'MuseAcpRpcError(code: $code, message: $message)';
}


}

/// @nodoc
abstract mixin class _$MuseAcpRpcErrorCopyWith<$Res> implements $MuseAcpRpcErrorCopyWith<$Res> {
  factory _$MuseAcpRpcErrorCopyWith(_MuseAcpRpcError value, $Res Function(_MuseAcpRpcError) _then) = __$MuseAcpRpcErrorCopyWithImpl;
@override @useResult
$Res call({
 int code, String message
});




}
/// @nodoc
class __$MuseAcpRpcErrorCopyWithImpl<$Res>
    implements _$MuseAcpRpcErrorCopyWith<$Res> {
  __$MuseAcpRpcErrorCopyWithImpl(this._self, this._then);

  final _MuseAcpRpcError _self;
  final $Res Function(_MuseAcpRpcError) _then;

/// Create a copy of MuseAcpRpcError
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? message = null,}) {
  return _then(_MuseAcpRpcError(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as int,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

MuseAcpInboundFrame _$MuseAcpInboundFrameFromJson(
  Map<String, dynamic> json
) {
        switch (json['runtimeType']) {
                  case 'request':
          return MuseAcpInboundRequest.fromJson(
            json
          );
                case 'notification':
          return MuseAcpInboundNotification.fromJson(
            json
          );
                case 'error':
          return MuseAcpInboundError.fromJson(
            json
          );
                case 'result':
          return MuseAcpInboundResult.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'runtimeType',
  'MuseAcpInboundFrame',
  'Invalid union type "${json['runtimeType']}"!'
);
        }
      
}

/// @nodoc
mixin _$MuseAcpInboundFrame {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpInboundFrame);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'MuseAcpInboundFrame()';
}


}

/// @nodoc
class $MuseAcpInboundFrameCopyWith<$Res>  {
$MuseAcpInboundFrameCopyWith(MuseAcpInboundFrame _, $Res Function(MuseAcpInboundFrame) __);
}



/// @nodoc
@JsonSerializable(createToJson: false)

class MuseAcpInboundRequest implements MuseAcpInboundFrame {
  const MuseAcpInboundRequest({required this.id, required this.method, required  Map<String, dynamic>? params,  String? $type}): _params = params,$type = $type ?? 'request';
  factory MuseAcpInboundRequest.fromJson(Map<String, dynamic> json) => _$MuseAcpInboundRequestFromJson(json);

 final  Object id;
 final  String method;
 final  Map<String, dynamic>? _params;
 Map<String, dynamic>? get params {
  final value = _params;
  if (value == null) return null;
  if (_params is EqualUnmodifiableMapView) return _params;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


@JsonKey(name: 'runtimeType')
final String $type;


/// Create a copy of MuseAcpInboundFrame
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpInboundRequestCopyWith<MuseAcpInboundRequest> get copyWith => _$MuseAcpInboundRequestCopyWithImpl<MuseAcpInboundRequest>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpInboundRequest&&const DeepCollectionEquality().equals(other.id, id)&&(identical(other.method, method) || other.method == method)&&const DeepCollectionEquality().equals(other.params, _params));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(id),method,const DeepCollectionEquality().hash(_params));
}

@override
String toString() {
    return 'MuseAcpInboundFrame.request(id: $id, method: $method, params: $params)';
}


}

/// @nodoc
abstract mixin class $MuseAcpInboundRequestCopyWith<$Res> implements $MuseAcpInboundFrameCopyWith<$Res> {
  factory $MuseAcpInboundRequestCopyWith(MuseAcpInboundRequest value, $Res Function(MuseAcpInboundRequest) _then) = _$MuseAcpInboundRequestCopyWithImpl;
@useResult
$Res call({
 Object id, String method, Map<String, dynamic>? params
});




}
/// @nodoc
class _$MuseAcpInboundRequestCopyWithImpl<$Res>
    implements $MuseAcpInboundRequestCopyWith<$Res> {
  _$MuseAcpInboundRequestCopyWithImpl(this._self, this._then);

  final MuseAcpInboundRequest _self;
  final $Res Function(MuseAcpInboundRequest) _then;

/// Create a copy of MuseAcpInboundFrame
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? method = null,Object? params = freezed,}) {
  return _then(MuseAcpInboundRequest(
id: null == id ? _self.id : id ,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,params: freezed == params ? _self._params : params // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class MuseAcpInboundNotification implements MuseAcpInboundFrame {
  const MuseAcpInboundNotification({required this.method, required  Map<String, dynamic>? params,  String? $type}): _params = params,$type = $type ?? 'notification';
  factory MuseAcpInboundNotification.fromJson(Map<String, dynamic> json) => _$MuseAcpInboundNotificationFromJson(json);

 final  String method;
 final  Map<String, dynamic>? _params;
 Map<String, dynamic>? get params {
  final value = _params;
  if (value == null) return null;
  if (_params is EqualUnmodifiableMapView) return _params;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


@JsonKey(name: 'runtimeType')
final String $type;


/// Create a copy of MuseAcpInboundFrame
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpInboundNotificationCopyWith<MuseAcpInboundNotification> get copyWith => _$MuseAcpInboundNotificationCopyWithImpl<MuseAcpInboundNotification>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpInboundNotification&&(identical(other.method, method) || other.method == method)&&const DeepCollectionEquality().equals(other.params, _params));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,method,const DeepCollectionEquality().hash(_params));
}

@override
String toString() {
    return 'MuseAcpInboundFrame.notification(method: $method, params: $params)';
}


}

/// @nodoc
abstract mixin class $MuseAcpInboundNotificationCopyWith<$Res> implements $MuseAcpInboundFrameCopyWith<$Res> {
  factory $MuseAcpInboundNotificationCopyWith(MuseAcpInboundNotification value, $Res Function(MuseAcpInboundNotification) _then) = _$MuseAcpInboundNotificationCopyWithImpl;
@useResult
$Res call({
 String method, Map<String, dynamic>? params
});




}
/// @nodoc
class _$MuseAcpInboundNotificationCopyWithImpl<$Res>
    implements $MuseAcpInboundNotificationCopyWith<$Res> {
  _$MuseAcpInboundNotificationCopyWithImpl(this._self, this._then);

  final MuseAcpInboundNotification _self;
  final $Res Function(MuseAcpInboundNotification) _then;

/// Create a copy of MuseAcpInboundFrame
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? method = null,Object? params = freezed,}) {
  return _then(MuseAcpInboundNotification(
method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,params: freezed == params ? _self._params : params // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class MuseAcpInboundError implements MuseAcpInboundFrame {
  const MuseAcpInboundError({required this.id, required this.error,  String? $type}): $type = $type ?? 'error';
  factory MuseAcpInboundError.fromJson(Map<String, dynamic> json) => _$MuseAcpInboundErrorFromJson(json);

 final  int id;
 final  MuseAcpRpcError error;

@JsonKey(name: 'runtimeType')
final String $type;


/// Create a copy of MuseAcpInboundFrame
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpInboundErrorCopyWith<MuseAcpInboundError> get copyWith => _$MuseAcpInboundErrorCopyWithImpl<MuseAcpInboundError>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpInboundError&&(identical(other.id, id) || other.id == id)&&(identical(other.error, error) || other.error == error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,error);
}

@override
String toString() {
    return 'MuseAcpInboundFrame.error(id: $id, error: $error)';
}


}

/// @nodoc
abstract mixin class $MuseAcpInboundErrorCopyWith<$Res> implements $MuseAcpInboundFrameCopyWith<$Res> {
  factory $MuseAcpInboundErrorCopyWith(MuseAcpInboundError value, $Res Function(MuseAcpInboundError) _then) = _$MuseAcpInboundErrorCopyWithImpl;
@useResult
$Res call({
 int id, MuseAcpRpcError error
});


$MuseAcpRpcErrorCopyWith<$Res> get error;

}
/// @nodoc
class _$MuseAcpInboundErrorCopyWithImpl<$Res>
    implements $MuseAcpInboundErrorCopyWith<$Res> {
  _$MuseAcpInboundErrorCopyWithImpl(this._self, this._then);

  final MuseAcpInboundError _self;
  final $Res Function(MuseAcpInboundError) _then;

/// Create a copy of MuseAcpInboundFrame
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? error = null,}) {
  return _then(MuseAcpInboundError(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,error: null == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as MuseAcpRpcError,
  ));
}

/// Create a copy of MuseAcpInboundFrame
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseAcpRpcErrorCopyWith<$Res> get error {
  
  return $MuseAcpRpcErrorCopyWith<$Res>(_self.error, (value) {
    return _then(_self.copyWith(error: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class MuseAcpInboundResult implements MuseAcpInboundFrame {
  const MuseAcpInboundResult({required this.id, required this.result,  String? $type}): $type = $type ?? 'result';
  factory MuseAcpInboundResult.fromJson(Map<String, dynamic> json) => _$MuseAcpInboundResultFromJson(json);

 final  int id;
 final  Object? result;

@JsonKey(name: 'runtimeType')
final String $type;


/// Create a copy of MuseAcpInboundFrame
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpInboundResultCopyWith<MuseAcpInboundResult> get copyWith => _$MuseAcpInboundResultCopyWithImpl<MuseAcpInboundResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpInboundResult&&(identical(other.id, id) || other.id == id)&&const DeepCollectionEquality().equals(other.result, result));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,const DeepCollectionEquality().hash(result));
}

@override
String toString() {
    return 'MuseAcpInboundFrame.result(id: $id, result: $result)';
}


}

/// @nodoc
abstract mixin class $MuseAcpInboundResultCopyWith<$Res> implements $MuseAcpInboundFrameCopyWith<$Res> {
  factory $MuseAcpInboundResultCopyWith(MuseAcpInboundResult value, $Res Function(MuseAcpInboundResult) _then) = _$MuseAcpInboundResultCopyWithImpl;
@useResult
$Res call({
 int id, Object? result
});




}
/// @nodoc
class _$MuseAcpInboundResultCopyWithImpl<$Res>
    implements $MuseAcpInboundResultCopyWith<$Res> {
  _$MuseAcpInboundResultCopyWithImpl(this._self, this._then);

  final MuseAcpInboundResult _self;
  final $Res Function(MuseAcpInboundResult) _then;

/// Create a copy of MuseAcpInboundFrame
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? result = freezed,}) {
  return _then(MuseAcpInboundResult(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,result: freezed == result ? _self.result : result ,
  ));
}


}


/// @nodoc
mixin _$MuseAcpClientInfo {

 String? get version;
/// Create a copy of MuseAcpClientInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpClientInfoCopyWith<MuseAcpClientInfo> get copyWith => _$MuseAcpClientInfoCopyWithImpl<MuseAcpClientInfo>(this as MuseAcpClientInfo, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseAcpClientInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpClientInfo&&(identical(other.version, _this.version) || other.version == _this.version));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseAcpClientInfo;
  return Object.hash(runtimeType,_this.version);
}

@override
String toString() {
  final _this = this as MuseAcpClientInfo;
  return 'MuseAcpClientInfo(version: ${_this.version})';
}


}

/// @nodoc
abstract mixin class $MuseAcpClientInfoCopyWith<$Res>  {
  factory $MuseAcpClientInfoCopyWith(MuseAcpClientInfo value, $Res Function(MuseAcpClientInfo) _then) = _$MuseAcpClientInfoCopyWithImpl;
@useResult
$Res call({
 String? version
});




}
/// @nodoc
class _$MuseAcpClientInfoCopyWithImpl<$Res>
    implements $MuseAcpClientInfoCopyWith<$Res> {
  _$MuseAcpClientInfoCopyWithImpl(this._self, this._then);

  final MuseAcpClientInfo _self;
  final $Res Function(MuseAcpClientInfo) _then;

/// Create a copy of MuseAcpClientInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? version = freezed,}) {
  return _then(MuseAcpClientInfo(
version: freezed == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseAcpClientInfo implements MuseAcpClientInfo {
  const _MuseAcpClientInfo({required this.version});
  factory _MuseAcpClientInfo.fromJson(Map<String, dynamic> json) => _$MuseAcpClientInfoFromJson(json);

@override final  String? version;

/// Create a copy of MuseAcpClientInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseAcpClientInfoCopyWith<_MuseAcpClientInfo> get copyWith => __$MuseAcpClientInfoCopyWithImpl<_MuseAcpClientInfo>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseAcpClientInfo&&(identical(other.version, version) || other.version == version));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,version);
}

@override
String toString() {
    return 'MuseAcpClientInfo(version: $version)';
}


}

/// @nodoc
abstract mixin class _$MuseAcpClientInfoCopyWith<$Res> implements $MuseAcpClientInfoCopyWith<$Res> {
  factory _$MuseAcpClientInfoCopyWith(_MuseAcpClientInfo value, $Res Function(_MuseAcpClientInfo) _then) = __$MuseAcpClientInfoCopyWithImpl;
@override @useResult
$Res call({
 String? version
});




}
/// @nodoc
class __$MuseAcpClientInfoCopyWithImpl<$Res>
    implements _$MuseAcpClientInfoCopyWith<$Res> {
  __$MuseAcpClientInfoCopyWithImpl(this._self, this._then);

  final _MuseAcpClientInfo _self;
  final $Res Function(_MuseAcpClientInfo) _then;

/// Create a copy of MuseAcpClientInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? version = freezed,}) {
  return _then(_MuseAcpClientInfo(
version: freezed == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$MuseAcpInitializeParams {

 MuseAcpClientInfo? get clientInfo;
/// Create a copy of MuseAcpInitializeParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpInitializeParamsCopyWith<MuseAcpInitializeParams> get copyWith => _$MuseAcpInitializeParamsCopyWithImpl<MuseAcpInitializeParams>(this as MuseAcpInitializeParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseAcpInitializeParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpInitializeParams&&(identical(other.clientInfo, _this.clientInfo) || other.clientInfo == _this.clientInfo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseAcpInitializeParams;
  return Object.hash(runtimeType,_this.clientInfo);
}

@override
String toString() {
  final _this = this as MuseAcpInitializeParams;
  return 'MuseAcpInitializeParams(clientInfo: ${_this.clientInfo})';
}


}

/// @nodoc
abstract mixin class $MuseAcpInitializeParamsCopyWith<$Res>  {
  factory $MuseAcpInitializeParamsCopyWith(MuseAcpInitializeParams value, $Res Function(MuseAcpInitializeParams) _then) = _$MuseAcpInitializeParamsCopyWithImpl;
@useResult
$Res call({
 MuseAcpClientInfo? clientInfo
});


$MuseAcpClientInfoCopyWith<$Res>? get clientInfo;

}
/// @nodoc
class _$MuseAcpInitializeParamsCopyWithImpl<$Res>
    implements $MuseAcpInitializeParamsCopyWith<$Res> {
  _$MuseAcpInitializeParamsCopyWithImpl(this._self, this._then);

  final MuseAcpInitializeParams _self;
  final $Res Function(MuseAcpInitializeParams) _then;

/// Create a copy of MuseAcpInitializeParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? clientInfo = freezed,}) {
  return _then(MuseAcpInitializeParams(
clientInfo: freezed == clientInfo ? _self.clientInfo : clientInfo // ignore: cast_nullable_to_non_nullable
as MuseAcpClientInfo?,
  ));
}
/// Create a copy of MuseAcpInitializeParams
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseAcpClientInfoCopyWith<$Res>? get clientInfo {
    if (_self.clientInfo == null) {
    return null;
  }

  return $MuseAcpClientInfoCopyWith<$Res>(_self.clientInfo!, (value) {
    return _then(_self.copyWith(clientInfo: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseAcpInitializeParams implements MuseAcpInitializeParams {
  const _MuseAcpInitializeParams({required this.clientInfo});
  factory _MuseAcpInitializeParams.fromJson(Map<String, dynamic> json) => _$MuseAcpInitializeParamsFromJson(json);

@override final  MuseAcpClientInfo? clientInfo;

/// Create a copy of MuseAcpInitializeParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseAcpInitializeParamsCopyWith<_MuseAcpInitializeParams> get copyWith => __$MuseAcpInitializeParamsCopyWithImpl<_MuseAcpInitializeParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseAcpInitializeParams&&(identical(other.clientInfo, clientInfo) || other.clientInfo == clientInfo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,clientInfo);
}

@override
String toString() {
    return 'MuseAcpInitializeParams(clientInfo: $clientInfo)';
}


}

/// @nodoc
abstract mixin class _$MuseAcpInitializeParamsCopyWith<$Res> implements $MuseAcpInitializeParamsCopyWith<$Res> {
  factory _$MuseAcpInitializeParamsCopyWith(_MuseAcpInitializeParams value, $Res Function(_MuseAcpInitializeParams) _then) = __$MuseAcpInitializeParamsCopyWithImpl;
@override @useResult
$Res call({
 MuseAcpClientInfo? clientInfo
});


@override $MuseAcpClientInfoCopyWith<$Res>? get clientInfo;

}
/// @nodoc
class __$MuseAcpInitializeParamsCopyWithImpl<$Res>
    implements _$MuseAcpInitializeParamsCopyWith<$Res> {
  __$MuseAcpInitializeParamsCopyWithImpl(this._self, this._then);

  final _MuseAcpInitializeParams _self;
  final $Res Function(_MuseAcpInitializeParams) _then;

/// Create a copy of MuseAcpInitializeParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? clientInfo = freezed,}) {
  return _then(_MuseAcpInitializeParams(
clientInfo: freezed == clientInfo ? _self.clientInfo : clientInfo // ignore: cast_nullable_to_non_nullable
as MuseAcpClientInfo?,
  ));
}

/// Create a copy of MuseAcpInitializeParams
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseAcpClientInfoCopyWith<$Res>? get clientInfo {
    if (_self.clientInfo == null) {
    return null;
  }

  return $MuseAcpClientInfoCopyWith<$Res>(_self.clientInfo!, (value) {
    return _then(_self.copyWith(clientInfo: value));
  });
}
}


/// @nodoc
mixin _$MuseAcpHttpHeader {

 String get name; String get value;
/// Create a copy of MuseAcpHttpHeader
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpHttpHeaderCopyWith<MuseAcpHttpHeader> get copyWith => _$MuseAcpHttpHeaderCopyWithImpl<MuseAcpHttpHeader>(this as MuseAcpHttpHeader, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseAcpHttpHeader;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpHttpHeader&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.value, _this.value) || other.value == _this.value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseAcpHttpHeader;
  return Object.hash(runtimeType,_this.name,_this.value);
}

@override
String toString() {
  final _this = this as MuseAcpHttpHeader;
  return 'MuseAcpHttpHeader(name: ${_this.name}, value: ${_this.value})';
}


}

/// @nodoc
abstract mixin class $MuseAcpHttpHeaderCopyWith<$Res>  {
  factory $MuseAcpHttpHeaderCopyWith(MuseAcpHttpHeader value, $Res Function(MuseAcpHttpHeader) _then) = _$MuseAcpHttpHeaderCopyWithImpl;
@useResult
$Res call({
 String name, String value
});




}
/// @nodoc
class _$MuseAcpHttpHeaderCopyWithImpl<$Res>
    implements $MuseAcpHttpHeaderCopyWith<$Res> {
  _$MuseAcpHttpHeaderCopyWithImpl(this._self, this._then);

  final MuseAcpHttpHeader _self;
  final $Res Function(MuseAcpHttpHeader) _then;

/// Create a copy of MuseAcpHttpHeader
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? value = null,}) {
  return _then(MuseAcpHttpHeader(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseAcpHttpHeader implements MuseAcpHttpHeader {
  const _MuseAcpHttpHeader({required this.name, required this.value});
  factory _MuseAcpHttpHeader.fromJson(Map<String, dynamic> json) => _$MuseAcpHttpHeaderFromJson(json);

@override final  String name;
@override final  String value;

/// Create a copy of MuseAcpHttpHeader
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseAcpHttpHeaderCopyWith<_MuseAcpHttpHeader> get copyWith => __$MuseAcpHttpHeaderCopyWithImpl<_MuseAcpHttpHeader>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseAcpHttpHeader&&(identical(other.name, name) || other.name == name)&&(identical(other.value, value) || other.value == value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,value);
}

@override
String toString() {
    return 'MuseAcpHttpHeader(name: $name, value: $value)';
}


}

/// @nodoc
abstract mixin class _$MuseAcpHttpHeaderCopyWith<$Res> implements $MuseAcpHttpHeaderCopyWith<$Res> {
  factory _$MuseAcpHttpHeaderCopyWith(_MuseAcpHttpHeader value, $Res Function(_MuseAcpHttpHeader) _then) = __$MuseAcpHttpHeaderCopyWithImpl;
@override @useResult
$Res call({
 String name, String value
});




}
/// @nodoc
class __$MuseAcpHttpHeaderCopyWithImpl<$Res>
    implements _$MuseAcpHttpHeaderCopyWith<$Res> {
  __$MuseAcpHttpHeaderCopyWithImpl(this._self, this._then);

  final _MuseAcpHttpHeader _self;
  final $Res Function(_MuseAcpHttpHeader) _then;

/// Create a copy of MuseAcpHttpHeader
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? value = null,}) {
  return _then(_MuseAcpHttpHeader(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$MuseAcpMcpServer {

 String get name; String get url; List<MuseAcpHttpHeader> get headers;
/// Create a copy of MuseAcpMcpServer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpMcpServerCopyWith<MuseAcpMcpServer> get copyWith => _$MuseAcpMcpServerCopyWithImpl<MuseAcpMcpServer>(this as MuseAcpMcpServer, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseAcpMcpServer;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpMcpServer&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.url, _this.url) || other.url == _this.url)&&const DeepCollectionEquality().equals(other.headers, _this.headers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseAcpMcpServer;
  return Object.hash(runtimeType,_this.name,_this.url,const DeepCollectionEquality().hash(_this.headers));
}

@override
String toString() {
  final _this = this as MuseAcpMcpServer;
  return 'MuseAcpMcpServer(name: ${_this.name}, url: ${_this.url}, headers: ${_this.headers})';
}


}

/// @nodoc
abstract mixin class $MuseAcpMcpServerCopyWith<$Res>  {
  factory $MuseAcpMcpServerCopyWith(MuseAcpMcpServer value, $Res Function(MuseAcpMcpServer) _then) = _$MuseAcpMcpServerCopyWithImpl;
@useResult
$Res call({
 String name, String url, List<MuseAcpHttpHeader> headers
});




}
/// @nodoc
class _$MuseAcpMcpServerCopyWithImpl<$Res>
    implements $MuseAcpMcpServerCopyWith<$Res> {
  _$MuseAcpMcpServerCopyWithImpl(this._self, this._then);

  final MuseAcpMcpServer _self;
  final $Res Function(MuseAcpMcpServer) _then;

/// Create a copy of MuseAcpMcpServer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? url = null,Object? headers = null,}) {
  return _then(MuseAcpMcpServer(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,headers: null == headers ? _self.headers : headers // ignore: cast_nullable_to_non_nullable
as List<MuseAcpHttpHeader>,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseAcpMcpServer implements MuseAcpMcpServer {
  const _MuseAcpMcpServer({required this.name, required this.url,  List<MuseAcpHttpHeader> headers = const <MuseAcpHttpHeader>[]}): _headers = headers;
  factory _MuseAcpMcpServer.fromJson(Map<String, dynamic> json) => _$MuseAcpMcpServerFromJson(json);

@override final  String name;
@override final  String url;
 final  List<MuseAcpHttpHeader> _headers;
@override@JsonKey() List<MuseAcpHttpHeader> get headers {
  if (_headers is EqualUnmodifiableListView) return _headers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_headers);
}


/// Create a copy of MuseAcpMcpServer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseAcpMcpServerCopyWith<_MuseAcpMcpServer> get copyWith => __$MuseAcpMcpServerCopyWithImpl<_MuseAcpMcpServer>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseAcpMcpServer&&(identical(other.name, name) || other.name == name)&&(identical(other.url, url) || other.url == url)&&const DeepCollectionEquality().equals(other.headers, _headers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,url,const DeepCollectionEquality().hash(_headers));
}

@override
String toString() {
    return 'MuseAcpMcpServer(name: $name, url: $url, headers: $headers)';
}


}

/// @nodoc
abstract mixin class _$MuseAcpMcpServerCopyWith<$Res> implements $MuseAcpMcpServerCopyWith<$Res> {
  factory _$MuseAcpMcpServerCopyWith(_MuseAcpMcpServer value, $Res Function(_MuseAcpMcpServer) _then) = __$MuseAcpMcpServerCopyWithImpl;
@override @useResult
$Res call({
 String name, String url, List<MuseAcpHttpHeader> headers
});




}
/// @nodoc
class __$MuseAcpMcpServerCopyWithImpl<$Res>
    implements _$MuseAcpMcpServerCopyWith<$Res> {
  __$MuseAcpMcpServerCopyWithImpl(this._self, this._then);

  final _MuseAcpMcpServer _self;
  final $Res Function(_MuseAcpMcpServer) _then;

/// Create a copy of MuseAcpMcpServer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? url = null,Object? headers = null,}) {
  return _then(_MuseAcpMcpServer(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,headers: null == headers ? _self._headers : headers // ignore: cast_nullable_to_non_nullable
as List<MuseAcpHttpHeader>,
  ));
}


}


/// @nodoc
mixin _$MuseAcpSessionParams {

/// Absent on `session/new`.
 String? get sessionId; String get cwd; List<MuseAcpMcpServer> get mcpServers;
/// Create a copy of MuseAcpSessionParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpSessionParamsCopyWith<MuseAcpSessionParams> get copyWith => _$MuseAcpSessionParamsCopyWithImpl<MuseAcpSessionParams>(this as MuseAcpSessionParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseAcpSessionParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpSessionParams&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.cwd, _this.cwd) || other.cwd == _this.cwd)&&const DeepCollectionEquality().equals(other.mcpServers, _this.mcpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseAcpSessionParams;
  return Object.hash(runtimeType,_this.sessionId,_this.cwd,const DeepCollectionEquality().hash(_this.mcpServers));
}

@override
String toString() {
  final _this = this as MuseAcpSessionParams;
  return 'MuseAcpSessionParams(sessionId: ${_this.sessionId}, cwd: ${_this.cwd}, mcpServers: ${_this.mcpServers})';
}


}

/// @nodoc
abstract mixin class $MuseAcpSessionParamsCopyWith<$Res>  {
  factory $MuseAcpSessionParamsCopyWith(MuseAcpSessionParams value, $Res Function(MuseAcpSessionParams) _then) = _$MuseAcpSessionParamsCopyWithImpl;
@useResult
$Res call({
 String? sessionId, String cwd, List<MuseAcpMcpServer> mcpServers
});




}
/// @nodoc
class _$MuseAcpSessionParamsCopyWithImpl<$Res>
    implements $MuseAcpSessionParamsCopyWith<$Res> {
  _$MuseAcpSessionParamsCopyWithImpl(this._self, this._then);

  final MuseAcpSessionParams _self;
  final $Res Function(MuseAcpSessionParams) _then;

/// Create a copy of MuseAcpSessionParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = freezed,Object? cwd = null,Object? mcpServers = null,}) {
  return _then(MuseAcpSessionParams(
sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,cwd: null == cwd ? _self.cwd : cwd // ignore: cast_nullable_to_non_nullable
as String,mcpServers: null == mcpServers ? _self.mcpServers : mcpServers // ignore: cast_nullable_to_non_nullable
as List<MuseAcpMcpServer>,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseAcpSessionParams implements MuseAcpSessionParams {
  const _MuseAcpSessionParams({required this.sessionId, required this.cwd,  List<MuseAcpMcpServer> mcpServers = const <MuseAcpMcpServer>[]}): _mcpServers = mcpServers;
  factory _MuseAcpSessionParams.fromJson(Map<String, dynamic> json) => _$MuseAcpSessionParamsFromJson(json);

/// Absent on `session/new`.
@override final  String? sessionId;
@override final  String cwd;
 final  List<MuseAcpMcpServer> _mcpServers;
@override@JsonKey() List<MuseAcpMcpServer> get mcpServers {
  if (_mcpServers is EqualUnmodifiableListView) return _mcpServers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_mcpServers);
}


/// Create a copy of MuseAcpSessionParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseAcpSessionParamsCopyWith<_MuseAcpSessionParams> get copyWith => __$MuseAcpSessionParamsCopyWithImpl<_MuseAcpSessionParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseAcpSessionParams&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.cwd, cwd) || other.cwd == cwd)&&const DeepCollectionEquality().equals(other.mcpServers, _mcpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,cwd,const DeepCollectionEquality().hash(_mcpServers));
}

@override
String toString() {
    return 'MuseAcpSessionParams(sessionId: $sessionId, cwd: $cwd, mcpServers: $mcpServers)';
}


}

/// @nodoc
abstract mixin class _$MuseAcpSessionParamsCopyWith<$Res> implements $MuseAcpSessionParamsCopyWith<$Res> {
  factory _$MuseAcpSessionParamsCopyWith(_MuseAcpSessionParams value, $Res Function(_MuseAcpSessionParams) _then) = __$MuseAcpSessionParamsCopyWithImpl;
@override @useResult
$Res call({
 String? sessionId, String cwd, List<MuseAcpMcpServer> mcpServers
});




}
/// @nodoc
class __$MuseAcpSessionParamsCopyWithImpl<$Res>
    implements _$MuseAcpSessionParamsCopyWith<$Res> {
  __$MuseAcpSessionParamsCopyWithImpl(this._self, this._then);

  final _MuseAcpSessionParams _self;
  final $Res Function(_MuseAcpSessionParams) _then;

/// Create a copy of MuseAcpSessionParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = freezed,Object? cwd = null,Object? mcpServers = null,}) {
  return _then(_MuseAcpSessionParams(
sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,cwd: null == cwd ? _self.cwd : cwd // ignore: cast_nullable_to_non_nullable
as String,mcpServers: null == mcpServers ? _self._mcpServers : mcpServers // ignore: cast_nullable_to_non_nullable
as List<MuseAcpMcpServer>,
  ));
}


}


/// @nodoc
mixin _$MuseAcpListParams {

 String? get cwd; String? get cursor;
/// Create a copy of MuseAcpListParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpListParamsCopyWith<MuseAcpListParams> get copyWith => _$MuseAcpListParamsCopyWithImpl<MuseAcpListParams>(this as MuseAcpListParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseAcpListParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpListParams&&(identical(other.cwd, _this.cwd) || other.cwd == _this.cwd)&&(identical(other.cursor, _this.cursor) || other.cursor == _this.cursor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseAcpListParams;
  return Object.hash(runtimeType,_this.cwd,_this.cursor);
}

@override
String toString() {
  final _this = this as MuseAcpListParams;
  return 'MuseAcpListParams(cwd: ${_this.cwd}, cursor: ${_this.cursor})';
}


}

/// @nodoc
abstract mixin class $MuseAcpListParamsCopyWith<$Res>  {
  factory $MuseAcpListParamsCopyWith(MuseAcpListParams value, $Res Function(MuseAcpListParams) _then) = _$MuseAcpListParamsCopyWithImpl;
@useResult
$Res call({
 String? cwd, String? cursor
});




}
/// @nodoc
class _$MuseAcpListParamsCopyWithImpl<$Res>
    implements $MuseAcpListParamsCopyWith<$Res> {
  _$MuseAcpListParamsCopyWithImpl(this._self, this._then);

  final MuseAcpListParams _self;
  final $Res Function(MuseAcpListParams) _then;

/// Create a copy of MuseAcpListParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? cwd = freezed,Object? cursor = freezed,}) {
  return _then(MuseAcpListParams(
cwd: freezed == cwd ? _self.cwd : cwd // ignore: cast_nullable_to_non_nullable
as String?,cursor: freezed == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseAcpListParams implements MuseAcpListParams {
  const _MuseAcpListParams({required this.cwd, required this.cursor});
  factory _MuseAcpListParams.fromJson(Map<String, dynamic> json) => _$MuseAcpListParamsFromJson(json);

@override final  String? cwd;
@override final  String? cursor;

/// Create a copy of MuseAcpListParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseAcpListParamsCopyWith<_MuseAcpListParams> get copyWith => __$MuseAcpListParamsCopyWithImpl<_MuseAcpListParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseAcpListParams&&(identical(other.cwd, cwd) || other.cwd == cwd)&&(identical(other.cursor, cursor) || other.cursor == cursor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,cwd,cursor);
}

@override
String toString() {
    return 'MuseAcpListParams(cwd: $cwd, cursor: $cursor)';
}


}

/// @nodoc
abstract mixin class _$MuseAcpListParamsCopyWith<$Res> implements $MuseAcpListParamsCopyWith<$Res> {
  factory _$MuseAcpListParamsCopyWith(_MuseAcpListParams value, $Res Function(_MuseAcpListParams) _then) = __$MuseAcpListParamsCopyWithImpl;
@override @useResult
$Res call({
 String? cwd, String? cursor
});




}
/// @nodoc
class __$MuseAcpListParamsCopyWithImpl<$Res>
    implements _$MuseAcpListParamsCopyWith<$Res> {
  __$MuseAcpListParamsCopyWithImpl(this._self, this._then);

  final _MuseAcpListParams _self;
  final $Res Function(_MuseAcpListParams) _then;

/// Create a copy of MuseAcpListParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? cwd = freezed,Object? cursor = freezed,}) {
  return _then(_MuseAcpListParams(
cwd: freezed == cwd ? _self.cwd : cwd // ignore: cast_nullable_to_non_nullable
as String?,cursor: freezed == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

MuseAcpPromptBlock _$MuseAcpPromptBlockFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'text':
          return MuseAcpTextPromptBlock.fromJson(
            json
          );
                case 'image':
          return MuseAcpImagePromptBlock.fromJson(
            json
          );
                case 'resource_link':
          return MuseAcpResourceLinkPromptBlock.fromJson(
            json
          );
        
          default:
            return MuseAcpUnknownPromptBlock.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$MuseAcpPromptBlock {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpPromptBlock);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'MuseAcpPromptBlock()';
}


}

/// @nodoc
class $MuseAcpPromptBlockCopyWith<$Res>  {
$MuseAcpPromptBlockCopyWith(MuseAcpPromptBlock _, $Res Function(MuseAcpPromptBlock) __);
}



/// @nodoc
@JsonSerializable(createToJson: false)

class MuseAcpTextPromptBlock implements MuseAcpPromptBlock {
  const MuseAcpTextPromptBlock({required this.text,  String? $type}): $type = $type ?? 'text';
  factory MuseAcpTextPromptBlock.fromJson(Map<String, dynamic> json) => _$MuseAcpTextPromptBlockFromJson(json);

 final  String text;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of MuseAcpPromptBlock
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpTextPromptBlockCopyWith<MuseAcpTextPromptBlock> get copyWith => _$MuseAcpTextPromptBlockCopyWithImpl<MuseAcpTextPromptBlock>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpTextPromptBlock&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,text);
}

@override
String toString() {
    return 'MuseAcpPromptBlock.text(text: $text)';
}


}

/// @nodoc
abstract mixin class $MuseAcpTextPromptBlockCopyWith<$Res> implements $MuseAcpPromptBlockCopyWith<$Res> {
  factory $MuseAcpTextPromptBlockCopyWith(MuseAcpTextPromptBlock value, $Res Function(MuseAcpTextPromptBlock) _then) = _$MuseAcpTextPromptBlockCopyWithImpl;
@useResult
$Res call({
 String text
});




}
/// @nodoc
class _$MuseAcpTextPromptBlockCopyWithImpl<$Res>
    implements $MuseAcpTextPromptBlockCopyWith<$Res> {
  _$MuseAcpTextPromptBlockCopyWithImpl(this._self, this._then);

  final MuseAcpTextPromptBlock _self;
  final $Res Function(MuseAcpTextPromptBlock) _then;

/// Create a copy of MuseAcpPromptBlock
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? text = null,}) {
  return _then(MuseAcpTextPromptBlock(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class MuseAcpImagePromptBlock implements MuseAcpPromptBlock {
  const MuseAcpImagePromptBlock({required this.data, required this.mimeType,  String? $type}): $type = $type ?? 'image';
  factory MuseAcpImagePromptBlock.fromJson(Map<String, dynamic> json) => _$MuseAcpImagePromptBlockFromJson(json);

 final  String data;
 final  String mimeType;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of MuseAcpPromptBlock
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpImagePromptBlockCopyWith<MuseAcpImagePromptBlock> get copyWith => _$MuseAcpImagePromptBlockCopyWithImpl<MuseAcpImagePromptBlock>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpImagePromptBlock&&(identical(other.data, data) || other.data == data)&&(identical(other.mimeType, mimeType) || other.mimeType == mimeType));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,data,mimeType);
}

@override
String toString() {
    return 'MuseAcpPromptBlock.image(data: $data, mimeType: $mimeType)';
}


}

/// @nodoc
abstract mixin class $MuseAcpImagePromptBlockCopyWith<$Res> implements $MuseAcpPromptBlockCopyWith<$Res> {
  factory $MuseAcpImagePromptBlockCopyWith(MuseAcpImagePromptBlock value, $Res Function(MuseAcpImagePromptBlock) _then) = _$MuseAcpImagePromptBlockCopyWithImpl;
@useResult
$Res call({
 String data, String mimeType
});




}
/// @nodoc
class _$MuseAcpImagePromptBlockCopyWithImpl<$Res>
    implements $MuseAcpImagePromptBlockCopyWith<$Res> {
  _$MuseAcpImagePromptBlockCopyWithImpl(this._self, this._then);

  final MuseAcpImagePromptBlock _self;
  final $Res Function(MuseAcpImagePromptBlock) _then;

/// Create a copy of MuseAcpPromptBlock
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? data = null,Object? mimeType = null,}) {
  return _then(MuseAcpImagePromptBlock(
data: null == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as String,mimeType: null == mimeType ? _self.mimeType : mimeType // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class MuseAcpResourceLinkPromptBlock implements MuseAcpPromptBlock {
  const MuseAcpResourceLinkPromptBlock({required this.uri, required this.name,  String? $type}): $type = $type ?? 'resource_link';
  factory MuseAcpResourceLinkPromptBlock.fromJson(Map<String, dynamic> json) => _$MuseAcpResourceLinkPromptBlockFromJson(json);

 final  String uri;
 final  String? name;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of MuseAcpPromptBlock
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpResourceLinkPromptBlockCopyWith<MuseAcpResourceLinkPromptBlock> get copyWith => _$MuseAcpResourceLinkPromptBlockCopyWithImpl<MuseAcpResourceLinkPromptBlock>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpResourceLinkPromptBlock&&(identical(other.uri, uri) || other.uri == uri)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,uri,name);
}

@override
String toString() {
    return 'MuseAcpPromptBlock.resourceLink(uri: $uri, name: $name)';
}


}

/// @nodoc
abstract mixin class $MuseAcpResourceLinkPromptBlockCopyWith<$Res> implements $MuseAcpPromptBlockCopyWith<$Res> {
  factory $MuseAcpResourceLinkPromptBlockCopyWith(MuseAcpResourceLinkPromptBlock value, $Res Function(MuseAcpResourceLinkPromptBlock) _then) = _$MuseAcpResourceLinkPromptBlockCopyWithImpl;
@useResult
$Res call({
 String uri, String? name
});




}
/// @nodoc
class _$MuseAcpResourceLinkPromptBlockCopyWithImpl<$Res>
    implements $MuseAcpResourceLinkPromptBlockCopyWith<$Res> {
  _$MuseAcpResourceLinkPromptBlockCopyWithImpl(this._self, this._then);

  final MuseAcpResourceLinkPromptBlock _self;
  final $Res Function(MuseAcpResourceLinkPromptBlock) _then;

/// Create a copy of MuseAcpPromptBlock
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? uri = null,Object? name = freezed,}) {
  return _then(MuseAcpResourceLinkPromptBlock(
uri: null == uri ? _self.uri : uri // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class MuseAcpUnknownPromptBlock implements MuseAcpPromptBlock {
  const MuseAcpUnknownPromptBlock({ String? $type}): $type = $type ?? 'unknown';
  factory MuseAcpUnknownPromptBlock.fromJson(Map<String, dynamic> json) => _$MuseAcpUnknownPromptBlockFromJson(json);



@JsonKey(name: 'type')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpUnknownPromptBlock);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'MuseAcpPromptBlock.unknown()';
}


}





/// @nodoc
mixin _$MuseAcpPromptParams {

 String get sessionId; List<MuseAcpPromptBlock> get prompt;
/// Create a copy of MuseAcpPromptParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpPromptParamsCopyWith<MuseAcpPromptParams> get copyWith => _$MuseAcpPromptParamsCopyWithImpl<MuseAcpPromptParams>(this as MuseAcpPromptParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseAcpPromptParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpPromptParams&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&const DeepCollectionEquality().equals(other.prompt, _this.prompt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseAcpPromptParams;
  return Object.hash(runtimeType,_this.sessionId,const DeepCollectionEquality().hash(_this.prompt));
}

@override
String toString() {
  final _this = this as MuseAcpPromptParams;
  return 'MuseAcpPromptParams(sessionId: ${_this.sessionId}, prompt: ${_this.prompt})';
}


}

/// @nodoc
abstract mixin class $MuseAcpPromptParamsCopyWith<$Res>  {
  factory $MuseAcpPromptParamsCopyWith(MuseAcpPromptParams value, $Res Function(MuseAcpPromptParams) _then) = _$MuseAcpPromptParamsCopyWithImpl;
@useResult
$Res call({
 String sessionId, List<MuseAcpPromptBlock> prompt
});




}
/// @nodoc
class _$MuseAcpPromptParamsCopyWithImpl<$Res>
    implements $MuseAcpPromptParamsCopyWith<$Res> {
  _$MuseAcpPromptParamsCopyWithImpl(this._self, this._then);

  final MuseAcpPromptParams _self;
  final $Res Function(MuseAcpPromptParams) _then;

/// Create a copy of MuseAcpPromptParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? prompt = null,}) {
  return _then(MuseAcpPromptParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,prompt: null == prompt ? _self.prompt : prompt // ignore: cast_nullable_to_non_nullable
as List<MuseAcpPromptBlock>,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseAcpPromptParams implements MuseAcpPromptParams {
  const _MuseAcpPromptParams({required this.sessionId, required  List<MuseAcpPromptBlock> prompt}): _prompt = prompt;
  factory _MuseAcpPromptParams.fromJson(Map<String, dynamic> json) => _$MuseAcpPromptParamsFromJson(json);

@override final  String sessionId;
 final  List<MuseAcpPromptBlock> _prompt;
@override List<MuseAcpPromptBlock> get prompt {
  if (_prompt is EqualUnmodifiableListView) return _prompt;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_prompt);
}


/// Create a copy of MuseAcpPromptParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseAcpPromptParamsCopyWith<_MuseAcpPromptParams> get copyWith => __$MuseAcpPromptParamsCopyWithImpl<_MuseAcpPromptParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseAcpPromptParams&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&const DeepCollectionEquality().equals(other.prompt, _prompt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,const DeepCollectionEquality().hash(_prompt));
}

@override
String toString() {
    return 'MuseAcpPromptParams(sessionId: $sessionId, prompt: $prompt)';
}


}

/// @nodoc
abstract mixin class _$MuseAcpPromptParamsCopyWith<$Res> implements $MuseAcpPromptParamsCopyWith<$Res> {
  factory _$MuseAcpPromptParamsCopyWith(_MuseAcpPromptParams value, $Res Function(_MuseAcpPromptParams) _then) = __$MuseAcpPromptParamsCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, List<MuseAcpPromptBlock> prompt
});




}
/// @nodoc
class __$MuseAcpPromptParamsCopyWithImpl<$Res>
    implements _$MuseAcpPromptParamsCopyWith<$Res> {
  __$MuseAcpPromptParamsCopyWithImpl(this._self, this._then);

  final _MuseAcpPromptParams _self;
  final $Res Function(_MuseAcpPromptParams) _then;

/// Create a copy of MuseAcpPromptParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? prompt = null,}) {
  return _then(_MuseAcpPromptParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,prompt: null == prompt ? _self._prompt : prompt // ignore: cast_nullable_to_non_nullable
as List<MuseAcpPromptBlock>,
  ));
}


}


/// @nodoc
mixin _$MuseAcpSessionRef {

 String get sessionId;
/// Create a copy of MuseAcpSessionRef
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpSessionRefCopyWith<MuseAcpSessionRef> get copyWith => _$MuseAcpSessionRefCopyWithImpl<MuseAcpSessionRef>(this as MuseAcpSessionRef, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseAcpSessionRef;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpSessionRef&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseAcpSessionRef;
  return Object.hash(runtimeType,_this.sessionId);
}

@override
String toString() {
  final _this = this as MuseAcpSessionRef;
  return 'MuseAcpSessionRef(sessionId: ${_this.sessionId})';
}


}

/// @nodoc
abstract mixin class $MuseAcpSessionRefCopyWith<$Res>  {
  factory $MuseAcpSessionRefCopyWith(MuseAcpSessionRef value, $Res Function(MuseAcpSessionRef) _then) = _$MuseAcpSessionRefCopyWithImpl;
@useResult
$Res call({
 String sessionId
});




}
/// @nodoc
class _$MuseAcpSessionRefCopyWithImpl<$Res>
    implements $MuseAcpSessionRefCopyWith<$Res> {
  _$MuseAcpSessionRefCopyWithImpl(this._self, this._then);

  final MuseAcpSessionRef _self;
  final $Res Function(MuseAcpSessionRef) _then;

/// Create a copy of MuseAcpSessionRef
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,}) {
  return _then(MuseAcpSessionRef(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseAcpSessionRef implements MuseAcpSessionRef {
  const _MuseAcpSessionRef({required this.sessionId});
  factory _MuseAcpSessionRef.fromJson(Map<String, dynamic> json) => _$MuseAcpSessionRefFromJson(json);

@override final  String sessionId;

/// Create a copy of MuseAcpSessionRef
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseAcpSessionRefCopyWith<_MuseAcpSessionRef> get copyWith => __$MuseAcpSessionRefCopyWithImpl<_MuseAcpSessionRef>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseAcpSessionRef&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId);
}

@override
String toString() {
    return 'MuseAcpSessionRef(sessionId: $sessionId)';
}


}

/// @nodoc
abstract mixin class _$MuseAcpSessionRefCopyWith<$Res> implements $MuseAcpSessionRefCopyWith<$Res> {
  factory _$MuseAcpSessionRefCopyWith(_MuseAcpSessionRef value, $Res Function(_MuseAcpSessionRef) _then) = __$MuseAcpSessionRefCopyWithImpl;
@override @useResult
$Res call({
 String sessionId
});




}
/// @nodoc
class __$MuseAcpSessionRefCopyWithImpl<$Res>
    implements _$MuseAcpSessionRefCopyWith<$Res> {
  __$MuseAcpSessionRefCopyWithImpl(this._self, this._then);

  final _MuseAcpSessionRef _self;
  final $Res Function(_MuseAcpSessionRef) _then;

/// Create a copy of MuseAcpSessionRef
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,}) {
  return _then(_MuseAcpSessionRef(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$MuseAcpSetConfigOptionParams {

 String get sessionId; String get configId; String get value;
/// Create a copy of MuseAcpSetConfigOptionParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpSetConfigOptionParamsCopyWith<MuseAcpSetConfigOptionParams> get copyWith => _$MuseAcpSetConfigOptionParamsCopyWithImpl<MuseAcpSetConfigOptionParams>(this as MuseAcpSetConfigOptionParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseAcpSetConfigOptionParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpSetConfigOptionParams&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.configId, _this.configId) || other.configId == _this.configId)&&(identical(other.value, _this.value) || other.value == _this.value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseAcpSetConfigOptionParams;
  return Object.hash(runtimeType,_this.sessionId,_this.configId,_this.value);
}

@override
String toString() {
  final _this = this as MuseAcpSetConfigOptionParams;
  return 'MuseAcpSetConfigOptionParams(sessionId: ${_this.sessionId}, configId: ${_this.configId}, value: ${_this.value})';
}


}

/// @nodoc
abstract mixin class $MuseAcpSetConfigOptionParamsCopyWith<$Res>  {
  factory $MuseAcpSetConfigOptionParamsCopyWith(MuseAcpSetConfigOptionParams value, $Res Function(MuseAcpSetConfigOptionParams) _then) = _$MuseAcpSetConfigOptionParamsCopyWithImpl;
@useResult
$Res call({
 String sessionId, String configId, String value
});




}
/// @nodoc
class _$MuseAcpSetConfigOptionParamsCopyWithImpl<$Res>
    implements $MuseAcpSetConfigOptionParamsCopyWith<$Res> {
  _$MuseAcpSetConfigOptionParamsCopyWithImpl(this._self, this._then);

  final MuseAcpSetConfigOptionParams _self;
  final $Res Function(MuseAcpSetConfigOptionParams) _then;

/// Create a copy of MuseAcpSetConfigOptionParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? configId = null,Object? value = null,}) {
  return _then(MuseAcpSetConfigOptionParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,configId: null == configId ? _self.configId : configId // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseAcpSetConfigOptionParams implements MuseAcpSetConfigOptionParams {
  const _MuseAcpSetConfigOptionParams({required this.sessionId, required this.configId, required this.value});
  factory _MuseAcpSetConfigOptionParams.fromJson(Map<String, dynamic> json) => _$MuseAcpSetConfigOptionParamsFromJson(json);

@override final  String sessionId;
@override final  String configId;
@override final  String value;

/// Create a copy of MuseAcpSetConfigOptionParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseAcpSetConfigOptionParamsCopyWith<_MuseAcpSetConfigOptionParams> get copyWith => __$MuseAcpSetConfigOptionParamsCopyWithImpl<_MuseAcpSetConfigOptionParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseAcpSetConfigOptionParams&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.configId, configId) || other.configId == configId)&&(identical(other.value, value) || other.value == value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,configId,value);
}

@override
String toString() {
    return 'MuseAcpSetConfigOptionParams(sessionId: $sessionId, configId: $configId, value: $value)';
}


}

/// @nodoc
abstract mixin class _$MuseAcpSetConfigOptionParamsCopyWith<$Res> implements $MuseAcpSetConfigOptionParamsCopyWith<$Res> {
  factory _$MuseAcpSetConfigOptionParamsCopyWith(_MuseAcpSetConfigOptionParams value, $Res Function(_MuseAcpSetConfigOptionParams) _then) = __$MuseAcpSetConfigOptionParamsCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, String configId, String value
});




}
/// @nodoc
class __$MuseAcpSetConfigOptionParamsCopyWithImpl<$Res>
    implements _$MuseAcpSetConfigOptionParamsCopyWith<$Res> {
  __$MuseAcpSetConfigOptionParamsCopyWithImpl(this._self, this._then);

  final _MuseAcpSetConfigOptionParams _self;
  final $Res Function(_MuseAcpSetConfigOptionParams) _then;

/// Create a copy of MuseAcpSetConfigOptionParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? configId = null,Object? value = null,}) {
  return _then(_MuseAcpSetConfigOptionParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,configId: null == configId ? _self.configId : configId // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$MuseAcpPermissionOutcome {

@JsonKey(unknownEnumValue: MuseAcpPermissionOutcomeKind.unknown) MuseAcpPermissionOutcomeKind get outcome; String? get optionId;
/// Create a copy of MuseAcpPermissionOutcome
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpPermissionOutcomeCopyWith<MuseAcpPermissionOutcome> get copyWith => _$MuseAcpPermissionOutcomeCopyWithImpl<MuseAcpPermissionOutcome>(this as MuseAcpPermissionOutcome, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseAcpPermissionOutcome;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpPermissionOutcome&&(identical(other.outcome, _this.outcome) || other.outcome == _this.outcome)&&(identical(other.optionId, _this.optionId) || other.optionId == _this.optionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseAcpPermissionOutcome;
  return Object.hash(runtimeType,_this.outcome,_this.optionId);
}

@override
String toString() {
  final _this = this as MuseAcpPermissionOutcome;
  return 'MuseAcpPermissionOutcome(outcome: ${_this.outcome}, optionId: ${_this.optionId})';
}


}

/// @nodoc
abstract mixin class $MuseAcpPermissionOutcomeCopyWith<$Res>  {
  factory $MuseAcpPermissionOutcomeCopyWith(MuseAcpPermissionOutcome value, $Res Function(MuseAcpPermissionOutcome) _then) = _$MuseAcpPermissionOutcomeCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: MuseAcpPermissionOutcomeKind.unknown) MuseAcpPermissionOutcomeKind outcome, String? optionId
});




}
/// @nodoc
class _$MuseAcpPermissionOutcomeCopyWithImpl<$Res>
    implements $MuseAcpPermissionOutcomeCopyWith<$Res> {
  _$MuseAcpPermissionOutcomeCopyWithImpl(this._self, this._then);

  final MuseAcpPermissionOutcome _self;
  final $Res Function(MuseAcpPermissionOutcome) _then;

/// Create a copy of MuseAcpPermissionOutcome
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? outcome = null,Object? optionId = freezed,}) {
  return _then(MuseAcpPermissionOutcome(
outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as MuseAcpPermissionOutcomeKind,optionId: freezed == optionId ? _self.optionId : optionId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseAcpPermissionOutcome implements MuseAcpPermissionOutcome {
  const _MuseAcpPermissionOutcome({@JsonKey(unknownEnumValue: MuseAcpPermissionOutcomeKind.unknown) required this.outcome, required this.optionId});
  factory _MuseAcpPermissionOutcome.fromJson(Map<String, dynamic> json) => _$MuseAcpPermissionOutcomeFromJson(json);

@override@JsonKey(unknownEnumValue: MuseAcpPermissionOutcomeKind.unknown) final  MuseAcpPermissionOutcomeKind outcome;
@override final  String? optionId;

/// Create a copy of MuseAcpPermissionOutcome
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseAcpPermissionOutcomeCopyWith<_MuseAcpPermissionOutcome> get copyWith => __$MuseAcpPermissionOutcomeCopyWithImpl<_MuseAcpPermissionOutcome>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseAcpPermissionOutcome&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.optionId, optionId) || other.optionId == optionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,outcome,optionId);
}

@override
String toString() {
    return 'MuseAcpPermissionOutcome(outcome: $outcome, optionId: $optionId)';
}


}

/// @nodoc
abstract mixin class _$MuseAcpPermissionOutcomeCopyWith<$Res> implements $MuseAcpPermissionOutcomeCopyWith<$Res> {
  factory _$MuseAcpPermissionOutcomeCopyWith(_MuseAcpPermissionOutcome value, $Res Function(_MuseAcpPermissionOutcome) _then) = __$MuseAcpPermissionOutcomeCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: MuseAcpPermissionOutcomeKind.unknown) MuseAcpPermissionOutcomeKind outcome, String? optionId
});




}
/// @nodoc
class __$MuseAcpPermissionOutcomeCopyWithImpl<$Res>
    implements _$MuseAcpPermissionOutcomeCopyWith<$Res> {
  __$MuseAcpPermissionOutcomeCopyWithImpl(this._self, this._then);

  final _MuseAcpPermissionOutcome _self;
  final $Res Function(_MuseAcpPermissionOutcome) _then;

/// Create a copy of MuseAcpPermissionOutcome
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? outcome = null,Object? optionId = freezed,}) {
  return _then(_MuseAcpPermissionOutcome(
outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as MuseAcpPermissionOutcomeKind,optionId: freezed == optionId ? _self.optionId : optionId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$MuseAcpPermissionResult {

 MuseAcpPermissionOutcome get outcome;
/// Create a copy of MuseAcpPermissionResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseAcpPermissionResultCopyWith<MuseAcpPermissionResult> get copyWith => _$MuseAcpPermissionResultCopyWithImpl<MuseAcpPermissionResult>(this as MuseAcpPermissionResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseAcpPermissionResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseAcpPermissionResult&&(identical(other.outcome, _this.outcome) || other.outcome == _this.outcome));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseAcpPermissionResult;
  return Object.hash(runtimeType,_this.outcome);
}

@override
String toString() {
  final _this = this as MuseAcpPermissionResult;
  return 'MuseAcpPermissionResult(outcome: ${_this.outcome})';
}


}

/// @nodoc
abstract mixin class $MuseAcpPermissionResultCopyWith<$Res>  {
  factory $MuseAcpPermissionResultCopyWith(MuseAcpPermissionResult value, $Res Function(MuseAcpPermissionResult) _then) = _$MuseAcpPermissionResultCopyWithImpl;
@useResult
$Res call({
 MuseAcpPermissionOutcome outcome
});


$MuseAcpPermissionOutcomeCopyWith<$Res> get outcome;

}
/// @nodoc
class _$MuseAcpPermissionResultCopyWithImpl<$Res>
    implements $MuseAcpPermissionResultCopyWith<$Res> {
  _$MuseAcpPermissionResultCopyWithImpl(this._self, this._then);

  final MuseAcpPermissionResult _self;
  final $Res Function(MuseAcpPermissionResult) _then;

/// Create a copy of MuseAcpPermissionResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? outcome = null,}) {
  return _then(MuseAcpPermissionResult(
outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as MuseAcpPermissionOutcome,
  ));
}
/// Create a copy of MuseAcpPermissionResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseAcpPermissionOutcomeCopyWith<$Res> get outcome {
  
  return $MuseAcpPermissionOutcomeCopyWith<$Res>(_self.outcome, (value) {
    return _then(_self.copyWith(outcome: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseAcpPermissionResult implements MuseAcpPermissionResult {
  const _MuseAcpPermissionResult({required this.outcome});
  factory _MuseAcpPermissionResult.fromJson(Map<String, dynamic> json) => _$MuseAcpPermissionResultFromJson(json);

@override final  MuseAcpPermissionOutcome outcome;

/// Create a copy of MuseAcpPermissionResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseAcpPermissionResultCopyWith<_MuseAcpPermissionResult> get copyWith => __$MuseAcpPermissionResultCopyWithImpl<_MuseAcpPermissionResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseAcpPermissionResult&&(identical(other.outcome, outcome) || other.outcome == outcome));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,outcome);
}

@override
String toString() {
    return 'MuseAcpPermissionResult(outcome: $outcome)';
}


}

/// @nodoc
abstract mixin class _$MuseAcpPermissionResultCopyWith<$Res> implements $MuseAcpPermissionResultCopyWith<$Res> {
  factory _$MuseAcpPermissionResultCopyWith(_MuseAcpPermissionResult value, $Res Function(_MuseAcpPermissionResult) _then) = __$MuseAcpPermissionResultCopyWithImpl;
@override @useResult
$Res call({
 MuseAcpPermissionOutcome outcome
});


@override $MuseAcpPermissionOutcomeCopyWith<$Res> get outcome;

}
/// @nodoc
class __$MuseAcpPermissionResultCopyWithImpl<$Res>
    implements _$MuseAcpPermissionResultCopyWith<$Res> {
  __$MuseAcpPermissionResultCopyWithImpl(this._self, this._then);

  final _MuseAcpPermissionResult _self;
  final $Res Function(_MuseAcpPermissionResult) _then;

/// Create a copy of MuseAcpPermissionResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? outcome = null,}) {
  return _then(_MuseAcpPermissionResult(
outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as MuseAcpPermissionOutcome,
  ));
}

/// Create a copy of MuseAcpPermissionResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseAcpPermissionOutcomeCopyWith<$Res> get outcome {
  
  return $MuseAcpPermissionOutcomeCopyWith<$Res>(_self.outcome, (value) {
    return _then(_self.copyWith(outcome: value));
  });
}
}

/// @nodoc
mixin _$MuseAcpPromptCapabilities {

 bool get image; bool get embeddedContext;

  /// Serializes this MuseAcpPromptCapabilities to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpPromptCapabilities implements MuseAcpPromptCapabilities {
  const _MuseAcpPromptCapabilities({required this.image, required this.embeddedContext});
  

@override final  bool image;
@override final  bool embeddedContext;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpPromptCapabilitiesToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpSessionCapabilities {

 Map<String, Object?> get list;

  /// Serializes this MuseAcpSessionCapabilities to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpSessionCapabilities implements MuseAcpSessionCapabilities {
  const _MuseAcpSessionCapabilities({required  Map<String, Object?> list}): _list = list;
  

 final  Map<String, Object?> _list;
@override Map<String, Object?> get list {
  if (_list is EqualUnmodifiableMapView) return _list;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_list);
}



@override
Map<String, dynamic> toJson() {
  return _$MuseAcpSessionCapabilitiesToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpAgentCapabilities {

 bool get loadSession; MuseAcpPromptCapabilities get promptCapabilities; MuseAcpSessionCapabilities get sessionCapabilities;

  /// Serializes this MuseAcpAgentCapabilities to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpAgentCapabilities implements MuseAcpAgentCapabilities {
  const _MuseAcpAgentCapabilities({required this.loadSession, required this.promptCapabilities, required this.sessionCapabilities});
  

@override final  bool loadSession;
@override final  MuseAcpPromptCapabilities promptCapabilities;
@override final  MuseAcpSessionCapabilities sessionCapabilities;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpAgentCapabilitiesToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpInitializeResult {

 int get protocolVersion; MuseAcpAgentCapabilities get agentCapabilities;

  /// Serializes this MuseAcpInitializeResult to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpInitializeResult implements MuseAcpInitializeResult {
  const _MuseAcpInitializeResult({required this.protocolVersion, required this.agentCapabilities});
  

@override final  int protocolVersion;
@override final  MuseAcpAgentCapabilities agentCapabilities;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpInitializeResultToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpConfigValue {

 String get value; String get name;

  /// Serializes this MuseAcpConfigValue to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpConfigValue implements MuseAcpConfigValue {
  const _MuseAcpConfigValue({required this.value, required this.name});
  

@override final  String value;
@override final  String name;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpConfigValueToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpConfigOption {

 String get id; String get name; String get category; MuseAcpConfigOptionType get type; String? get currentValue; List<MuseAcpConfigValue> get options;

  /// Serializes this MuseAcpConfigOption to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpConfigOption implements MuseAcpConfigOption {
  const _MuseAcpConfigOption({required this.id, required this.name, required this.category, required this.type, required this.currentValue, required  List<MuseAcpConfigValue> options}): _options = options;
  

@override final  String id;
@override final  String name;
@override final  String category;
@override final  MuseAcpConfigOptionType type;
@override final  String? currentValue;
 final  List<MuseAcpConfigValue> _options;
@override List<MuseAcpConfigValue> get options {
  if (_options is EqualUnmodifiableListView) return _options;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_options);
}



@override
Map<String, dynamic> toJson() {
  return _$MuseAcpConfigOptionToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpSessionResult {

 String? get sessionId; List<MuseAcpConfigOption> get configOptions;

  /// Serializes this MuseAcpSessionResult to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpSessionResult implements MuseAcpSessionResult {
  const _MuseAcpSessionResult({required this.sessionId, required  List<MuseAcpConfigOption> configOptions}): _configOptions = configOptions;
  

@override final  String? sessionId;
 final  List<MuseAcpConfigOption> _configOptions;
@override List<MuseAcpConfigOption> get configOptions {
  if (_configOptions is EqualUnmodifiableListView) return _configOptions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_configOptions);
}



@override
Map<String, dynamic> toJson() {
  return _$MuseAcpSessionResultToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpPromptResult {

 MuseAcpStopReason get stopReason;

  /// Serializes this MuseAcpPromptResult to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpPromptResult implements MuseAcpPromptResult {
  const _MuseAcpPromptResult({required this.stopReason});
  

@override final  MuseAcpStopReason stopReason;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpPromptResultToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpContent {

 String get text; MuseAcpContentType get type;

  /// Serializes this MuseAcpContent to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class MuseAcpTextContent implements MuseAcpContent {
  const MuseAcpTextContent({required this.text, this.type = MuseAcpContentType.text});
  

@override final  String text;
@override@JsonKey() final  MuseAcpContentType type;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpTextContentToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpToolContent {

 MuseAcpContent get content; MuseAcpContentType get type;

  /// Serializes this MuseAcpToolContent to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class MuseAcpToolTextContent implements MuseAcpToolContent {
  const MuseAcpToolTextContent({required this.content, this.type = MuseAcpContentType.content});
  

@override final  MuseAcpContent content;
@override@JsonKey() final  MuseAcpContentType type;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpToolTextContentToJson(this, );
}





}





/// @nodoc
mixin _$MuseAcpToolMeta {

 String? get museTool;

  /// Serializes this MuseAcpToolMeta to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable()

class _MuseAcpToolMeta implements MuseAcpToolMeta {
  const _MuseAcpToolMeta({required this.museTool});
  factory _MuseAcpToolMeta.fromJson(Map<String, dynamic> json) => _$MuseAcpToolMetaFromJson(json);

@override final  String? museTool;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpToolMetaToJson(this, );
}





}





/// @nodoc
mixin _$MuseAcpShellInput {

 String? get command;







}





/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseAcpShellInput implements MuseAcpShellInput {
  const _MuseAcpShellInput({required this.command});
  factory _MuseAcpShellInput.fromJson(Map<String, dynamic> json) => _$MuseAcpShellInputFromJson(json);

@override final  String? command;








}




/// @nodoc
mixin _$MuseAcpCommand {

 String get name; String get description;

  /// Serializes this MuseAcpCommand to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpCommand implements MuseAcpCommand {
  const _MuseAcpCommand({required this.name, required this.description});
  

@override final  String name;
@override final  String description;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpCommandToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpUpdate {



  /// Serializes this MuseAcpUpdate to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class MuseAcpAgentMessageChunk implements MuseAcpUpdate {
  const MuseAcpAgentMessageChunk({required this.content, required this.messageId,  String? $type}): $type = $type ?? 'agent_message_chunk';
  

 final  MuseAcpContent content;
 final  String messageId;

@JsonKey(name: 'sessionUpdate')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$MuseAcpAgentMessageChunkToJson(this, );
}





}




/// @nodoc
@JsonSerializable(createFactory: false)

class MuseAcpAgentThoughtChunk implements MuseAcpUpdate {
  const MuseAcpAgentThoughtChunk({required this.content, required this.messageId,  String? $type}): $type = $type ?? 'agent_thought_chunk';
  

 final  MuseAcpContent content;
 final  String messageId;

@JsonKey(name: 'sessionUpdate')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$MuseAcpAgentThoughtChunkToJson(this, );
}





}




/// @nodoc
@JsonSerializable(createFactory: false)

class MuseAcpUserMessageChunk implements MuseAcpUpdate {
  const MuseAcpUserMessageChunk({required this.content, required this.messageId,  String? $type}): $type = $type ?? 'user_message_chunk';
  

 final  MuseAcpContent content;
 final  String messageId;

@JsonKey(name: 'sessionUpdate')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$MuseAcpUserMessageChunkToJson(this, );
}





}




/// @nodoc
@JsonSerializable(createFactory: false)

class MuseAcpToolCall implements MuseAcpUpdate {
  const MuseAcpToolCall({required this.toolCallId, required this.title, required this.status, required  Map<String, dynamic>? rawInput, required  List<MuseAcpToolContent> content, @JsonKey(name: "_meta") required this.meta,  String? $type}): _rawInput = rawInput,_content = content,$type = $type ?? 'tool_call';
  

 final  String toolCallId;
 final  String title;
 final  MuseAcpToolStatus status;
 final  Map<String, dynamic>? _rawInput;
 Map<String, dynamic>? get rawInput {
  final value = _rawInput;
  if (value == null) return null;
  if (_rawInput is EqualUnmodifiableMapView) return _rawInput;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

 final  List<MuseAcpToolContent> _content;
 List<MuseAcpToolContent> get content {
  if (_content is EqualUnmodifiableListView) return _content;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_content);
}

@JsonKey(name: "_meta") final  MuseAcpToolMeta meta;

@JsonKey(name: 'sessionUpdate')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$MuseAcpToolCallToJson(this, );
}





}




/// @nodoc
@JsonSerializable(createFactory: false)

class MuseAcpToolCallUpdate implements MuseAcpUpdate {
  const MuseAcpToolCallUpdate({required this.toolCallId, required this.title, required this.status, required  Map<String, dynamic>? rawInput, required  List<MuseAcpToolContent>? content, @JsonKey(name: "_meta") required this.meta,  String? $type}): _rawInput = rawInput,_content = content,$type = $type ?? 'tool_call_update';
  

 final  String toolCallId;
 final  String? title;
 final  MuseAcpToolStatus status;
 final  Map<String, dynamic>? _rawInput;
 Map<String, dynamic>? get rawInput {
  final value = _rawInput;
  if (value == null) return null;
  if (_rawInput is EqualUnmodifiableMapView) return _rawInput;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

 final  List<MuseAcpToolContent>? _content;
 List<MuseAcpToolContent>? get content {
  final value = _content;
  if (value == null) return null;
  if (_content is EqualUnmodifiableListView) return _content;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@JsonKey(name: "_meta") final  MuseAcpToolMeta meta;

@JsonKey(name: 'sessionUpdate')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$MuseAcpToolCallUpdateToJson(this, );
}





}




/// @nodoc
@JsonSerializable(createFactory: false)

class MuseAcpSessionInfoUpdate implements MuseAcpUpdate {
  const MuseAcpSessionInfoUpdate({required this.title,  String? $type}): $type = $type ?? 'session_info_update';
  

 final  String title;

@JsonKey(name: 'sessionUpdate')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$MuseAcpSessionInfoUpdateToJson(this, );
}





}




/// @nodoc
@JsonSerializable(createFactory: false)

class MuseAcpAvailableCommandsUpdate implements MuseAcpUpdate {
  const MuseAcpAvailableCommandsUpdate({required  List<MuseAcpCommand> availableCommands,  String? $type}): _availableCommands = availableCommands,$type = $type ?? 'available_commands_update';
  

 final  List<MuseAcpCommand> _availableCommands;
 List<MuseAcpCommand> get availableCommands {
  if (_availableCommands is EqualUnmodifiableListView) return _availableCommands;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_availableCommands);
}


@JsonKey(name: 'sessionUpdate')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$MuseAcpAvailableCommandsUpdateToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpSessionNotification {

 String get sessionId; MuseAcpUpdate get update;

  /// Serializes this MuseAcpSessionNotification to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpSessionNotification implements MuseAcpSessionNotification {
  const _MuseAcpSessionNotification({required this.sessionId, required this.update});
  

@override final  String sessionId;
@override final  MuseAcpUpdate update;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpSessionNotificationToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpPermissionOption {

 String get optionId; String get name; MuseAcpPermissionOptionKind get kind;

  /// Serializes this MuseAcpPermissionOption to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpPermissionOption implements MuseAcpPermissionOption {
  const _MuseAcpPermissionOption({required this.optionId, required this.name, required this.kind});
  

@override final  String optionId;
@override final  String name;
@override final  MuseAcpPermissionOptionKind kind;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpPermissionOptionToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpPermissionToolCall {

 String get toolCallId; String get title; String get kind;

  /// Serializes this MuseAcpPermissionToolCall to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpPermissionToolCall implements MuseAcpPermissionToolCall {
  const _MuseAcpPermissionToolCall({required this.toolCallId, required this.title, required this.kind});
  

@override final  String toolCallId;
@override final  String title;
@override final  String kind;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpPermissionToolCallToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpPermissionRequest {

 String get sessionId; MuseAcpPermissionToolCall get toolCall; List<MuseAcpPermissionOption> get options;

  /// Serializes this MuseAcpPermissionRequest to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpPermissionRequest implements MuseAcpPermissionRequest {
  const _MuseAcpPermissionRequest({required this.sessionId, required this.toolCall, required  List<MuseAcpPermissionOption> options}): _options = options;
  

@override final  String sessionId;
@override final  MuseAcpPermissionToolCall toolCall;
 final  List<MuseAcpPermissionOption> _options;
@override List<MuseAcpPermissionOption> get options {
  if (_options is EqualUnmodifiableListView) return _options;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_options);
}



@override
Map<String, dynamic> toJson() {
  return _$MuseAcpPermissionRequestToJson(this, );
}





}




/// @nodoc
mixin _$MuseAcpCancelRequest {

 Object get requestId;

  /// Serializes this MuseAcpCancelRequest to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseAcpCancelRequest implements MuseAcpCancelRequest {
  const _MuseAcpCancelRequest({required this.requestId});
  

@override final  Object requestId;


@override
Map<String, dynamic> toJson() {
  return _$MuseAcpCancelRequestToJson(this, );
}





}




// dart format on
