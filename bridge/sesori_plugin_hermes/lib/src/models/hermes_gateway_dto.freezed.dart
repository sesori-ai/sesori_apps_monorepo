// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'hermes_gateway_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$HermesGatewayAttachDto {

@JsonKey(unknownEnumValue: HermesGatewayState.unrecognized) HermesGatewayState get state; String? get url; List<String>? get protocols;
/// Create a copy of HermesGatewayAttachDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesGatewayAttachDtoCopyWith<HermesGatewayAttachDto> get copyWith => _$HermesGatewayAttachDtoCopyWithImpl<HermesGatewayAttachDto>(this as HermesGatewayAttachDto, _$identity);

  /// Serializes this HermesGatewayAttachDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesGatewayAttachDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesGatewayAttachDto&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.url, _this.url) || other.url == _this.url)&&const DeepCollectionEquality().equals(other.protocols, _this.protocols));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesGatewayAttachDto;
  return Object.hash(runtimeType,_this.state,_this.url,const DeepCollectionEquality().hash(_this.protocols));
}



}

/// @nodoc
abstract mixin class $HermesGatewayAttachDtoCopyWith<$Res>  {
  factory $HermesGatewayAttachDtoCopyWith(HermesGatewayAttachDto value, $Res Function(HermesGatewayAttachDto) _then) = _$HermesGatewayAttachDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: HermesGatewayState.unrecognized) HermesGatewayState state, String? url, List<String>? protocols
});




}
/// @nodoc
class _$HermesGatewayAttachDtoCopyWithImpl<$Res>
    implements $HermesGatewayAttachDtoCopyWith<$Res> {
  _$HermesGatewayAttachDtoCopyWithImpl(this._self, this._then);

  final HermesGatewayAttachDto _self;
  final $Res Function(HermesGatewayAttachDto) _then;

/// Create a copy of HermesGatewayAttachDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? state = null,Object? url = freezed,Object? protocols = freezed,}) {
  return _then(HermesGatewayAttachDto(
state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as HermesGatewayState,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String?,protocols: freezed == protocols ? _self.protocols : protocols // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesGatewayAttachDto implements HermesGatewayAttachDto {
  const _HermesGatewayAttachDto({@JsonKey(unknownEnumValue: HermesGatewayState.unrecognized) required this.state, required this.url, required  List<String>? protocols}): _protocols = protocols;
  factory _HermesGatewayAttachDto.fromJson(Map<String, dynamic> json) => _$HermesGatewayAttachDtoFromJson(json);

@override@JsonKey(unknownEnumValue: HermesGatewayState.unrecognized) final  HermesGatewayState state;
@override final  String? url;
 final  List<String>? _protocols;
@override List<String>? get protocols {
  final value = _protocols;
  if (value == null) return null;
  if (_protocols is EqualUnmodifiableListView) return _protocols;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of HermesGatewayAttachDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesGatewayAttachDtoCopyWith<_HermesGatewayAttachDto> get copyWith => __$HermesGatewayAttachDtoCopyWithImpl<_HermesGatewayAttachDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesGatewayAttachDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesGatewayAttachDto&&(identical(other.state, state) || other.state == state)&&(identical(other.url, url) || other.url == url)&&const DeepCollectionEquality().equals(other.protocols, _protocols));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,state,url,const DeepCollectionEquality().hash(_protocols));
}



}

/// @nodoc
abstract mixin class _$HermesGatewayAttachDtoCopyWith<$Res> implements $HermesGatewayAttachDtoCopyWith<$Res> {
  factory _$HermesGatewayAttachDtoCopyWith(_HermesGatewayAttachDto value, $Res Function(_HermesGatewayAttachDto) _then) = __$HermesGatewayAttachDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: HermesGatewayState.unrecognized) HermesGatewayState state, String? url, List<String>? protocols
});




}
/// @nodoc
class __$HermesGatewayAttachDtoCopyWithImpl<$Res>
    implements _$HermesGatewayAttachDtoCopyWith<$Res> {
  __$HermesGatewayAttachDtoCopyWithImpl(this._self, this._then);

  final _HermesGatewayAttachDto _self;
  final $Res Function(_HermesGatewayAttachDto) _then;

/// Create a copy of HermesGatewayAttachDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? state = null,Object? url = freezed,Object? protocols = freezed,}) {
  return _then(_HermesGatewayAttachDto(
state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as HermesGatewayState,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String?,protocols: freezed == protocols ? _self._protocols : protocols // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}


}


/// @nodoc
mixin _$HermesGatewayFrameDto {

 String? get id; Map<String, dynamic>? get result; HermesGatewayErrorDto? get error;/// Of an event. A session's requests to its clients carry others.
 HermesGatewayEventDto? get params;
/// Create a copy of HermesGatewayFrameDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesGatewayFrameDtoCopyWith<HermesGatewayFrameDto> get copyWith => _$HermesGatewayFrameDtoCopyWithImpl<HermesGatewayFrameDto>(this as HermesGatewayFrameDto, _$identity);

  /// Serializes this HermesGatewayFrameDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesGatewayFrameDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesGatewayFrameDto&&(identical(other.id, _this.id) || other.id == _this.id)&&const DeepCollectionEquality().equals(other.result, _this.result)&&(identical(other.error, _this.error) || other.error == _this.error)&&(identical(other.params, _this.params) || other.params == _this.params));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesGatewayFrameDto;
  return Object.hash(runtimeType,_this.id,const DeepCollectionEquality().hash(_this.result),_this.error,_this.params);
}



}

/// @nodoc
abstract mixin class $HermesGatewayFrameDtoCopyWith<$Res>  {
  factory $HermesGatewayFrameDtoCopyWith(HermesGatewayFrameDto value, $Res Function(HermesGatewayFrameDto) _then) = _$HermesGatewayFrameDtoCopyWithImpl;
@useResult
$Res call({
 String? id, Map<String, dynamic>? result, HermesGatewayErrorDto? error, HermesGatewayEventDto? params
});


$HermesGatewayErrorDtoCopyWith<$Res>? get error;$HermesGatewayEventDtoCopyWith<$Res>? get params;

}
/// @nodoc
class _$HermesGatewayFrameDtoCopyWithImpl<$Res>
    implements $HermesGatewayFrameDtoCopyWith<$Res> {
  _$HermesGatewayFrameDtoCopyWithImpl(this._self, this._then);

  final HermesGatewayFrameDto _self;
  final $Res Function(HermesGatewayFrameDto) _then;

/// Create a copy of HermesGatewayFrameDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? result = freezed,Object? error = freezed,Object? params = freezed,}) {
  return _then(HermesGatewayFrameDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,result: freezed == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as HermesGatewayErrorDto?,params: freezed == params ? _self.params : params // ignore: cast_nullable_to_non_nullable
as HermesGatewayEventDto?,
  ));
}
/// Create a copy of HermesGatewayFrameDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesGatewayErrorDtoCopyWith<$Res>? get error {
    if (_self.error == null) {
    return null;
  }

  return $HermesGatewayErrorDtoCopyWith<$Res>(_self.error!, (value) {
    return _then(_self.copyWith(error: value));
  });
}/// Create a copy of HermesGatewayFrameDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesGatewayEventDtoCopyWith<$Res>? get params {
    if (_self.params == null) {
    return null;
  }

  return $HermesGatewayEventDtoCopyWith<$Res>(_self.params!, (value) {
    return _then(_self.copyWith(params: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _HermesGatewayFrameDto implements HermesGatewayFrameDto {
  const _HermesGatewayFrameDto({required this.id, required  Map<String, dynamic>? result, required this.error, required this.params}): _result = result;
  factory _HermesGatewayFrameDto.fromJson(Map<String, dynamic> json) => _$HermesGatewayFrameDtoFromJson(json);

@override final  String? id;
 final  Map<String, dynamic>? _result;
@override Map<String, dynamic>? get result {
  final value = _result;
  if (value == null) return null;
  if (_result is EqualUnmodifiableMapView) return _result;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

@override final  HermesGatewayErrorDto? error;
/// Of an event. A session's requests to its clients carry others.
@override final  HermesGatewayEventDto? params;

/// Create a copy of HermesGatewayFrameDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesGatewayFrameDtoCopyWith<_HermesGatewayFrameDto> get copyWith => __$HermesGatewayFrameDtoCopyWithImpl<_HermesGatewayFrameDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesGatewayFrameDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesGatewayFrameDto&&(identical(other.id, id) || other.id == id)&&const DeepCollectionEquality().equals(other.result, _result)&&(identical(other.error, error) || other.error == error)&&(identical(other.params, params) || other.params == params));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,const DeepCollectionEquality().hash(_result),error,params);
}



}

/// @nodoc
abstract mixin class _$HermesGatewayFrameDtoCopyWith<$Res> implements $HermesGatewayFrameDtoCopyWith<$Res> {
  factory _$HermesGatewayFrameDtoCopyWith(_HermesGatewayFrameDto value, $Res Function(_HermesGatewayFrameDto) _then) = __$HermesGatewayFrameDtoCopyWithImpl;
@override @useResult
$Res call({
 String? id, Map<String, dynamic>? result, HermesGatewayErrorDto? error, HermesGatewayEventDto? params
});


@override $HermesGatewayErrorDtoCopyWith<$Res>? get error;@override $HermesGatewayEventDtoCopyWith<$Res>? get params;

}
/// @nodoc
class __$HermesGatewayFrameDtoCopyWithImpl<$Res>
    implements _$HermesGatewayFrameDtoCopyWith<$Res> {
  __$HermesGatewayFrameDtoCopyWithImpl(this._self, this._then);

  final _HermesGatewayFrameDto _self;
  final $Res Function(_HermesGatewayFrameDto) _then;

/// Create a copy of HermesGatewayFrameDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? result = freezed,Object? error = freezed,Object? params = freezed,}) {
  return _then(_HermesGatewayFrameDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,result: freezed == result ? _self._result : result // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as HermesGatewayErrorDto?,params: freezed == params ? _self.params : params // ignore: cast_nullable_to_non_nullable
as HermesGatewayEventDto?,
  ));
}

/// Create a copy of HermesGatewayFrameDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesGatewayErrorDtoCopyWith<$Res>? get error {
    if (_self.error == null) {
    return null;
  }

  return $HermesGatewayErrorDtoCopyWith<$Res>(_self.error!, (value) {
    return _then(_self.copyWith(error: value));
  });
}/// Create a copy of HermesGatewayFrameDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesGatewayEventDtoCopyWith<$Res>? get params {
    if (_self.params == null) {
    return null;
  }

  return $HermesGatewayEventDtoCopyWith<$Res>(_self.params!, (value) {
    return _then(_self.copyWith(params: value));
  });
}
}


/// @nodoc
mixin _$HermesGatewayEventDto {

@JsonKey(unknownEnumValue: HermesGatewayEventType.unrecognized) HermesGatewayEventType? get type;/// Its shape depends on [type]; a [HermesSessionInfoDto] for `session.info`.
 Object? get payload;
/// Create a copy of HermesGatewayEventDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesGatewayEventDtoCopyWith<HermesGatewayEventDto> get copyWith => _$HermesGatewayEventDtoCopyWithImpl<HermesGatewayEventDto>(this as HermesGatewayEventDto, _$identity);

  /// Serializes this HermesGatewayEventDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesGatewayEventDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesGatewayEventDto&&(identical(other.type, _this.type) || other.type == _this.type)&&const DeepCollectionEquality().equals(other.payload, _this.payload));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesGatewayEventDto;
  return Object.hash(runtimeType,_this.type,const DeepCollectionEquality().hash(_this.payload));
}



}

/// @nodoc
abstract mixin class $HermesGatewayEventDtoCopyWith<$Res>  {
  factory $HermesGatewayEventDtoCopyWith(HermesGatewayEventDto value, $Res Function(HermesGatewayEventDto) _then) = _$HermesGatewayEventDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: HermesGatewayEventType.unrecognized) HermesGatewayEventType? type, Object? payload
});




}
/// @nodoc
class _$HermesGatewayEventDtoCopyWithImpl<$Res>
    implements $HermesGatewayEventDtoCopyWith<$Res> {
  _$HermesGatewayEventDtoCopyWithImpl(this._self, this._then);

  final HermesGatewayEventDto _self;
  final $Res Function(HermesGatewayEventDto) _then;

/// Create a copy of HermesGatewayEventDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = freezed,Object? payload = freezed,}) {
  return _then(HermesGatewayEventDto(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as HermesGatewayEventType?,payload: freezed == payload ? _self.payload : payload ,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesGatewayEventDto implements HermesGatewayEventDto {
  const _HermesGatewayEventDto({@JsonKey(unknownEnumValue: HermesGatewayEventType.unrecognized) required this.type, required this.payload});
  factory _HermesGatewayEventDto.fromJson(Map<String, dynamic> json) => _$HermesGatewayEventDtoFromJson(json);

@override@JsonKey(unknownEnumValue: HermesGatewayEventType.unrecognized) final  HermesGatewayEventType? type;
/// Its shape depends on [type]; a [HermesSessionInfoDto] for `session.info`.
@override final  Object? payload;

/// Create a copy of HermesGatewayEventDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesGatewayEventDtoCopyWith<_HermesGatewayEventDto> get copyWith => __$HermesGatewayEventDtoCopyWithImpl<_HermesGatewayEventDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesGatewayEventDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesGatewayEventDto&&(identical(other.type, type) || other.type == type)&&const DeepCollectionEquality().equals(other.payload, payload));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type,const DeepCollectionEquality().hash(payload));
}



}

/// @nodoc
abstract mixin class _$HermesGatewayEventDtoCopyWith<$Res> implements $HermesGatewayEventDtoCopyWith<$Res> {
  factory _$HermesGatewayEventDtoCopyWith(_HermesGatewayEventDto value, $Res Function(_HermesGatewayEventDto) _then) = __$HermesGatewayEventDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: HermesGatewayEventType.unrecognized) HermesGatewayEventType? type, Object? payload
});




}
/// @nodoc
class __$HermesGatewayEventDtoCopyWithImpl<$Res>
    implements _$HermesGatewayEventDtoCopyWith<$Res> {
  __$HermesGatewayEventDtoCopyWithImpl(this._self, this._then);

  final _HermesGatewayEventDto _self;
  final $Res Function(_HermesGatewayEventDto) _then;

/// Create a copy of HermesGatewayEventDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = freezed,Object? payload = freezed,}) {
  return _then(_HermesGatewayEventDto(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as HermesGatewayEventType?,payload: freezed == payload ? _self.payload : payload ,
  ));
}


}


/// @nodoc
mixin _$HermesSessionInfoDto {

 bool? get running;@JsonKey(name: "execution_generation") int? get executionGeneration;
/// Create a copy of HermesSessionInfoDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesSessionInfoDtoCopyWith<HermesSessionInfoDto> get copyWith => _$HermesSessionInfoDtoCopyWithImpl<HermesSessionInfoDto>(this as HermesSessionInfoDto, _$identity);

  /// Serializes this HermesSessionInfoDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesSessionInfoDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesSessionInfoDto&&(identical(other.running, _this.running) || other.running == _this.running)&&(identical(other.executionGeneration, _this.executionGeneration) || other.executionGeneration == _this.executionGeneration));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesSessionInfoDto;
  return Object.hash(runtimeType,_this.running,_this.executionGeneration);
}

@override
String toString() {
  final _this = this as HermesSessionInfoDto;
  return 'HermesSessionInfoDto(running: ${_this.running}, executionGeneration: ${_this.executionGeneration})';
}


}

/// @nodoc
abstract mixin class $HermesSessionInfoDtoCopyWith<$Res>  {
  factory $HermesSessionInfoDtoCopyWith(HermesSessionInfoDto value, $Res Function(HermesSessionInfoDto) _then) = _$HermesSessionInfoDtoCopyWithImpl;
@useResult
$Res call({
 bool? running,@JsonKey(name: "execution_generation") int? executionGeneration
});




}
/// @nodoc
class _$HermesSessionInfoDtoCopyWithImpl<$Res>
    implements $HermesSessionInfoDtoCopyWith<$Res> {
  _$HermesSessionInfoDtoCopyWithImpl(this._self, this._then);

  final HermesSessionInfoDto _self;
  final $Res Function(HermesSessionInfoDto) _then;

/// Create a copy of HermesSessionInfoDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? running = freezed,Object? executionGeneration = freezed,}) {
  return _then(HermesSessionInfoDto(
running: freezed == running ? _self.running : running // ignore: cast_nullable_to_non_nullable
as bool?,executionGeneration: freezed == executionGeneration ? _self.executionGeneration : executionGeneration // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesSessionInfoDto implements HermesSessionInfoDto {
  const _HermesSessionInfoDto({required this.running, @JsonKey(name: "execution_generation") required this.executionGeneration});
  factory _HermesSessionInfoDto.fromJson(Map<String, dynamic> json) => _$HermesSessionInfoDtoFromJson(json);

@override final  bool? running;
@override@JsonKey(name: "execution_generation") final  int? executionGeneration;

/// Create a copy of HermesSessionInfoDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesSessionInfoDtoCopyWith<_HermesSessionInfoDto> get copyWith => __$HermesSessionInfoDtoCopyWithImpl<_HermesSessionInfoDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesSessionInfoDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesSessionInfoDto&&(identical(other.running, running) || other.running == running)&&(identical(other.executionGeneration, executionGeneration) || other.executionGeneration == executionGeneration));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,running,executionGeneration);
}

@override
String toString() {
    return 'HermesSessionInfoDto(running: $running, executionGeneration: $executionGeneration)';
}


}

/// @nodoc
abstract mixin class _$HermesSessionInfoDtoCopyWith<$Res> implements $HermesSessionInfoDtoCopyWith<$Res> {
  factory _$HermesSessionInfoDtoCopyWith(_HermesSessionInfoDto value, $Res Function(_HermesSessionInfoDto) _then) = __$HermesSessionInfoDtoCopyWithImpl;
@override @useResult
$Res call({
 bool? running,@JsonKey(name: "execution_generation") int? executionGeneration
});




}
/// @nodoc
class __$HermesSessionInfoDtoCopyWithImpl<$Res>
    implements _$HermesSessionInfoDtoCopyWith<$Res> {
  __$HermesSessionInfoDtoCopyWithImpl(this._self, this._then);

  final _HermesSessionInfoDto _self;
  final $Res Function(_HermesSessionInfoDto) _then;

/// Create a copy of HermesSessionInfoDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? running = freezed,Object? executionGeneration = freezed,}) {
  return _then(_HermesSessionInfoDto(
running: freezed == running ? _self.running : running // ignore: cast_nullable_to_non_nullable
as bool?,executionGeneration: freezed == executionGeneration ? _self.executionGeneration : executionGeneration // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$HermesActiveSessionsDto {

 List<HermesActiveSessionDto> get sessions;
/// Create a copy of HermesActiveSessionsDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesActiveSessionsDtoCopyWith<HermesActiveSessionsDto> get copyWith => _$HermesActiveSessionsDtoCopyWithImpl<HermesActiveSessionsDto>(this as HermesActiveSessionsDto, _$identity);

  /// Serializes this HermesActiveSessionsDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesActiveSessionsDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesActiveSessionsDto&&const DeepCollectionEquality().equals(other.sessions, _this.sessions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesActiveSessionsDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.sessions));
}

@override
String toString() {
  final _this = this as HermesActiveSessionsDto;
  return 'HermesActiveSessionsDto(sessions: ${_this.sessions})';
}


}

/// @nodoc
abstract mixin class $HermesActiveSessionsDtoCopyWith<$Res>  {
  factory $HermesActiveSessionsDtoCopyWith(HermesActiveSessionsDto value, $Res Function(HermesActiveSessionsDto) _then) = _$HermesActiveSessionsDtoCopyWithImpl;
@useResult
$Res call({
 List<HermesActiveSessionDto> sessions
});




}
/// @nodoc
class _$HermesActiveSessionsDtoCopyWithImpl<$Res>
    implements $HermesActiveSessionsDtoCopyWith<$Res> {
  _$HermesActiveSessionsDtoCopyWithImpl(this._self, this._then);

  final HermesActiveSessionsDto _self;
  final $Res Function(HermesActiveSessionsDto) _then;

/// Create a copy of HermesActiveSessionsDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessions = null,}) {
  return _then(HermesActiveSessionsDto(
sessions: null == sessions ? _self.sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<HermesActiveSessionDto>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesActiveSessionsDto implements HermesActiveSessionsDto {
  const _HermesActiveSessionsDto({required  List<HermesActiveSessionDto> sessions}): _sessions = sessions;
  factory _HermesActiveSessionsDto.fromJson(Map<String, dynamic> json) => _$HermesActiveSessionsDtoFromJson(json);

 final  List<HermesActiveSessionDto> _sessions;
@override List<HermesActiveSessionDto> get sessions {
  if (_sessions is EqualUnmodifiableListView) return _sessions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sessions);
}


/// Create a copy of HermesActiveSessionsDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesActiveSessionsDtoCopyWith<_HermesActiveSessionsDto> get copyWith => __$HermesActiveSessionsDtoCopyWithImpl<_HermesActiveSessionsDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesActiveSessionsDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesActiveSessionsDto&&const DeepCollectionEquality().equals(other.sessions, _sessions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_sessions));
}

@override
String toString() {
    return 'HermesActiveSessionsDto(sessions: $sessions)';
}


}

/// @nodoc
abstract mixin class _$HermesActiveSessionsDtoCopyWith<$Res> implements $HermesActiveSessionsDtoCopyWith<$Res> {
  factory _$HermesActiveSessionsDtoCopyWith(_HermesActiveSessionsDto value, $Res Function(_HermesActiveSessionsDto) _then) = __$HermesActiveSessionsDtoCopyWithImpl;
@override @useResult
$Res call({
 List<HermesActiveSessionDto> sessions
});




}
/// @nodoc
class __$HermesActiveSessionsDtoCopyWithImpl<$Res>
    implements _$HermesActiveSessionsDtoCopyWith<$Res> {
  __$HermesActiveSessionsDtoCopyWithImpl(this._self, this._then);

  final _HermesActiveSessionsDto _self;
  final $Res Function(_HermesActiveSessionsDto) _then;

/// Create a copy of HermesActiveSessionsDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessions = null,}) {
  return _then(_HermesActiveSessionsDto(
sessions: null == sessions ? _self._sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<HermesActiveSessionDto>,
  ));
}


}


/// @nodoc
mixin _$HermesActiveSessionDto {

 String get id;@JsonKey(unknownEnumValue: HermesActiveSessionStatus.unrecognized) HermesActiveSessionStatus get status;
/// Create a copy of HermesActiveSessionDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesActiveSessionDtoCopyWith<HermesActiveSessionDto> get copyWith => _$HermesActiveSessionDtoCopyWithImpl<HermesActiveSessionDto>(this as HermesActiveSessionDto, _$identity);

  /// Serializes this HermesActiveSessionDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesActiveSessionDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesActiveSessionDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.status, _this.status) || other.status == _this.status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesActiveSessionDto;
  return Object.hash(runtimeType,_this.id,_this.status);
}

@override
String toString() {
  final _this = this as HermesActiveSessionDto;
  return 'HermesActiveSessionDto(id: ${_this.id}, status: ${_this.status})';
}


}

/// @nodoc
abstract mixin class $HermesActiveSessionDtoCopyWith<$Res>  {
  factory $HermesActiveSessionDtoCopyWith(HermesActiveSessionDto value, $Res Function(HermesActiveSessionDto) _then) = _$HermesActiveSessionDtoCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(unknownEnumValue: HermesActiveSessionStatus.unrecognized) HermesActiveSessionStatus status
});




}
/// @nodoc
class _$HermesActiveSessionDtoCopyWithImpl<$Res>
    implements $HermesActiveSessionDtoCopyWith<$Res> {
  _$HermesActiveSessionDtoCopyWithImpl(this._self, this._then);

  final HermesActiveSessionDto _self;
  final $Res Function(HermesActiveSessionDto) _then;

/// Create a copy of HermesActiveSessionDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? status = null,}) {
  return _then(HermesActiveSessionDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as HermesActiveSessionStatus,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesActiveSessionDto implements HermesActiveSessionDto {
  const _HermesActiveSessionDto({required this.id, @JsonKey(unknownEnumValue: HermesActiveSessionStatus.unrecognized) required this.status});
  factory _HermesActiveSessionDto.fromJson(Map<String, dynamic> json) => _$HermesActiveSessionDtoFromJson(json);

@override final  String id;
@override@JsonKey(unknownEnumValue: HermesActiveSessionStatus.unrecognized) final  HermesActiveSessionStatus status;

/// Create a copy of HermesActiveSessionDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesActiveSessionDtoCopyWith<_HermesActiveSessionDto> get copyWith => __$HermesActiveSessionDtoCopyWithImpl<_HermesActiveSessionDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesActiveSessionDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesActiveSessionDto&&(identical(other.id, id) || other.id == id)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,status);
}

@override
String toString() {
    return 'HermesActiveSessionDto(id: $id, status: $status)';
}


}

/// @nodoc
abstract mixin class _$HermesActiveSessionDtoCopyWith<$Res> implements $HermesActiveSessionDtoCopyWith<$Res> {
  factory _$HermesActiveSessionDtoCopyWith(_HermesActiveSessionDto value, $Res Function(_HermesActiveSessionDto) _then) = __$HermesActiveSessionDtoCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(unknownEnumValue: HermesActiveSessionStatus.unrecognized) HermesActiveSessionStatus status
});




}
/// @nodoc
class __$HermesActiveSessionDtoCopyWithImpl<$Res>
    implements _$HermesActiveSessionDtoCopyWith<$Res> {
  __$HermesActiveSessionDtoCopyWithImpl(this._self, this._then);

  final _HermesActiveSessionDto _self;
  final $Res Function(_HermesActiveSessionDto) _then;

/// Create a copy of HermesActiveSessionDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? status = null,}) {
  return _then(_HermesActiveSessionDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as HermesActiveSessionStatus,
  ));
}


}


/// @nodoc
mixin _$HermesGatewayErrorDto {

 int get code; HermesGatewayErrorDataDto? get data;
/// Create a copy of HermesGatewayErrorDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesGatewayErrorDtoCopyWith<HermesGatewayErrorDto> get copyWith => _$HermesGatewayErrorDtoCopyWithImpl<HermesGatewayErrorDto>(this as HermesGatewayErrorDto, _$identity);

  /// Serializes this HermesGatewayErrorDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesGatewayErrorDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesGatewayErrorDto&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.data, _this.data) || other.data == _this.data));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesGatewayErrorDto;
  return Object.hash(runtimeType,_this.code,_this.data);
}

@override
String toString() {
  final _this = this as HermesGatewayErrorDto;
  return 'HermesGatewayErrorDto(code: ${_this.code}, data: ${_this.data})';
}


}

/// @nodoc
abstract mixin class $HermesGatewayErrorDtoCopyWith<$Res>  {
  factory $HermesGatewayErrorDtoCopyWith(HermesGatewayErrorDto value, $Res Function(HermesGatewayErrorDto) _then) = _$HermesGatewayErrorDtoCopyWithImpl;
@useResult
$Res call({
 int code, HermesGatewayErrorDataDto? data
});


$HermesGatewayErrorDataDtoCopyWith<$Res>? get data;

}
/// @nodoc
class _$HermesGatewayErrorDtoCopyWithImpl<$Res>
    implements $HermesGatewayErrorDtoCopyWith<$Res> {
  _$HermesGatewayErrorDtoCopyWithImpl(this._self, this._then);

  final HermesGatewayErrorDto _self;
  final $Res Function(HermesGatewayErrorDto) _then;

/// Create a copy of HermesGatewayErrorDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? data = freezed,}) {
  return _then(HermesGatewayErrorDto(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as int,data: freezed == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as HermesGatewayErrorDataDto?,
  ));
}
/// Create a copy of HermesGatewayErrorDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesGatewayErrorDataDtoCopyWith<$Res>? get data {
    if (_self.data == null) {
    return null;
  }

  return $HermesGatewayErrorDataDtoCopyWith<$Res>(_self.data!, (value) {
    return _then(_self.copyWith(data: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _HermesGatewayErrorDto implements HermesGatewayErrorDto {
  const _HermesGatewayErrorDto({required this.code, required this.data});
  factory _HermesGatewayErrorDto.fromJson(Map<String, dynamic> json) => _$HermesGatewayErrorDtoFromJson(json);

@override final  int code;
@override final  HermesGatewayErrorDataDto? data;

/// Create a copy of HermesGatewayErrorDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesGatewayErrorDtoCopyWith<_HermesGatewayErrorDto> get copyWith => __$HermesGatewayErrorDtoCopyWithImpl<_HermesGatewayErrorDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesGatewayErrorDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesGatewayErrorDto&&(identical(other.code, code) || other.code == code)&&(identical(other.data, data) || other.data == data));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,code,data);
}

@override
String toString() {
    return 'HermesGatewayErrorDto(code: $code, data: $data)';
}


}

/// @nodoc
abstract mixin class _$HermesGatewayErrorDtoCopyWith<$Res> implements $HermesGatewayErrorDtoCopyWith<$Res> {
  factory _$HermesGatewayErrorDtoCopyWith(_HermesGatewayErrorDto value, $Res Function(_HermesGatewayErrorDto) _then) = __$HermesGatewayErrorDtoCopyWithImpl;
@override @useResult
$Res call({
 int code, HermesGatewayErrorDataDto? data
});


@override $HermesGatewayErrorDataDtoCopyWith<$Res>? get data;

}
/// @nodoc
class __$HermesGatewayErrorDtoCopyWithImpl<$Res>
    implements _$HermesGatewayErrorDtoCopyWith<$Res> {
  __$HermesGatewayErrorDtoCopyWithImpl(this._self, this._then);

  final _HermesGatewayErrorDto _self;
  final $Res Function(_HermesGatewayErrorDto) _then;

/// Create a copy of HermesGatewayErrorDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? data = freezed,}) {
  return _then(_HermesGatewayErrorDto(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as int,data: freezed == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as HermesGatewayErrorDataDto?,
  ));
}

/// Create a copy of HermesGatewayErrorDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesGatewayErrorDataDtoCopyWith<$Res>? get data {
    if (_self.data == null) {
    return null;
  }

  return $HermesGatewayErrorDataDtoCopyWith<$Res>(_self.data!, (value) {
    return _then(_self.copyWith(data: value));
  });
}
}


/// @nodoc
mixin _$HermesGatewayErrorDataDto {

 String? get reason;
/// Create a copy of HermesGatewayErrorDataDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesGatewayErrorDataDtoCopyWith<HermesGatewayErrorDataDto> get copyWith => _$HermesGatewayErrorDataDtoCopyWithImpl<HermesGatewayErrorDataDto>(this as HermesGatewayErrorDataDto, _$identity);

  /// Serializes this HermesGatewayErrorDataDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesGatewayErrorDataDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesGatewayErrorDataDto&&(identical(other.reason, _this.reason) || other.reason == _this.reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesGatewayErrorDataDto;
  return Object.hash(runtimeType,_this.reason);
}

@override
String toString() {
  final _this = this as HermesGatewayErrorDataDto;
  return 'HermesGatewayErrorDataDto(reason: ${_this.reason})';
}


}

/// @nodoc
abstract mixin class $HermesGatewayErrorDataDtoCopyWith<$Res>  {
  factory $HermesGatewayErrorDataDtoCopyWith(HermesGatewayErrorDataDto value, $Res Function(HermesGatewayErrorDataDto) _then) = _$HermesGatewayErrorDataDtoCopyWithImpl;
@useResult
$Res call({
 String? reason
});




}
/// @nodoc
class _$HermesGatewayErrorDataDtoCopyWithImpl<$Res>
    implements $HermesGatewayErrorDataDtoCopyWith<$Res> {
  _$HermesGatewayErrorDataDtoCopyWithImpl(this._self, this._then);

  final HermesGatewayErrorDataDto _self;
  final $Res Function(HermesGatewayErrorDataDto) _then;

/// Create a copy of HermesGatewayErrorDataDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? reason = freezed,}) {
  return _then(HermesGatewayErrorDataDto(
reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesGatewayErrorDataDto implements HermesGatewayErrorDataDto {
  const _HermesGatewayErrorDataDto({required this.reason});
  factory _HermesGatewayErrorDataDto.fromJson(Map<String, dynamic> json) => _$HermesGatewayErrorDataDtoFromJson(json);

@override final  String? reason;

/// Create a copy of HermesGatewayErrorDataDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesGatewayErrorDataDtoCopyWith<_HermesGatewayErrorDataDto> get copyWith => __$HermesGatewayErrorDataDtoCopyWithImpl<_HermesGatewayErrorDataDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesGatewayErrorDataDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesGatewayErrorDataDto&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'HermesGatewayErrorDataDto(reason: $reason)';
}


}

/// @nodoc
abstract mixin class _$HermesGatewayErrorDataDtoCopyWith<$Res> implements $HermesGatewayErrorDataDtoCopyWith<$Res> {
  factory _$HermesGatewayErrorDataDtoCopyWith(_HermesGatewayErrorDataDto value, $Res Function(_HermesGatewayErrorDataDto) _then) = __$HermesGatewayErrorDataDtoCopyWithImpl;
@override @useResult
$Res call({
 String? reason
});




}
/// @nodoc
class __$HermesGatewayErrorDataDtoCopyWithImpl<$Res>
    implements _$HermesGatewayErrorDataDtoCopyWith<$Res> {
  __$HermesGatewayErrorDataDtoCopyWithImpl(this._self, this._then);

  final _HermesGatewayErrorDataDto _self;
  final $Res Function(_HermesGatewayErrorDataDto) _then;

/// Create a copy of HermesGatewayErrorDataDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? reason = freezed,}) {
  return _then(_HermesGatewayErrorDataDto(
reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$HermesGatewaySessionDto {

@JsonKey(name: "session_id") String get sessionId;@JsonKey(name: "subscription_id") String get subscriptionId; bool get running;@JsonKey(name: "execution_generation") int get executionGeneration;/// Null on a gateway that predates `hold_queue`, which must not be sent it.
@JsonKey(name: "queue_held") bool? get queueHeld;
/// Create a copy of HermesGatewaySessionDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesGatewaySessionDtoCopyWith<HermesGatewaySessionDto> get copyWith => _$HermesGatewaySessionDtoCopyWithImpl<HermesGatewaySessionDto>(this as HermesGatewaySessionDto, _$identity);

  /// Serializes this HermesGatewaySessionDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesGatewaySessionDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesGatewaySessionDto&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.subscriptionId, _this.subscriptionId) || other.subscriptionId == _this.subscriptionId)&&(identical(other.running, _this.running) || other.running == _this.running)&&(identical(other.executionGeneration, _this.executionGeneration) || other.executionGeneration == _this.executionGeneration)&&(identical(other.queueHeld, _this.queueHeld) || other.queueHeld == _this.queueHeld));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesGatewaySessionDto;
  return Object.hash(runtimeType,_this.sessionId,_this.subscriptionId,_this.running,_this.executionGeneration,_this.queueHeld);
}

@override
String toString() {
  final _this = this as HermesGatewaySessionDto;
  return 'HermesGatewaySessionDto(sessionId: ${_this.sessionId}, subscriptionId: ${_this.subscriptionId}, running: ${_this.running}, executionGeneration: ${_this.executionGeneration}, queueHeld: ${_this.queueHeld})';
}


}

/// @nodoc
abstract mixin class $HermesGatewaySessionDtoCopyWith<$Res>  {
  factory $HermesGatewaySessionDtoCopyWith(HermesGatewaySessionDto value, $Res Function(HermesGatewaySessionDto) _then) = _$HermesGatewaySessionDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "session_id") String sessionId,@JsonKey(name: "subscription_id") String subscriptionId, bool running,@JsonKey(name: "execution_generation") int executionGeneration,@JsonKey(name: "queue_held") bool? queueHeld
});




}
/// @nodoc
class _$HermesGatewaySessionDtoCopyWithImpl<$Res>
    implements $HermesGatewaySessionDtoCopyWith<$Res> {
  _$HermesGatewaySessionDtoCopyWithImpl(this._self, this._then);

  final HermesGatewaySessionDto _self;
  final $Res Function(HermesGatewaySessionDto) _then;

/// Create a copy of HermesGatewaySessionDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? subscriptionId = null,Object? running = null,Object? executionGeneration = null,Object? queueHeld = freezed,}) {
  return _then(HermesGatewaySessionDto(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,subscriptionId: null == subscriptionId ? _self.subscriptionId : subscriptionId // ignore: cast_nullable_to_non_nullable
as String,running: null == running ? _self.running : running // ignore: cast_nullable_to_non_nullable
as bool,executionGeneration: null == executionGeneration ? _self.executionGeneration : executionGeneration // ignore: cast_nullable_to_non_nullable
as int,queueHeld: freezed == queueHeld ? _self.queueHeld : queueHeld // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesGatewaySessionDto implements HermesGatewaySessionDto {
  const _HermesGatewaySessionDto({@JsonKey(name: "session_id") required this.sessionId, @JsonKey(name: "subscription_id") required this.subscriptionId, required this.running, @JsonKey(name: "execution_generation") required this.executionGeneration, @JsonKey(name: "queue_held") required this.queueHeld});
  factory _HermesGatewaySessionDto.fromJson(Map<String, dynamic> json) => _$HermesGatewaySessionDtoFromJson(json);

@override@JsonKey(name: "session_id") final  String sessionId;
@override@JsonKey(name: "subscription_id") final  String subscriptionId;
@override final  bool running;
@override@JsonKey(name: "execution_generation") final  int executionGeneration;
/// Null on a gateway that predates `hold_queue`, which must not be sent it.
@override@JsonKey(name: "queue_held") final  bool? queueHeld;

/// Create a copy of HermesGatewaySessionDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesGatewaySessionDtoCopyWith<_HermesGatewaySessionDto> get copyWith => __$HermesGatewaySessionDtoCopyWithImpl<_HermesGatewaySessionDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesGatewaySessionDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesGatewaySessionDto&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.subscriptionId, subscriptionId) || other.subscriptionId == subscriptionId)&&(identical(other.running, running) || other.running == running)&&(identical(other.executionGeneration, executionGeneration) || other.executionGeneration == executionGeneration)&&(identical(other.queueHeld, queueHeld) || other.queueHeld == queueHeld));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,subscriptionId,running,executionGeneration,queueHeld);
}

@override
String toString() {
    return 'HermesGatewaySessionDto(sessionId: $sessionId, subscriptionId: $subscriptionId, running: $running, executionGeneration: $executionGeneration, queueHeld: $queueHeld)';
}


}

/// @nodoc
abstract mixin class _$HermesGatewaySessionDtoCopyWith<$Res> implements $HermesGatewaySessionDtoCopyWith<$Res> {
  factory _$HermesGatewaySessionDtoCopyWith(_HermesGatewaySessionDto value, $Res Function(_HermesGatewaySessionDto) _then) = __$HermesGatewaySessionDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "session_id") String sessionId,@JsonKey(name: "subscription_id") String subscriptionId, bool running,@JsonKey(name: "execution_generation") int executionGeneration,@JsonKey(name: "queue_held") bool? queueHeld
});




}
/// @nodoc
class __$HermesGatewaySessionDtoCopyWithImpl<$Res>
    implements _$HermesGatewaySessionDtoCopyWith<$Res> {
  __$HermesGatewaySessionDtoCopyWithImpl(this._self, this._then);

  final _HermesGatewaySessionDto _self;
  final $Res Function(_HermesGatewaySessionDto) _then;

/// Create a copy of HermesGatewaySessionDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? subscriptionId = null,Object? running = null,Object? executionGeneration = null,Object? queueHeld = freezed,}) {
  return _then(_HermesGatewaySessionDto(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,subscriptionId: null == subscriptionId ? _self.subscriptionId : subscriptionId // ignore: cast_nullable_to_non_nullable
as String,running: null == running ? _self.running : running // ignore: cast_nullable_to_non_nullable
as bool,executionGeneration: null == executionGeneration ? _self.executionGeneration : executionGeneration // ignore: cast_nullable_to_non_nullable
as int,queueHeld: freezed == queueHeld ? _self.queueHeld : queueHeld // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}


/// @nodoc
mixin _$HermesGatewayInterruptDto {

@JsonKey(name: "execution_state", unknownEnumValue: HermesExecutionState.unrecognized) HermesExecutionState get executionState;
/// Create a copy of HermesGatewayInterruptDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesGatewayInterruptDtoCopyWith<HermesGatewayInterruptDto> get copyWith => _$HermesGatewayInterruptDtoCopyWithImpl<HermesGatewayInterruptDto>(this as HermesGatewayInterruptDto, _$identity);

  /// Serializes this HermesGatewayInterruptDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesGatewayInterruptDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesGatewayInterruptDto&&(identical(other.executionState, _this.executionState) || other.executionState == _this.executionState));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesGatewayInterruptDto;
  return Object.hash(runtimeType,_this.executionState);
}

@override
String toString() {
  final _this = this as HermesGatewayInterruptDto;
  return 'HermesGatewayInterruptDto(executionState: ${_this.executionState})';
}


}

/// @nodoc
abstract mixin class $HermesGatewayInterruptDtoCopyWith<$Res>  {
  factory $HermesGatewayInterruptDtoCopyWith(HermesGatewayInterruptDto value, $Res Function(HermesGatewayInterruptDto) _then) = _$HermesGatewayInterruptDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "execution_state", unknownEnumValue: HermesExecutionState.unrecognized) HermesExecutionState executionState
});




}
/// @nodoc
class _$HermesGatewayInterruptDtoCopyWithImpl<$Res>
    implements $HermesGatewayInterruptDtoCopyWith<$Res> {
  _$HermesGatewayInterruptDtoCopyWithImpl(this._self, this._then);

  final HermesGatewayInterruptDto _self;
  final $Res Function(HermesGatewayInterruptDto) _then;

/// Create a copy of HermesGatewayInterruptDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? executionState = null,}) {
  return _then(HermesGatewayInterruptDto(
executionState: null == executionState ? _self.executionState : executionState // ignore: cast_nullable_to_non_nullable
as HermesExecutionState,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesGatewayInterruptDto implements HermesGatewayInterruptDto {
  const _HermesGatewayInterruptDto({@JsonKey(name: "execution_state", unknownEnumValue: HermesExecutionState.unrecognized) required this.executionState});
  factory _HermesGatewayInterruptDto.fromJson(Map<String, dynamic> json) => _$HermesGatewayInterruptDtoFromJson(json);

@override@JsonKey(name: "execution_state", unknownEnumValue: HermesExecutionState.unrecognized) final  HermesExecutionState executionState;

/// Create a copy of HermesGatewayInterruptDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesGatewayInterruptDtoCopyWith<_HermesGatewayInterruptDto> get copyWith => __$HermesGatewayInterruptDtoCopyWithImpl<_HermesGatewayInterruptDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesGatewayInterruptDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesGatewayInterruptDto&&(identical(other.executionState, executionState) || other.executionState == executionState));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,executionState);
}

@override
String toString() {
    return 'HermesGatewayInterruptDto(executionState: $executionState)';
}


}

/// @nodoc
abstract mixin class _$HermesGatewayInterruptDtoCopyWith<$Res> implements $HermesGatewayInterruptDtoCopyWith<$Res> {
  factory _$HermesGatewayInterruptDtoCopyWith(_HermesGatewayInterruptDto value, $Res Function(_HermesGatewayInterruptDto) _then) = __$HermesGatewayInterruptDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "execution_state", unknownEnumValue: HermesExecutionState.unrecognized) HermesExecutionState executionState
});




}
/// @nodoc
class __$HermesGatewayInterruptDtoCopyWithImpl<$Res>
    implements _$HermesGatewayInterruptDtoCopyWith<$Res> {
  __$HermesGatewayInterruptDtoCopyWithImpl(this._self, this._then);

  final _HermesGatewayInterruptDto _self;
  final $Res Function(_HermesGatewayInterruptDto) _then;

/// Create a copy of HermesGatewayInterruptDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? executionState = null,}) {
  return _then(_HermesGatewayInterruptDto(
executionState: null == executionState ? _self.executionState : executionState // ignore: cast_nullable_to_non_nullable
as HermesExecutionState,
  ));
}


}

// dart format on
