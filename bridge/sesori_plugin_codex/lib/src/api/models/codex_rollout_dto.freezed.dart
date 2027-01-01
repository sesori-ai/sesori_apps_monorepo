// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'codex_rollout_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CodexSessionIndexEntryDto {

 String? get id;@JsonKey(name: "thread_name") String? get threadName;@JsonKey(name: "updated_at") String? get updatedAt;
/// Create a copy of CodexSessionIndexEntryDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexSessionIndexEntryDtoCopyWith<CodexSessionIndexEntryDto> get copyWith => _$CodexSessionIndexEntryDtoCopyWithImpl<CodexSessionIndexEntryDto>(this as CodexSessionIndexEntryDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexSessionIndexEntryDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexSessionIndexEntryDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.threadName, _this.threadName) || other.threadName == _this.threadName)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexSessionIndexEntryDto;
  return Object.hash(runtimeType,_this.id,_this.threadName,_this.updatedAt);
}

@override
String toString() {
  final _this = this as CodexSessionIndexEntryDto;
  return 'CodexSessionIndexEntryDto(id: ${_this.id}, threadName: ${_this.threadName}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $CodexSessionIndexEntryDtoCopyWith<$Res>  {
  factory $CodexSessionIndexEntryDtoCopyWith(CodexSessionIndexEntryDto value, $Res Function(CodexSessionIndexEntryDto) _then) = _$CodexSessionIndexEntryDtoCopyWithImpl;
@useResult
$Res call({
 String? id,@JsonKey(name: "thread_name") String? threadName,@JsonKey(name: "updated_at") String? updatedAt
});




}
/// @nodoc
class _$CodexSessionIndexEntryDtoCopyWithImpl<$Res>
    implements $CodexSessionIndexEntryDtoCopyWith<$Res> {
  _$CodexSessionIndexEntryDtoCopyWithImpl(this._self, this._then);

  final CodexSessionIndexEntryDto _self;
  final $Res Function(CodexSessionIndexEntryDto) _then;

/// Create a copy of CodexSessionIndexEntryDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? threadName = freezed,Object? updatedAt = freezed,}) {
  return _then(CodexSessionIndexEntryDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,threadName: freezed == threadName ? _self.threadName : threadName // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexSessionIndexEntryDto implements CodexSessionIndexEntryDto {
  const _CodexSessionIndexEntryDto({required this.id, @JsonKey(name: "thread_name") required this.threadName, @JsonKey(name: "updated_at") required this.updatedAt});
  factory _CodexSessionIndexEntryDto.fromJson(Map<String, dynamic> json) => _$CodexSessionIndexEntryDtoFromJson(json);

@override final  String? id;
@override@JsonKey(name: "thread_name") final  String? threadName;
@override@JsonKey(name: "updated_at") final  String? updatedAt;

/// Create a copy of CodexSessionIndexEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexSessionIndexEntryDtoCopyWith<_CodexSessionIndexEntryDto> get copyWith => __$CodexSessionIndexEntryDtoCopyWithImpl<_CodexSessionIndexEntryDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexSessionIndexEntryDto&&(identical(other.id, id) || other.id == id)&&(identical(other.threadName, threadName) || other.threadName == threadName)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,threadName,updatedAt);
}

@override
String toString() {
    return 'CodexSessionIndexEntryDto(id: $id, threadName: $threadName, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$CodexSessionIndexEntryDtoCopyWith<$Res> implements $CodexSessionIndexEntryDtoCopyWith<$Res> {
  factory _$CodexSessionIndexEntryDtoCopyWith(_CodexSessionIndexEntryDto value, $Res Function(_CodexSessionIndexEntryDto) _then) = __$CodexSessionIndexEntryDtoCopyWithImpl;
@override @useResult
$Res call({
 String? id,@JsonKey(name: "thread_name") String? threadName,@JsonKey(name: "updated_at") String? updatedAt
});




}
/// @nodoc
class __$CodexSessionIndexEntryDtoCopyWithImpl<$Res>
    implements _$CodexSessionIndexEntryDtoCopyWith<$Res> {
  __$CodexSessionIndexEntryDtoCopyWithImpl(this._self, this._then);

  final _CodexSessionIndexEntryDto _self;
  final $Res Function(_CodexSessionIndexEntryDto) _then;

/// Create a copy of CodexSessionIndexEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? threadName = freezed,Object? updatedAt = freezed,}) {
  return _then(_CodexSessionIndexEntryDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,threadName: freezed == threadName ? _self.threadName : threadName // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

CodexRolloutLineDto _$CodexRolloutLineDtoFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'session_meta':
          return CodexRolloutSessionMetadataLineDto.fromJson(
            json
          );
                case 'turn_context':
          return CodexRolloutTurnContextLineDto.fromJson(
            json
          );
                case 'response_item':
          return CodexRolloutResponseItemLineDto.fromJson(
            json
          );
                case 'event_msg':
          return CodexRolloutEventMessageLineDto.fromJson(
            json
          );
                case 'inter_agent_communication_metadata':
          return CodexRolloutInterAgentCommunicationMetadataLineDto.fromJson(
            json
          );
                case 'compacted':
          return CodexRolloutCompactedLineDto.fromJson(
            json
          );
        
          default:
            return CodexRolloutUnknownLineDto.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$CodexRolloutLineDto {

 String? get timestamp;
/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutLineDtoCopyWith<CodexRolloutLineDto> get copyWith => _$CodexRolloutLineDtoCopyWithImpl<CodexRolloutLineDto>(this as CodexRolloutLineDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexRolloutLineDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutLineDto&&(identical(other.timestamp, _this.timestamp) || other.timestamp == _this.timestamp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexRolloutLineDto;
  return Object.hash(runtimeType,_this.timestamp);
}

@override
String toString() {
  final _this = this as CodexRolloutLineDto;
  return 'CodexRolloutLineDto(timestamp: ${_this.timestamp})';
}


}

/// @nodoc
abstract mixin class $CodexRolloutLineDtoCopyWith<$Res>  {
  factory $CodexRolloutLineDtoCopyWith(CodexRolloutLineDto value, $Res Function(CodexRolloutLineDto) _then) = _$CodexRolloutLineDtoCopyWithImpl;
@useResult
$Res call({
 String? timestamp
});




}
/// @nodoc
class _$CodexRolloutLineDtoCopyWithImpl<$Res>
    implements $CodexRolloutLineDtoCopyWith<$Res> {
  _$CodexRolloutLineDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutLineDto _self;
  final $Res Function(CodexRolloutLineDto) _then;

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? timestamp = freezed,}) {
  return _then(_self.copyWith(
timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutSessionMetadataLineDto implements CodexRolloutLineDto {
  const CodexRolloutSessionMetadataLineDto({required this.timestamp, required this.payload,  String? $type}): $type = $type ?? 'session_meta';
  factory CodexRolloutSessionMetadataLineDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutSessionMetadataLineDtoFromJson(json);

@override final  String? timestamp;
 final  CodexRolloutSessionMetadataPayloadDto payload;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutSessionMetadataLineDtoCopyWith<CodexRolloutSessionMetadataLineDto> get copyWith => _$CodexRolloutSessionMetadataLineDtoCopyWithImpl<CodexRolloutSessionMetadataLineDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutSessionMetadataLineDto&&(identical(other.timestamp, timestamp) || other.timestamp == timestamp)&&(identical(other.payload, payload) || other.payload == payload));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,timestamp,payload);
}

@override
String toString() {
    return 'CodexRolloutLineDto.sessionMetadata(timestamp: $timestamp, payload: $payload)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutSessionMetadataLineDtoCopyWith<$Res> implements $CodexRolloutLineDtoCopyWith<$Res> {
  factory $CodexRolloutSessionMetadataLineDtoCopyWith(CodexRolloutSessionMetadataLineDto value, $Res Function(CodexRolloutSessionMetadataLineDto) _then) = _$CodexRolloutSessionMetadataLineDtoCopyWithImpl;
@override @useResult
$Res call({
 String? timestamp, CodexRolloutSessionMetadataPayloadDto payload
});


$CodexRolloutSessionMetadataPayloadDtoCopyWith<$Res> get payload;

}
/// @nodoc
class _$CodexRolloutSessionMetadataLineDtoCopyWithImpl<$Res>
    implements $CodexRolloutSessionMetadataLineDtoCopyWith<$Res> {
  _$CodexRolloutSessionMetadataLineDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutSessionMetadataLineDto _self;
  final $Res Function(CodexRolloutSessionMetadataLineDto) _then;

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? timestamp = freezed,Object? payload = null,}) {
  return _then(CodexRolloutSessionMetadataLineDto(
timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as String?,payload: null == payload ? _self.payload : payload // ignore: cast_nullable_to_non_nullable
as CodexRolloutSessionMetadataPayloadDto,
  ));
}

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutSessionMetadataPayloadDtoCopyWith<$Res> get payload {
  
  return $CodexRolloutSessionMetadataPayloadDtoCopyWith<$Res>(_self.payload, (value) {
    return _then(_self.copyWith(payload: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutTurnContextLineDto implements CodexRolloutLineDto {
  const CodexRolloutTurnContextLineDto({required this.timestamp, required this.payload,  String? $type}): $type = $type ?? 'turn_context';
  factory CodexRolloutTurnContextLineDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutTurnContextLineDtoFromJson(json);

@override final  String? timestamp;
 final  CodexRolloutTurnContextPayloadDto payload;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutTurnContextLineDtoCopyWith<CodexRolloutTurnContextLineDto> get copyWith => _$CodexRolloutTurnContextLineDtoCopyWithImpl<CodexRolloutTurnContextLineDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutTurnContextLineDto&&(identical(other.timestamp, timestamp) || other.timestamp == timestamp)&&(identical(other.payload, payload) || other.payload == payload));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,timestamp,payload);
}

@override
String toString() {
    return 'CodexRolloutLineDto.turnContext(timestamp: $timestamp, payload: $payload)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutTurnContextLineDtoCopyWith<$Res> implements $CodexRolloutLineDtoCopyWith<$Res> {
  factory $CodexRolloutTurnContextLineDtoCopyWith(CodexRolloutTurnContextLineDto value, $Res Function(CodexRolloutTurnContextLineDto) _then) = _$CodexRolloutTurnContextLineDtoCopyWithImpl;
@override @useResult
$Res call({
 String? timestamp, CodexRolloutTurnContextPayloadDto payload
});


$CodexRolloutTurnContextPayloadDtoCopyWith<$Res> get payload;

}
/// @nodoc
class _$CodexRolloutTurnContextLineDtoCopyWithImpl<$Res>
    implements $CodexRolloutTurnContextLineDtoCopyWith<$Res> {
  _$CodexRolloutTurnContextLineDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutTurnContextLineDto _self;
  final $Res Function(CodexRolloutTurnContextLineDto) _then;

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? timestamp = freezed,Object? payload = null,}) {
  return _then(CodexRolloutTurnContextLineDto(
timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as String?,payload: null == payload ? _self.payload : payload // ignore: cast_nullable_to_non_nullable
as CodexRolloutTurnContextPayloadDto,
  ));
}

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutTurnContextPayloadDtoCopyWith<$Res> get payload {
  
  return $CodexRolloutTurnContextPayloadDtoCopyWith<$Res>(_self.payload, (value) {
    return _then(_self.copyWith(payload: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutResponseItemLineDto implements CodexRolloutLineDto {
  const CodexRolloutResponseItemLineDto({required this.timestamp, required this.payload,  String? $type}): $type = $type ?? 'response_item';
  factory CodexRolloutResponseItemLineDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutResponseItemLineDtoFromJson(json);

@override final  String? timestamp;
 final  CodexRolloutResponseItemDto payload;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutResponseItemLineDtoCopyWith<CodexRolloutResponseItemLineDto> get copyWith => _$CodexRolloutResponseItemLineDtoCopyWithImpl<CodexRolloutResponseItemLineDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutResponseItemLineDto&&(identical(other.timestamp, timestamp) || other.timestamp == timestamp)&&(identical(other.payload, payload) || other.payload == payload));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,timestamp,payload);
}

@override
String toString() {
    return 'CodexRolloutLineDto.responseItem(timestamp: $timestamp, payload: $payload)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutResponseItemLineDtoCopyWith<$Res> implements $CodexRolloutLineDtoCopyWith<$Res> {
  factory $CodexRolloutResponseItemLineDtoCopyWith(CodexRolloutResponseItemLineDto value, $Res Function(CodexRolloutResponseItemLineDto) _then) = _$CodexRolloutResponseItemLineDtoCopyWithImpl;
@override @useResult
$Res call({
 String? timestamp, CodexRolloutResponseItemDto payload
});


$CodexRolloutResponseItemDtoCopyWith<$Res> get payload;

}
/// @nodoc
class _$CodexRolloutResponseItemLineDtoCopyWithImpl<$Res>
    implements $CodexRolloutResponseItemLineDtoCopyWith<$Res> {
  _$CodexRolloutResponseItemLineDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutResponseItemLineDto _self;
  final $Res Function(CodexRolloutResponseItemLineDto) _then;

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? timestamp = freezed,Object? payload = null,}) {
  return _then(CodexRolloutResponseItemLineDto(
timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as String?,payload: null == payload ? _self.payload : payload // ignore: cast_nullable_to_non_nullable
as CodexRolloutResponseItemDto,
  ));
}

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutResponseItemDtoCopyWith<$Res> get payload {
  
  return $CodexRolloutResponseItemDtoCopyWith<$Res>(_self.payload, (value) {
    return _then(_self.copyWith(payload: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutEventMessageLineDto implements CodexRolloutLineDto {
  const CodexRolloutEventMessageLineDto({required this.timestamp, required this.payload,  String? $type}): $type = $type ?? 'event_msg';
  factory CodexRolloutEventMessageLineDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutEventMessageLineDtoFromJson(json);

@override final  String? timestamp;
 final  CodexRolloutEventDto payload;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutEventMessageLineDtoCopyWith<CodexRolloutEventMessageLineDto> get copyWith => _$CodexRolloutEventMessageLineDtoCopyWithImpl<CodexRolloutEventMessageLineDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutEventMessageLineDto&&(identical(other.timestamp, timestamp) || other.timestamp == timestamp)&&(identical(other.payload, payload) || other.payload == payload));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,timestamp,payload);
}

@override
String toString() {
    return 'CodexRolloutLineDto.eventMessage(timestamp: $timestamp, payload: $payload)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutEventMessageLineDtoCopyWith<$Res> implements $CodexRolloutLineDtoCopyWith<$Res> {
  factory $CodexRolloutEventMessageLineDtoCopyWith(CodexRolloutEventMessageLineDto value, $Res Function(CodexRolloutEventMessageLineDto) _then) = _$CodexRolloutEventMessageLineDtoCopyWithImpl;
@override @useResult
$Res call({
 String? timestamp, CodexRolloutEventDto payload
});


$CodexRolloutEventDtoCopyWith<$Res> get payload;

}
/// @nodoc
class _$CodexRolloutEventMessageLineDtoCopyWithImpl<$Res>
    implements $CodexRolloutEventMessageLineDtoCopyWith<$Res> {
  _$CodexRolloutEventMessageLineDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutEventMessageLineDto _self;
  final $Res Function(CodexRolloutEventMessageLineDto) _then;

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? timestamp = freezed,Object? payload = null,}) {
  return _then(CodexRolloutEventMessageLineDto(
timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as String?,payload: null == payload ? _self.payload : payload // ignore: cast_nullable_to_non_nullable
as CodexRolloutEventDto,
  ));
}

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutEventDtoCopyWith<$Res> get payload {
  
  return $CodexRolloutEventDtoCopyWith<$Res>(_self.payload, (value) {
    return _then(_self.copyWith(payload: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutInterAgentCommunicationMetadataLineDto implements CodexRolloutLineDto {
  const CodexRolloutInterAgentCommunicationMetadataLineDto({required this.timestamp, required this.payload,  String? $type}): $type = $type ?? 'inter_agent_communication_metadata';
  factory CodexRolloutInterAgentCommunicationMetadataLineDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutInterAgentCommunicationMetadataLineDtoFromJson(json);

@override final  String? timestamp;
 final  CodexRolloutInterAgentCommunicationMetadataDto payload;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutInterAgentCommunicationMetadataLineDtoCopyWith<CodexRolloutInterAgentCommunicationMetadataLineDto> get copyWith => _$CodexRolloutInterAgentCommunicationMetadataLineDtoCopyWithImpl<CodexRolloutInterAgentCommunicationMetadataLineDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutInterAgentCommunicationMetadataLineDto&&(identical(other.timestamp, timestamp) || other.timestamp == timestamp)&&(identical(other.payload, payload) || other.payload == payload));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,timestamp,payload);
}

@override
String toString() {
    return 'CodexRolloutLineDto.interAgentCommunicationMetadata(timestamp: $timestamp, payload: $payload)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutInterAgentCommunicationMetadataLineDtoCopyWith<$Res> implements $CodexRolloutLineDtoCopyWith<$Res> {
  factory $CodexRolloutInterAgentCommunicationMetadataLineDtoCopyWith(CodexRolloutInterAgentCommunicationMetadataLineDto value, $Res Function(CodexRolloutInterAgentCommunicationMetadataLineDto) _then) = _$CodexRolloutInterAgentCommunicationMetadataLineDtoCopyWithImpl;
@override @useResult
$Res call({
 String? timestamp, CodexRolloutInterAgentCommunicationMetadataDto payload
});


$CodexRolloutInterAgentCommunicationMetadataDtoCopyWith<$Res> get payload;

}
/// @nodoc
class _$CodexRolloutInterAgentCommunicationMetadataLineDtoCopyWithImpl<$Res>
    implements $CodexRolloutInterAgentCommunicationMetadataLineDtoCopyWith<$Res> {
  _$CodexRolloutInterAgentCommunicationMetadataLineDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutInterAgentCommunicationMetadataLineDto _self;
  final $Res Function(CodexRolloutInterAgentCommunicationMetadataLineDto) _then;

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? timestamp = freezed,Object? payload = null,}) {
  return _then(CodexRolloutInterAgentCommunicationMetadataLineDto(
timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as String?,payload: null == payload ? _self.payload : payload // ignore: cast_nullable_to_non_nullable
as CodexRolloutInterAgentCommunicationMetadataDto,
  ));
}

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutInterAgentCommunicationMetadataDtoCopyWith<$Res> get payload {
  
  return $CodexRolloutInterAgentCommunicationMetadataDtoCopyWith<$Res>(_self.payload, (value) {
    return _then(_self.copyWith(payload: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutCompactedLineDto implements CodexRolloutLineDto {
  const CodexRolloutCompactedLineDto({required this.timestamp, @JsonKey(name: "payload", fromJson: _compactedSummaryOrNull) required this.summary,  String? $type}): $type = $type ?? 'compacted';
  factory CodexRolloutCompactedLineDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutCompactedLineDtoFromJson(json);

@override final  String? timestamp;
/// `payload.message`: the continuation summary. Empty when the provider
/// compacted remotely and kept the summary encrypted.
@JsonKey(name: "payload", fromJson: _compactedSummaryOrNull) final  String? summary;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutCompactedLineDtoCopyWith<CodexRolloutCompactedLineDto> get copyWith => _$CodexRolloutCompactedLineDtoCopyWithImpl<CodexRolloutCompactedLineDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutCompactedLineDto&&(identical(other.timestamp, timestamp) || other.timestamp == timestamp)&&(identical(other.summary, summary) || other.summary == summary));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,timestamp,summary);
}

@override
String toString() {
    return 'CodexRolloutLineDto.compacted(timestamp: $timestamp, summary: $summary)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutCompactedLineDtoCopyWith<$Res> implements $CodexRolloutLineDtoCopyWith<$Res> {
  factory $CodexRolloutCompactedLineDtoCopyWith(CodexRolloutCompactedLineDto value, $Res Function(CodexRolloutCompactedLineDto) _then) = _$CodexRolloutCompactedLineDtoCopyWithImpl;
@override @useResult
$Res call({
 String? timestamp,@JsonKey(name: "payload", fromJson: _compactedSummaryOrNull) String? summary
});




}
/// @nodoc
class _$CodexRolloutCompactedLineDtoCopyWithImpl<$Res>
    implements $CodexRolloutCompactedLineDtoCopyWith<$Res> {
  _$CodexRolloutCompactedLineDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutCompactedLineDto _self;
  final $Res Function(CodexRolloutCompactedLineDto) _then;

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? timestamp = freezed,Object? summary = freezed,}) {
  return _then(CodexRolloutCompactedLineDto(
timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as String?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutUnknownLineDto implements CodexRolloutLineDto {
  const CodexRolloutUnknownLineDto({required this.timestamp,  String? $type}): $type = $type ?? 'unknown';
  factory CodexRolloutUnknownLineDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutUnknownLineDtoFromJson(json);

@override final  String? timestamp;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutUnknownLineDtoCopyWith<CodexRolloutUnknownLineDto> get copyWith => _$CodexRolloutUnknownLineDtoCopyWithImpl<CodexRolloutUnknownLineDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutUnknownLineDto&&(identical(other.timestamp, timestamp) || other.timestamp == timestamp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,timestamp);
}

@override
String toString() {
    return 'CodexRolloutLineDto.unknown(timestamp: $timestamp)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutUnknownLineDtoCopyWith<$Res> implements $CodexRolloutLineDtoCopyWith<$Res> {
  factory $CodexRolloutUnknownLineDtoCopyWith(CodexRolloutUnknownLineDto value, $Res Function(CodexRolloutUnknownLineDto) _then) = _$CodexRolloutUnknownLineDtoCopyWithImpl;
@override @useResult
$Res call({
 String? timestamp
});




}
/// @nodoc
class _$CodexRolloutUnknownLineDtoCopyWithImpl<$Res>
    implements $CodexRolloutUnknownLineDtoCopyWith<$Res> {
  _$CodexRolloutUnknownLineDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutUnknownLineDto _self;
  final $Res Function(CodexRolloutUnknownLineDto) _then;

/// Create a copy of CodexRolloutLineDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? timestamp = freezed,}) {
  return _then(CodexRolloutUnknownLineDto(
timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

CodexRolloutEventDto _$CodexRolloutEventDtoFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'user_message':
          return CodexRolloutUserMessageEventDto.fromJson(
            json
          );
                case 'item_completed':
          return CodexRolloutItemCompletedEventDto.fromJson(
            json
          );
                case 'image_generation_end':
          return CodexRolloutImageGenerationEndEventDto.fromJson(
            json
          );
                case 'task_started':
          return CodexRolloutTaskStartedEventDto.fromJson(
            json
          );
                case 'task_complete':
          return CodexRolloutTaskCompleteEventDto.fromJson(
            json
          );
                case 'turn_aborted':
          return CodexRolloutTurnAbortedEventDto.fromJson(
            json
          );
                case 'thread_rolled_back':
          return CodexRolloutThreadRolledBackEventDto.fromJson(
            json
          );
        
          default:
            return CodexRolloutUnknownEventDto.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$CodexRolloutEventDto {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutEventDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexRolloutEventDto()';
}


}

/// @nodoc
class $CodexRolloutEventDtoCopyWith<$Res>  {
$CodexRolloutEventDtoCopyWith(CodexRolloutEventDto _, $Res Function(CodexRolloutEventDto) __);
}



/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutUserMessageEventDto implements CodexRolloutEventDto {
  const CodexRolloutUserMessageEventDto({required this.message,  String? $type}): $type = $type ?? 'user_message';
  factory CodexRolloutUserMessageEventDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutUserMessageEventDtoFromJson(json);

 final  String message;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutUserMessageEventDtoCopyWith<CodexRolloutUserMessageEventDto> get copyWith => _$CodexRolloutUserMessageEventDtoCopyWithImpl<CodexRolloutUserMessageEventDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutUserMessageEventDto&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,message);
}

@override
String toString() {
    return 'CodexRolloutEventDto.userMessage(message: $message)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutUserMessageEventDtoCopyWith<$Res> implements $CodexRolloutEventDtoCopyWith<$Res> {
  factory $CodexRolloutUserMessageEventDtoCopyWith(CodexRolloutUserMessageEventDto value, $Res Function(CodexRolloutUserMessageEventDto) _then) = _$CodexRolloutUserMessageEventDtoCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class _$CodexRolloutUserMessageEventDtoCopyWithImpl<$Res>
    implements $CodexRolloutUserMessageEventDtoCopyWith<$Res> {
  _$CodexRolloutUserMessageEventDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutUserMessageEventDto _self;
  final $Res Function(CodexRolloutUserMessageEventDto) _then;

/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(CodexRolloutUserMessageEventDto(
message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutItemCompletedEventDto implements CodexRolloutEventDto {
  const CodexRolloutItemCompletedEventDto({@JsonKey(name: "thread_id") required this.threadId, @JsonKey(name: "turn_id") required this.turnId, required this.item, @JsonKey(name: "started_at_ms") required this.startedAtMs, @JsonKey(name: "completed_at_ms") required this.completedAtMs,  String? $type}): $type = $type ?? 'item_completed';
  factory CodexRolloutItemCompletedEventDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutItemCompletedEventDtoFromJson(json);

@JsonKey(name: "thread_id") final  String threadId;
@JsonKey(name: "turn_id") final  String turnId;
 final  CodexRolloutCompletedItemDto item;
@JsonKey(name: "started_at_ms") final  int? startedAtMs;
@JsonKey(name: "completed_at_ms") final  int? completedAtMs;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutItemCompletedEventDtoCopyWith<CodexRolloutItemCompletedEventDto> get copyWith => _$CodexRolloutItemCompletedEventDtoCopyWithImpl<CodexRolloutItemCompletedEventDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutItemCompletedEventDto&&(identical(other.threadId, threadId) || other.threadId == threadId)&&(identical(other.turnId, turnId) || other.turnId == turnId)&&(identical(other.item, item) || other.item == item)&&(identical(other.startedAtMs, startedAtMs) || other.startedAtMs == startedAtMs)&&(identical(other.completedAtMs, completedAtMs) || other.completedAtMs == completedAtMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,threadId,turnId,item,startedAtMs,completedAtMs);
}

@override
String toString() {
    return 'CodexRolloutEventDto.itemCompleted(threadId: $threadId, turnId: $turnId, item: $item, startedAtMs: $startedAtMs, completedAtMs: $completedAtMs)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutItemCompletedEventDtoCopyWith<$Res> implements $CodexRolloutEventDtoCopyWith<$Res> {
  factory $CodexRolloutItemCompletedEventDtoCopyWith(CodexRolloutItemCompletedEventDto value, $Res Function(CodexRolloutItemCompletedEventDto) _then) = _$CodexRolloutItemCompletedEventDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "thread_id") String threadId,@JsonKey(name: "turn_id") String turnId, CodexRolloutCompletedItemDto item,@JsonKey(name: "started_at_ms") int? startedAtMs,@JsonKey(name: "completed_at_ms") int? completedAtMs
});


$CodexRolloutCompletedItemDtoCopyWith<$Res> get item;

}
/// @nodoc
class _$CodexRolloutItemCompletedEventDtoCopyWithImpl<$Res>
    implements $CodexRolloutItemCompletedEventDtoCopyWith<$Res> {
  _$CodexRolloutItemCompletedEventDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutItemCompletedEventDto _self;
  final $Res Function(CodexRolloutItemCompletedEventDto) _then;

/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? threadId = null,Object? turnId = null,Object? item = null,Object? startedAtMs = freezed,Object? completedAtMs = freezed,}) {
  return _then(CodexRolloutItemCompletedEventDto(
threadId: null == threadId ? _self.threadId : threadId // ignore: cast_nullable_to_non_nullable
as String,turnId: null == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String,item: null == item ? _self.item : item // ignore: cast_nullable_to_non_nullable
as CodexRolloutCompletedItemDto,startedAtMs: freezed == startedAtMs ? _self.startedAtMs : startedAtMs // ignore: cast_nullable_to_non_nullable
as int?,completedAtMs: freezed == completedAtMs ? _self.completedAtMs : completedAtMs // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutCompletedItemDtoCopyWith<$Res> get item {
  
  return $CodexRolloutCompletedItemDtoCopyWith<$Res>(_self.item, (value) {
    return _then(_self.copyWith(item: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutImageGenerationEndEventDto implements CodexRolloutEventDto {
  const CodexRolloutImageGenerationEndEventDto({@JsonKey(name: "call_id") required this.callId, @JsonKey(unknownEnumValue: CodexRolloutImageGenerationStatus.unknown) required this.status, required this.result, @JsonKey(name: "saved_path") required this.savedPath,  String? $type}): $type = $type ?? 'image_generation_end';
  factory CodexRolloutImageGenerationEndEventDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutImageGenerationEndEventDtoFromJson(json);

@JsonKey(name: "call_id") final  String callId;
@JsonKey(unknownEnumValue: CodexRolloutImageGenerationStatus.unknown) final  CodexRolloutImageGenerationStatus status;
 final  String result;
@JsonKey(name: "saved_path") final  String? savedPath;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutImageGenerationEndEventDtoCopyWith<CodexRolloutImageGenerationEndEventDto> get copyWith => _$CodexRolloutImageGenerationEndEventDtoCopyWithImpl<CodexRolloutImageGenerationEndEventDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutImageGenerationEndEventDto&&(identical(other.callId, callId) || other.callId == callId)&&(identical(other.status, status) || other.status == status)&&(identical(other.result, result) || other.result == result)&&(identical(other.savedPath, savedPath) || other.savedPath == savedPath));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,callId,status,result,savedPath);
}

@override
String toString() {
    return 'CodexRolloutEventDto.imageGenerationEnd(callId: $callId, status: $status, result: $result, savedPath: $savedPath)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutImageGenerationEndEventDtoCopyWith<$Res> implements $CodexRolloutEventDtoCopyWith<$Res> {
  factory $CodexRolloutImageGenerationEndEventDtoCopyWith(CodexRolloutImageGenerationEndEventDto value, $Res Function(CodexRolloutImageGenerationEndEventDto) _then) = _$CodexRolloutImageGenerationEndEventDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "call_id") String callId,@JsonKey(unknownEnumValue: CodexRolloutImageGenerationStatus.unknown) CodexRolloutImageGenerationStatus status, String result,@JsonKey(name: "saved_path") String? savedPath
});




}
/// @nodoc
class _$CodexRolloutImageGenerationEndEventDtoCopyWithImpl<$Res>
    implements $CodexRolloutImageGenerationEndEventDtoCopyWith<$Res> {
  _$CodexRolloutImageGenerationEndEventDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutImageGenerationEndEventDto _self;
  final $Res Function(CodexRolloutImageGenerationEndEventDto) _then;

/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? callId = null,Object? status = null,Object? result = null,Object? savedPath = freezed,}) {
  return _then(CodexRolloutImageGenerationEndEventDto(
callId: null == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CodexRolloutImageGenerationStatus,result: null == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as String,savedPath: freezed == savedPath ? _self.savedPath : savedPath // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutTaskStartedEventDto implements CodexRolloutEventDto {
  const CodexRolloutTaskStartedEventDto({@JsonKey(name: "turn_id") required this.turnId,  String? $type}): $type = $type ?? 'task_started';
  factory CodexRolloutTaskStartedEventDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutTaskStartedEventDtoFromJson(json);

@JsonKey(name: "turn_id") final  String turnId;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutTaskStartedEventDtoCopyWith<CodexRolloutTaskStartedEventDto> get copyWith => _$CodexRolloutTaskStartedEventDtoCopyWithImpl<CodexRolloutTaskStartedEventDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutTaskStartedEventDto&&(identical(other.turnId, turnId) || other.turnId == turnId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,turnId);
}

@override
String toString() {
    return 'CodexRolloutEventDto.taskStarted(turnId: $turnId)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutTaskStartedEventDtoCopyWith<$Res> implements $CodexRolloutEventDtoCopyWith<$Res> {
  factory $CodexRolloutTaskStartedEventDtoCopyWith(CodexRolloutTaskStartedEventDto value, $Res Function(CodexRolloutTaskStartedEventDto) _then) = _$CodexRolloutTaskStartedEventDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "turn_id") String turnId
});




}
/// @nodoc
class _$CodexRolloutTaskStartedEventDtoCopyWithImpl<$Res>
    implements $CodexRolloutTaskStartedEventDtoCopyWith<$Res> {
  _$CodexRolloutTaskStartedEventDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutTaskStartedEventDto _self;
  final $Res Function(CodexRolloutTaskStartedEventDto) _then;

/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? turnId = null,}) {
  return _then(CodexRolloutTaskStartedEventDto(
turnId: null == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutTaskCompleteEventDto implements CodexRolloutEventDto {
  const CodexRolloutTaskCompleteEventDto({@JsonKey(name: "turn_id") required this.turnId, required this.error,  String? $type}): $type = $type ?? 'task_complete';
  factory CodexRolloutTaskCompleteEventDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutTaskCompleteEventDtoFromJson(json);

@JsonKey(name: "turn_id") final  String turnId;
 final  CodexRolloutErrorDto? error;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutTaskCompleteEventDtoCopyWith<CodexRolloutTaskCompleteEventDto> get copyWith => _$CodexRolloutTaskCompleteEventDtoCopyWithImpl<CodexRolloutTaskCompleteEventDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutTaskCompleteEventDto&&(identical(other.turnId, turnId) || other.turnId == turnId)&&(identical(other.error, error) || other.error == error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,turnId,error);
}

@override
String toString() {
    return 'CodexRolloutEventDto.taskComplete(turnId: $turnId, error: $error)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutTaskCompleteEventDtoCopyWith<$Res> implements $CodexRolloutEventDtoCopyWith<$Res> {
  factory $CodexRolloutTaskCompleteEventDtoCopyWith(CodexRolloutTaskCompleteEventDto value, $Res Function(CodexRolloutTaskCompleteEventDto) _then) = _$CodexRolloutTaskCompleteEventDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "turn_id") String turnId, CodexRolloutErrorDto? error
});


$CodexRolloutErrorDtoCopyWith<$Res>? get error;

}
/// @nodoc
class _$CodexRolloutTaskCompleteEventDtoCopyWithImpl<$Res>
    implements $CodexRolloutTaskCompleteEventDtoCopyWith<$Res> {
  _$CodexRolloutTaskCompleteEventDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutTaskCompleteEventDto _self;
  final $Res Function(CodexRolloutTaskCompleteEventDto) _then;

/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? turnId = null,Object? error = freezed,}) {
  return _then(CodexRolloutTaskCompleteEventDto(
turnId: null == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as CodexRolloutErrorDto?,
  ));
}

/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutErrorDtoCopyWith<$Res>? get error {
    if (_self.error == null) {
    return null;
  }

  return $CodexRolloutErrorDtoCopyWith<$Res>(_self.error!, (value) {
    return _then(_self.copyWith(error: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutTurnAbortedEventDto implements CodexRolloutEventDto {
  const CodexRolloutTurnAbortedEventDto({@JsonKey(name: "turn_id") required this.turnId, @JsonKey(unknownEnumValue: CodexRolloutTurnAbortReason.unknown) required this.reason, required this.error,  String? $type}): $type = $type ?? 'turn_aborted';
  factory CodexRolloutTurnAbortedEventDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutTurnAbortedEventDtoFromJson(json);

@JsonKey(name: "turn_id") final  String? turnId;
@JsonKey(unknownEnumValue: CodexRolloutTurnAbortReason.unknown) final  CodexRolloutTurnAbortReason? reason;
/// Why Codex itself interrupted the turn; null when it was asked to.
 final  CodexRolloutErrorDto? error;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutTurnAbortedEventDtoCopyWith<CodexRolloutTurnAbortedEventDto> get copyWith => _$CodexRolloutTurnAbortedEventDtoCopyWithImpl<CodexRolloutTurnAbortedEventDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutTurnAbortedEventDto&&(identical(other.turnId, turnId) || other.turnId == turnId)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.error, error) || other.error == error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,turnId,reason,error);
}

@override
String toString() {
    return 'CodexRolloutEventDto.turnAborted(turnId: $turnId, reason: $reason, error: $error)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutTurnAbortedEventDtoCopyWith<$Res> implements $CodexRolloutEventDtoCopyWith<$Res> {
  factory $CodexRolloutTurnAbortedEventDtoCopyWith(CodexRolloutTurnAbortedEventDto value, $Res Function(CodexRolloutTurnAbortedEventDto) _then) = _$CodexRolloutTurnAbortedEventDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "turn_id") String? turnId,@JsonKey(unknownEnumValue: CodexRolloutTurnAbortReason.unknown) CodexRolloutTurnAbortReason? reason, CodexRolloutErrorDto? error
});


$CodexRolloutErrorDtoCopyWith<$Res>? get error;

}
/// @nodoc
class _$CodexRolloutTurnAbortedEventDtoCopyWithImpl<$Res>
    implements $CodexRolloutTurnAbortedEventDtoCopyWith<$Res> {
  _$CodexRolloutTurnAbortedEventDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutTurnAbortedEventDto _self;
  final $Res Function(CodexRolloutTurnAbortedEventDto) _then;

/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? turnId = freezed,Object? reason = freezed,Object? error = freezed,}) {
  return _then(CodexRolloutTurnAbortedEventDto(
turnId: freezed == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String?,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as CodexRolloutTurnAbortReason?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as CodexRolloutErrorDto?,
  ));
}

/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutErrorDtoCopyWith<$Res>? get error {
    if (_self.error == null) {
    return null;
  }

  return $CodexRolloutErrorDtoCopyWith<$Res>(_self.error!, (value) {
    return _then(_self.copyWith(error: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutThreadRolledBackEventDto implements CodexRolloutEventDto {
  const CodexRolloutThreadRolledBackEventDto({@JsonKey(name: "num_turns") required this.numTurns,  String? $type}): $type = $type ?? 'thread_rolled_back';
  factory CodexRolloutThreadRolledBackEventDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutThreadRolledBackEventDtoFromJson(json);

@JsonKey(name: "num_turns") final  int numTurns;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutThreadRolledBackEventDtoCopyWith<CodexRolloutThreadRolledBackEventDto> get copyWith => _$CodexRolloutThreadRolledBackEventDtoCopyWithImpl<CodexRolloutThreadRolledBackEventDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutThreadRolledBackEventDto&&(identical(other.numTurns, numTurns) || other.numTurns == numTurns));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,numTurns);
}

@override
String toString() {
    return 'CodexRolloutEventDto.threadRolledBack(numTurns: $numTurns)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutThreadRolledBackEventDtoCopyWith<$Res> implements $CodexRolloutEventDtoCopyWith<$Res> {
  factory $CodexRolloutThreadRolledBackEventDtoCopyWith(CodexRolloutThreadRolledBackEventDto value, $Res Function(CodexRolloutThreadRolledBackEventDto) _then) = _$CodexRolloutThreadRolledBackEventDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "num_turns") int numTurns
});




}
/// @nodoc
class _$CodexRolloutThreadRolledBackEventDtoCopyWithImpl<$Res>
    implements $CodexRolloutThreadRolledBackEventDtoCopyWith<$Res> {
  _$CodexRolloutThreadRolledBackEventDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutThreadRolledBackEventDto _self;
  final $Res Function(CodexRolloutThreadRolledBackEventDto) _then;

/// Create a copy of CodexRolloutEventDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? numTurns = null,}) {
  return _then(CodexRolloutThreadRolledBackEventDto(
numTurns: null == numTurns ? _self.numTurns : numTurns // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutUnknownEventDto implements CodexRolloutEventDto {
  const CodexRolloutUnknownEventDto({ String? $type}): $type = $type ?? 'unknown';
  factory CodexRolloutUnknownEventDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutUnknownEventDtoFromJson(json);



@JsonKey(name: 'type')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutUnknownEventDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexRolloutEventDto.unknown()';
}


}





/// @nodoc
mixin _$CodexRolloutInterAgentCommunicationMetadataDto {

@JsonKey(name: "trigger_turn") bool get triggerTurn;
/// Create a copy of CodexRolloutInterAgentCommunicationMetadataDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutInterAgentCommunicationMetadataDtoCopyWith<CodexRolloutInterAgentCommunicationMetadataDto> get copyWith => _$CodexRolloutInterAgentCommunicationMetadataDtoCopyWithImpl<CodexRolloutInterAgentCommunicationMetadataDto>(this as CodexRolloutInterAgentCommunicationMetadataDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexRolloutInterAgentCommunicationMetadataDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutInterAgentCommunicationMetadataDto&&(identical(other.triggerTurn, _this.triggerTurn) || other.triggerTurn == _this.triggerTurn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexRolloutInterAgentCommunicationMetadataDto;
  return Object.hash(runtimeType,_this.triggerTurn);
}

@override
String toString() {
  final _this = this as CodexRolloutInterAgentCommunicationMetadataDto;
  return 'CodexRolloutInterAgentCommunicationMetadataDto(triggerTurn: ${_this.triggerTurn})';
}


}

/// @nodoc
abstract mixin class $CodexRolloutInterAgentCommunicationMetadataDtoCopyWith<$Res>  {
  factory $CodexRolloutInterAgentCommunicationMetadataDtoCopyWith(CodexRolloutInterAgentCommunicationMetadataDto value, $Res Function(CodexRolloutInterAgentCommunicationMetadataDto) _then) = _$CodexRolloutInterAgentCommunicationMetadataDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "trigger_turn") bool triggerTurn
});




}
/// @nodoc
class _$CodexRolloutInterAgentCommunicationMetadataDtoCopyWithImpl<$Res>
    implements $CodexRolloutInterAgentCommunicationMetadataDtoCopyWith<$Res> {
  _$CodexRolloutInterAgentCommunicationMetadataDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutInterAgentCommunicationMetadataDto _self;
  final $Res Function(CodexRolloutInterAgentCommunicationMetadataDto) _then;

/// Create a copy of CodexRolloutInterAgentCommunicationMetadataDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? triggerTurn = null,}) {
  return _then(CodexRolloutInterAgentCommunicationMetadataDto(
triggerTurn: null == triggerTurn ? _self.triggerTurn : triggerTurn // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexRolloutInterAgentCommunicationMetadataDto implements CodexRolloutInterAgentCommunicationMetadataDto {
  const _CodexRolloutInterAgentCommunicationMetadataDto({@JsonKey(name: "trigger_turn") required this.triggerTurn});
  factory _CodexRolloutInterAgentCommunicationMetadataDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutInterAgentCommunicationMetadataDtoFromJson(json);

@override@JsonKey(name: "trigger_turn") final  bool triggerTurn;

/// Create a copy of CodexRolloutInterAgentCommunicationMetadataDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexRolloutInterAgentCommunicationMetadataDtoCopyWith<_CodexRolloutInterAgentCommunicationMetadataDto> get copyWith => __$CodexRolloutInterAgentCommunicationMetadataDtoCopyWithImpl<_CodexRolloutInterAgentCommunicationMetadataDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexRolloutInterAgentCommunicationMetadataDto&&(identical(other.triggerTurn, triggerTurn) || other.triggerTurn == triggerTurn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,triggerTurn);
}

@override
String toString() {
    return 'CodexRolloutInterAgentCommunicationMetadataDto(triggerTurn: $triggerTurn)';
}


}

/// @nodoc
abstract mixin class _$CodexRolloutInterAgentCommunicationMetadataDtoCopyWith<$Res> implements $CodexRolloutInterAgentCommunicationMetadataDtoCopyWith<$Res> {
  factory _$CodexRolloutInterAgentCommunicationMetadataDtoCopyWith(_CodexRolloutInterAgentCommunicationMetadataDto value, $Res Function(_CodexRolloutInterAgentCommunicationMetadataDto) _then) = __$CodexRolloutInterAgentCommunicationMetadataDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "trigger_turn") bool triggerTurn
});




}
/// @nodoc
class __$CodexRolloutInterAgentCommunicationMetadataDtoCopyWithImpl<$Res>
    implements _$CodexRolloutInterAgentCommunicationMetadataDtoCopyWith<$Res> {
  __$CodexRolloutInterAgentCommunicationMetadataDtoCopyWithImpl(this._self, this._then);

  final _CodexRolloutInterAgentCommunicationMetadataDto _self;
  final $Res Function(_CodexRolloutInterAgentCommunicationMetadataDto) _then;

/// Create a copy of CodexRolloutInterAgentCommunicationMetadataDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? triggerTurn = null,}) {
  return _then(_CodexRolloutInterAgentCommunicationMetadataDto(
triggerTurn: null == triggerTurn ? _self.triggerTurn : triggerTurn // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

CodexRolloutCompletedItemDto _$CodexRolloutCompletedItemDtoFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'SubAgentActivity':
          return CodexRolloutCompletedSubAgentActivityDto.fromJson(
            json
          );
                case 'CollabAgentToolCall':
          return CodexRolloutCompletedCollabAgentToolCallDto.fromJson(
            json
          );
                case 'ContextCompaction':
          return CodexRolloutCompletedContextCompactionDto.fromJson(
            json
          );
                case 'UserMessage':
          return CodexRolloutCompletedUserMessageDto.fromJson(
            json
          );
                case 'McpToolCall':
          return CodexRolloutCompletedMcpToolCallDto.fromJson(
            json
          );
                case 'CommandExecution':
          return CodexRolloutCompletedCommandExecutionDto.fromJson(
            json
          );
        
          default:
            return CodexRolloutUnknownCompletedItemDto.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$CodexRolloutCompletedItemDto {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutCompletedItemDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexRolloutCompletedItemDto()';
}


}

/// @nodoc
class $CodexRolloutCompletedItemDtoCopyWith<$Res>  {
$CodexRolloutCompletedItemDtoCopyWith(CodexRolloutCompletedItemDto _, $Res Function(CodexRolloutCompletedItemDto) __);
}



/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutCompletedSubAgentActivityDto implements CodexRolloutCompletedItemDto {
  const CodexRolloutCompletedSubAgentActivityDto({required this.id, @JsonKey(unknownEnumValue: CodexSubAgentActivityKind.unknown) required this.kind, @JsonKey(name: "agent_thread_id") required this.agentThreadId,  String? $type}): $type = $type ?? 'SubAgentActivity';
  factory CodexRolloutCompletedSubAgentActivityDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutCompletedSubAgentActivityDtoFromJson(json);

 final  String id;
@JsonKey(unknownEnumValue: CodexSubAgentActivityKind.unknown) final  CodexSubAgentActivityKind kind;
@JsonKey(name: "agent_thread_id") final  String agentThreadId;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutCompletedItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutCompletedSubAgentActivityDtoCopyWith<CodexRolloutCompletedSubAgentActivityDto> get copyWith => _$CodexRolloutCompletedSubAgentActivityDtoCopyWithImpl<CodexRolloutCompletedSubAgentActivityDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutCompletedSubAgentActivityDto&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.agentThreadId, agentThreadId) || other.agentThreadId == agentThreadId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,kind,agentThreadId);
}

@override
String toString() {
    return 'CodexRolloutCompletedItemDto.subAgentActivity(id: $id, kind: $kind, agentThreadId: $agentThreadId)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutCompletedSubAgentActivityDtoCopyWith<$Res> implements $CodexRolloutCompletedItemDtoCopyWith<$Res> {
  factory $CodexRolloutCompletedSubAgentActivityDtoCopyWith(CodexRolloutCompletedSubAgentActivityDto value, $Res Function(CodexRolloutCompletedSubAgentActivityDto) _then) = _$CodexRolloutCompletedSubAgentActivityDtoCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(unknownEnumValue: CodexSubAgentActivityKind.unknown) CodexSubAgentActivityKind kind,@JsonKey(name: "agent_thread_id") String agentThreadId
});




}
/// @nodoc
class _$CodexRolloutCompletedSubAgentActivityDtoCopyWithImpl<$Res>
    implements $CodexRolloutCompletedSubAgentActivityDtoCopyWith<$Res> {
  _$CodexRolloutCompletedSubAgentActivityDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutCompletedSubAgentActivityDto _self;
  final $Res Function(CodexRolloutCompletedSubAgentActivityDto) _then;

/// Create a copy of CodexRolloutCompletedItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? kind = null,Object? agentThreadId = null,}) {
  return _then(CodexRolloutCompletedSubAgentActivityDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as CodexSubAgentActivityKind,agentThreadId: null == agentThreadId ? _self.agentThreadId : agentThreadId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutCompletedCollabAgentToolCallDto implements CodexRolloutCompletedItemDto {
  const CodexRolloutCompletedCollabAgentToolCallDto({required this.id, required this.tool, @JsonKey(name: "receiver_thread_ids")  List<String> receiverThreadIds = const <String>[],  String? $type}): _receiverThreadIds = receiverThreadIds,$type = $type ?? 'CollabAgentToolCall';
  factory CodexRolloutCompletedCollabAgentToolCallDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutCompletedCollabAgentToolCallDtoFromJson(json);

 final  String id;
 final  String tool;
 final  List<String> _receiverThreadIds;
@JsonKey(name: "receiver_thread_ids") List<String> get receiverThreadIds {
  if (_receiverThreadIds is EqualUnmodifiableListView) return _receiverThreadIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_receiverThreadIds);
}


@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutCompletedItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutCompletedCollabAgentToolCallDtoCopyWith<CodexRolloutCompletedCollabAgentToolCallDto> get copyWith => _$CodexRolloutCompletedCollabAgentToolCallDtoCopyWithImpl<CodexRolloutCompletedCollabAgentToolCallDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutCompletedCollabAgentToolCallDto&&(identical(other.id, id) || other.id == id)&&(identical(other.tool, tool) || other.tool == tool)&&const DeepCollectionEquality().equals(other.receiverThreadIds, _receiverThreadIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,tool,const DeepCollectionEquality().hash(_receiverThreadIds));
}

@override
String toString() {
    return 'CodexRolloutCompletedItemDto.collabAgentToolCall(id: $id, tool: $tool, receiverThreadIds: $receiverThreadIds)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutCompletedCollabAgentToolCallDtoCopyWith<$Res> implements $CodexRolloutCompletedItemDtoCopyWith<$Res> {
  factory $CodexRolloutCompletedCollabAgentToolCallDtoCopyWith(CodexRolloutCompletedCollabAgentToolCallDto value, $Res Function(CodexRolloutCompletedCollabAgentToolCallDto) _then) = _$CodexRolloutCompletedCollabAgentToolCallDtoCopyWithImpl;
@useResult
$Res call({
 String id, String tool,@JsonKey(name: "receiver_thread_ids") List<String> receiverThreadIds
});




}
/// @nodoc
class _$CodexRolloutCompletedCollabAgentToolCallDtoCopyWithImpl<$Res>
    implements $CodexRolloutCompletedCollabAgentToolCallDtoCopyWith<$Res> {
  _$CodexRolloutCompletedCollabAgentToolCallDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutCompletedCollabAgentToolCallDto _self;
  final $Res Function(CodexRolloutCompletedCollabAgentToolCallDto) _then;

/// Create a copy of CodexRolloutCompletedItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? tool = null,Object? receiverThreadIds = null,}) {
  return _then(CodexRolloutCompletedCollabAgentToolCallDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,tool: null == tool ? _self.tool : tool // ignore: cast_nullable_to_non_nullable
as String,receiverThreadIds: null == receiverThreadIds ? _self._receiverThreadIds : receiverThreadIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutCompletedContextCompactionDto implements CodexRolloutCompletedItemDto {
  const CodexRolloutCompletedContextCompactionDto({required this.id,  String? $type}): $type = $type ?? 'ContextCompaction';
  factory CodexRolloutCompletedContextCompactionDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutCompletedContextCompactionDtoFromJson(json);

 final  String id;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutCompletedItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutCompletedContextCompactionDtoCopyWith<CodexRolloutCompletedContextCompactionDto> get copyWith => _$CodexRolloutCompletedContextCompactionDtoCopyWithImpl<CodexRolloutCompletedContextCompactionDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutCompletedContextCompactionDto&&(identical(other.id, id) || other.id == id));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id);
}

@override
String toString() {
    return 'CodexRolloutCompletedItemDto.contextCompaction(id: $id)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutCompletedContextCompactionDtoCopyWith<$Res> implements $CodexRolloutCompletedItemDtoCopyWith<$Res> {
  factory $CodexRolloutCompletedContextCompactionDtoCopyWith(CodexRolloutCompletedContextCompactionDto value, $Res Function(CodexRolloutCompletedContextCompactionDto) _then) = _$CodexRolloutCompletedContextCompactionDtoCopyWithImpl;
@useResult
$Res call({
 String id
});




}
/// @nodoc
class _$CodexRolloutCompletedContextCompactionDtoCopyWithImpl<$Res>
    implements $CodexRolloutCompletedContextCompactionDtoCopyWith<$Res> {
  _$CodexRolloutCompletedContextCompactionDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutCompletedContextCompactionDto _self;
  final $Res Function(CodexRolloutCompletedContextCompactionDto) _then;

/// Create a copy of CodexRolloutCompletedItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,}) {
  return _then(CodexRolloutCompletedContextCompactionDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutCompletedUserMessageDto implements CodexRolloutCompletedItemDto {
  const CodexRolloutCompletedUserMessageDto({required this.id,  List<CodexUserInputDto> content = const <CodexUserInputDto>[],  String? $type}): _content = content,$type = $type ?? 'UserMessage';
  factory CodexRolloutCompletedUserMessageDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutCompletedUserMessageDtoFromJson(json);

 final  String id;
 final  List<CodexUserInputDto> _content;
@JsonKey() List<CodexUserInputDto> get content {
  if (_content is EqualUnmodifiableListView) return _content;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_content);
}


@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutCompletedItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutCompletedUserMessageDtoCopyWith<CodexRolloutCompletedUserMessageDto> get copyWith => _$CodexRolloutCompletedUserMessageDtoCopyWithImpl<CodexRolloutCompletedUserMessageDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutCompletedUserMessageDto&&(identical(other.id, id) || other.id == id)&&const DeepCollectionEquality().equals(other.content, _content));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,const DeepCollectionEquality().hash(_content));
}

@override
String toString() {
    return 'CodexRolloutCompletedItemDto.userMessage(id: $id, content: $content)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutCompletedUserMessageDtoCopyWith<$Res> implements $CodexRolloutCompletedItemDtoCopyWith<$Res> {
  factory $CodexRolloutCompletedUserMessageDtoCopyWith(CodexRolloutCompletedUserMessageDto value, $Res Function(CodexRolloutCompletedUserMessageDto) _then) = _$CodexRolloutCompletedUserMessageDtoCopyWithImpl;
@useResult
$Res call({
 String id, List<CodexUserInputDto> content
});




}
/// @nodoc
class _$CodexRolloutCompletedUserMessageDtoCopyWithImpl<$Res>
    implements $CodexRolloutCompletedUserMessageDtoCopyWith<$Res> {
  _$CodexRolloutCompletedUserMessageDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutCompletedUserMessageDto _self;
  final $Res Function(CodexRolloutCompletedUserMessageDto) _then;

/// Create a copy of CodexRolloutCompletedItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? content = null,}) {
  return _then(CodexRolloutCompletedUserMessageDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,content: null == content ? _self._content : content // ignore: cast_nullable_to_non_nullable
as List<CodexUserInputDto>,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutCompletedMcpToolCallDto implements CodexRolloutCompletedItemDto {
  const CodexRolloutCompletedMcpToolCallDto({required this.id, required this.server, required this.tool, @JsonKey(unknownEnumValue: CodexToolCallStatus.unknown, defaultValue: CodexToolCallStatus.unknown) required this.status, @JsonKey(name: "result")@CodexRolloutMcpResultConverter() required  List<CodexImageBearingContentDto> content, @CodexToolErrorConverter() required this.error,  String? $type}): _content = content,$type = $type ?? 'McpToolCall';
  factory CodexRolloutCompletedMcpToolCallDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutCompletedMcpToolCallDtoFromJson(json);

 final  String id;
 final  String? server;
 final  String? tool;
@JsonKey(unknownEnumValue: CodexToolCallStatus.unknown, defaultValue: CodexToolCallStatus.unknown) final  CodexToolCallStatus status;
 final  List<CodexImageBearingContentDto> _content;
@JsonKey(name: "result")@CodexRolloutMcpResultConverter() List<CodexImageBearingContentDto> get content {
  if (_content is EqualUnmodifiableListView) return _content;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_content);
}

@CodexToolErrorConverter() final  String? error;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutCompletedItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutCompletedMcpToolCallDtoCopyWith<CodexRolloutCompletedMcpToolCallDto> get copyWith => _$CodexRolloutCompletedMcpToolCallDtoCopyWithImpl<CodexRolloutCompletedMcpToolCallDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutCompletedMcpToolCallDto&&(identical(other.id, id) || other.id == id)&&(identical(other.server, server) || other.server == server)&&(identical(other.tool, tool) || other.tool == tool)&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.content, _content)&&(identical(other.error, error) || other.error == error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,server,tool,status,const DeepCollectionEquality().hash(_content),error);
}

@override
String toString() {
    return 'CodexRolloutCompletedItemDto.mcpToolCall(id: $id, server: $server, tool: $tool, status: $status, content: $content, error: $error)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutCompletedMcpToolCallDtoCopyWith<$Res> implements $CodexRolloutCompletedItemDtoCopyWith<$Res> {
  factory $CodexRolloutCompletedMcpToolCallDtoCopyWith(CodexRolloutCompletedMcpToolCallDto value, $Res Function(CodexRolloutCompletedMcpToolCallDto) _then) = _$CodexRolloutCompletedMcpToolCallDtoCopyWithImpl;
@useResult
$Res call({
 String id, String? server, String? tool,@JsonKey(unknownEnumValue: CodexToolCallStatus.unknown, defaultValue: CodexToolCallStatus.unknown) CodexToolCallStatus status,@JsonKey(name: "result")@CodexRolloutMcpResultConverter() List<CodexImageBearingContentDto> content,@CodexToolErrorConverter() String? error
});




}
/// @nodoc
class _$CodexRolloutCompletedMcpToolCallDtoCopyWithImpl<$Res>
    implements $CodexRolloutCompletedMcpToolCallDtoCopyWith<$Res> {
  _$CodexRolloutCompletedMcpToolCallDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutCompletedMcpToolCallDto _self;
  final $Res Function(CodexRolloutCompletedMcpToolCallDto) _then;

/// Create a copy of CodexRolloutCompletedItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? server = freezed,Object? tool = freezed,Object? status = null,Object? content = null,Object? error = freezed,}) {
  return _then(CodexRolloutCompletedMcpToolCallDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,server: freezed == server ? _self.server : server // ignore: cast_nullable_to_non_nullable
as String?,tool: freezed == tool ? _self.tool : tool // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CodexToolCallStatus,content: null == content ? _self._content : content // ignore: cast_nullable_to_non_nullable
as List<CodexImageBearingContentDto>,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutCompletedCommandExecutionDto implements CodexRolloutCompletedItemDto {
  const CodexRolloutCompletedCommandExecutionDto({required this.id, @CodexRolloutCommandConverter() required this.command, @JsonKey(unknownEnumValue: CodexCommandExecutionStatus.unknown, defaultValue: CodexCommandExecutionStatus.unknown) required this.status,  String? $type}): $type = $type ?? 'CommandExecution';
  factory CodexRolloutCompletedCommandExecutionDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutCompletedCommandExecutionDtoFromJson(json);

 final  String id;
@CodexRolloutCommandConverter() final  String? command;
@JsonKey(unknownEnumValue: CodexCommandExecutionStatus.unknown, defaultValue: CodexCommandExecutionStatus.unknown) final  CodexCommandExecutionStatus status;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutCompletedItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutCompletedCommandExecutionDtoCopyWith<CodexRolloutCompletedCommandExecutionDto> get copyWith => _$CodexRolloutCompletedCommandExecutionDtoCopyWithImpl<CodexRolloutCompletedCommandExecutionDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutCompletedCommandExecutionDto&&(identical(other.id, id) || other.id == id)&&(identical(other.command, command) || other.command == command)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,command,status);
}

@override
String toString() {
    return 'CodexRolloutCompletedItemDto.commandExecution(id: $id, command: $command, status: $status)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutCompletedCommandExecutionDtoCopyWith<$Res> implements $CodexRolloutCompletedItemDtoCopyWith<$Res> {
  factory $CodexRolloutCompletedCommandExecutionDtoCopyWith(CodexRolloutCompletedCommandExecutionDto value, $Res Function(CodexRolloutCompletedCommandExecutionDto) _then) = _$CodexRolloutCompletedCommandExecutionDtoCopyWithImpl;
@useResult
$Res call({
 String id,@CodexRolloutCommandConverter() String? command,@JsonKey(unknownEnumValue: CodexCommandExecutionStatus.unknown, defaultValue: CodexCommandExecutionStatus.unknown) CodexCommandExecutionStatus status
});




}
/// @nodoc
class _$CodexRolloutCompletedCommandExecutionDtoCopyWithImpl<$Res>
    implements $CodexRolloutCompletedCommandExecutionDtoCopyWith<$Res> {
  _$CodexRolloutCompletedCommandExecutionDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutCompletedCommandExecutionDto _self;
  final $Res Function(CodexRolloutCompletedCommandExecutionDto) _then;

/// Create a copy of CodexRolloutCompletedItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? command = freezed,Object? status = null,}) {
  return _then(CodexRolloutCompletedCommandExecutionDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CodexCommandExecutionStatus,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutUnknownCompletedItemDto implements CodexRolloutCompletedItemDto {
  const CodexRolloutUnknownCompletedItemDto({ String? $type}): $type = $type ?? 'unknown';
  factory CodexRolloutUnknownCompletedItemDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutUnknownCompletedItemDtoFromJson(json);



@JsonKey(name: 'type')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutUnknownCompletedItemDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexRolloutCompletedItemDto.unknown()';
}


}




CodexUserInputDto _$CodexUserInputDtoFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'skill':
          return CodexSkillUserInputDto.fromJson(
            json
          );
        
          default:
            return CodexUnknownUserInputDto.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$CodexUserInputDto {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexUserInputDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexUserInputDto()';
}


}

/// @nodoc
class $CodexUserInputDtoCopyWith<$Res>  {
$CodexUserInputDtoCopyWith(CodexUserInputDto _, $Res Function(CodexUserInputDto) __);
}



/// @nodoc
@JsonSerializable(createToJson: false)

class CodexSkillUserInputDto implements CodexUserInputDto {
  const CodexSkillUserInputDto({required this.name,  String? $type}): $type = $type ?? 'skill';
  factory CodexSkillUserInputDto.fromJson(Map<String, dynamic> json) => _$CodexSkillUserInputDtoFromJson(json);

 final  String name;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexUserInputDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexSkillUserInputDtoCopyWith<CodexSkillUserInputDto> get copyWith => _$CodexSkillUserInputDtoCopyWithImpl<CodexSkillUserInputDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexSkillUserInputDto&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name);
}

@override
String toString() {
    return 'CodexUserInputDto.skill(name: $name)';
}


}

/// @nodoc
abstract mixin class $CodexSkillUserInputDtoCopyWith<$Res> implements $CodexUserInputDtoCopyWith<$Res> {
  factory $CodexSkillUserInputDtoCopyWith(CodexSkillUserInputDto value, $Res Function(CodexSkillUserInputDto) _then) = _$CodexSkillUserInputDtoCopyWithImpl;
@useResult
$Res call({
 String name
});




}
/// @nodoc
class _$CodexSkillUserInputDtoCopyWithImpl<$Res>
    implements $CodexSkillUserInputDtoCopyWith<$Res> {
  _$CodexSkillUserInputDtoCopyWithImpl(this._self, this._then);

  final CodexSkillUserInputDto _self;
  final $Res Function(CodexSkillUserInputDto) _then;

/// Create a copy of CodexUserInputDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? name = null,}) {
  return _then(CodexSkillUserInputDto(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexUnknownUserInputDto implements CodexUserInputDto {
  const CodexUnknownUserInputDto({ String? $type}): $type = $type ?? 'unknown';
  factory CodexUnknownUserInputDto.fromJson(Map<String, dynamic> json) => _$CodexUnknownUserInputDtoFromJson(json);



@JsonKey(name: 'type')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexUnknownUserInputDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexUserInputDto.unknown()';
}


}





/// @nodoc
mixin _$CodexRolloutErrorDto {

 String get message;
/// Create a copy of CodexRolloutErrorDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutErrorDtoCopyWith<CodexRolloutErrorDto> get copyWith => _$CodexRolloutErrorDtoCopyWithImpl<CodexRolloutErrorDto>(this as CodexRolloutErrorDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexRolloutErrorDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutErrorDto&&(identical(other.message, _this.message) || other.message == _this.message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexRolloutErrorDto;
  return Object.hash(runtimeType,_this.message);
}

@override
String toString() {
  final _this = this as CodexRolloutErrorDto;
  return 'CodexRolloutErrorDto(message: ${_this.message})';
}


}

/// @nodoc
abstract mixin class $CodexRolloutErrorDtoCopyWith<$Res>  {
  factory $CodexRolloutErrorDtoCopyWith(CodexRolloutErrorDto value, $Res Function(CodexRolloutErrorDto) _then) = _$CodexRolloutErrorDtoCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class _$CodexRolloutErrorDtoCopyWithImpl<$Res>
    implements $CodexRolloutErrorDtoCopyWith<$Res> {
  _$CodexRolloutErrorDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutErrorDto _self;
  final $Res Function(CodexRolloutErrorDto) _then;

/// Create a copy of CodexRolloutErrorDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? message = null,}) {
  return _then(CodexRolloutErrorDto(
message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexRolloutErrorDto implements CodexRolloutErrorDto {
  const _CodexRolloutErrorDto({required this.message});
  factory _CodexRolloutErrorDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutErrorDtoFromJson(json);

@override final  String message;

/// Create a copy of CodexRolloutErrorDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexRolloutErrorDtoCopyWith<_CodexRolloutErrorDto> get copyWith => __$CodexRolloutErrorDtoCopyWithImpl<_CodexRolloutErrorDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexRolloutErrorDto&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,message);
}

@override
String toString() {
    return 'CodexRolloutErrorDto(message: $message)';
}


}

/// @nodoc
abstract mixin class _$CodexRolloutErrorDtoCopyWith<$Res> implements $CodexRolloutErrorDtoCopyWith<$Res> {
  factory _$CodexRolloutErrorDtoCopyWith(_CodexRolloutErrorDto value, $Res Function(_CodexRolloutErrorDto) _then) = __$CodexRolloutErrorDtoCopyWithImpl;
@override @useResult
$Res call({
 String message
});




}
/// @nodoc
class __$CodexRolloutErrorDtoCopyWithImpl<$Res>
    implements _$CodexRolloutErrorDtoCopyWith<$Res> {
  __$CodexRolloutErrorDtoCopyWithImpl(this._self, this._then);

  final _CodexRolloutErrorDto _self;
  final $Res Function(_CodexRolloutErrorDto) _then;

/// Create a copy of CodexRolloutErrorDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(_CodexRolloutErrorDto(
message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$CodexRolloutSessionMetadataPayloadDto {

 String? get id; String? get cwd; String? get timestamp;@JsonKey(name: "model_provider") String? get modelProvider;@JsonKey(name: "parent_thread_id") String? get parentThreadId;@JsonKey(name: "thread_source", unknownEnumValue: CodexRolloutThreadSource.unknown) CodexRolloutThreadSource? get threadSource;@JsonKey(name: "agent_nickname") String? get agentNickname;@JsonKey(name: "agent_path") String? get agentPath;/// Set on a rollout written by `thread/revert` or a paginated
/// `thread/fork`: its history starts with another rollout's prefix.
@JsonKey(name: "history_base") CodexRolloutHistoryBaseDto? get historyBase;/// A fork Codex keeps attached to `forked_from_id`, such as a side chat
/// from its terminal workspace. Codex writes the key only when true.
@JsonKey(name: "attached_thread") bool get attachedThread;
/// Create a copy of CodexRolloutSessionMetadataPayloadDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutSessionMetadataPayloadDtoCopyWith<CodexRolloutSessionMetadataPayloadDto> get copyWith => _$CodexRolloutSessionMetadataPayloadDtoCopyWithImpl<CodexRolloutSessionMetadataPayloadDto>(this as CodexRolloutSessionMetadataPayloadDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexRolloutSessionMetadataPayloadDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutSessionMetadataPayloadDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.cwd, _this.cwd) || other.cwd == _this.cwd)&&(identical(other.timestamp, _this.timestamp) || other.timestamp == _this.timestamp)&&(identical(other.modelProvider, _this.modelProvider) || other.modelProvider == _this.modelProvider)&&(identical(other.parentThreadId, _this.parentThreadId) || other.parentThreadId == _this.parentThreadId)&&(identical(other.threadSource, _this.threadSource) || other.threadSource == _this.threadSource)&&(identical(other.agentNickname, _this.agentNickname) || other.agentNickname == _this.agentNickname)&&(identical(other.agentPath, _this.agentPath) || other.agentPath == _this.agentPath)&&(identical(other.historyBase, _this.historyBase) || other.historyBase == _this.historyBase)&&(identical(other.attachedThread, _this.attachedThread) || other.attachedThread == _this.attachedThread));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexRolloutSessionMetadataPayloadDto;
  return Object.hash(runtimeType,_this.id,_this.cwd,_this.timestamp,_this.modelProvider,_this.parentThreadId,_this.threadSource,_this.agentNickname,_this.agentPath,_this.historyBase,_this.attachedThread);
}

@override
String toString() {
  final _this = this as CodexRolloutSessionMetadataPayloadDto;
  return 'CodexRolloutSessionMetadataPayloadDto(id: ${_this.id}, cwd: ${_this.cwd}, timestamp: ${_this.timestamp}, modelProvider: ${_this.modelProvider}, parentThreadId: ${_this.parentThreadId}, threadSource: ${_this.threadSource}, agentNickname: ${_this.agentNickname}, agentPath: ${_this.agentPath}, historyBase: ${_this.historyBase}, attachedThread: ${_this.attachedThread})';
}


}

/// @nodoc
abstract mixin class $CodexRolloutSessionMetadataPayloadDtoCopyWith<$Res>  {
  factory $CodexRolloutSessionMetadataPayloadDtoCopyWith(CodexRolloutSessionMetadataPayloadDto value, $Res Function(CodexRolloutSessionMetadataPayloadDto) _then) = _$CodexRolloutSessionMetadataPayloadDtoCopyWithImpl;
@useResult
$Res call({
 String? id, String? cwd, String? timestamp,@JsonKey(name: "model_provider") String? modelProvider,@JsonKey(name: "parent_thread_id") String? parentThreadId,@JsonKey(name: "thread_source", unknownEnumValue: CodexRolloutThreadSource.unknown) CodexRolloutThreadSource? threadSource,@JsonKey(name: "agent_nickname") String? agentNickname,@JsonKey(name: "agent_path") String? agentPath,@JsonKey(name: "history_base") CodexRolloutHistoryBaseDto? historyBase,@JsonKey(name: "attached_thread") bool attachedThread
});


$CodexRolloutHistoryBaseDtoCopyWith<$Res>? get historyBase;

}
/// @nodoc
class _$CodexRolloutSessionMetadataPayloadDtoCopyWithImpl<$Res>
    implements $CodexRolloutSessionMetadataPayloadDtoCopyWith<$Res> {
  _$CodexRolloutSessionMetadataPayloadDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutSessionMetadataPayloadDto _self;
  final $Res Function(CodexRolloutSessionMetadataPayloadDto) _then;

/// Create a copy of CodexRolloutSessionMetadataPayloadDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? cwd = freezed,Object? timestamp = freezed,Object? modelProvider = freezed,Object? parentThreadId = freezed,Object? threadSource = freezed,Object? agentNickname = freezed,Object? agentPath = freezed,Object? historyBase = freezed,Object? attachedThread = null,}) {
  return _then(CodexRolloutSessionMetadataPayloadDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,cwd: freezed == cwd ? _self.cwd : cwd // ignore: cast_nullable_to_non_nullable
as String?,timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as String?,modelProvider: freezed == modelProvider ? _self.modelProvider : modelProvider // ignore: cast_nullable_to_non_nullable
as String?,parentThreadId: freezed == parentThreadId ? _self.parentThreadId : parentThreadId // ignore: cast_nullable_to_non_nullable
as String?,threadSource: freezed == threadSource ? _self.threadSource : threadSource // ignore: cast_nullable_to_non_nullable
as CodexRolloutThreadSource?,agentNickname: freezed == agentNickname ? _self.agentNickname : agentNickname // ignore: cast_nullable_to_non_nullable
as String?,agentPath: freezed == agentPath ? _self.agentPath : agentPath // ignore: cast_nullable_to_non_nullable
as String?,historyBase: freezed == historyBase ? _self.historyBase : historyBase // ignore: cast_nullable_to_non_nullable
as CodexRolloutHistoryBaseDto?,attachedThread: null == attachedThread ? _self.attachedThread : attachedThread // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of CodexRolloutSessionMetadataPayloadDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutHistoryBaseDtoCopyWith<$Res>? get historyBase {
    if (_self.historyBase == null) {
    return null;
  }

  return $CodexRolloutHistoryBaseDtoCopyWith<$Res>(_self.historyBase!, (value) {
    return _then(_self.copyWith(historyBase: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexRolloutSessionMetadataPayloadDto implements CodexRolloutSessionMetadataPayloadDto {
  const _CodexRolloutSessionMetadataPayloadDto({required this.id, required this.cwd, required this.timestamp, @JsonKey(name: "model_provider") required this.modelProvider, @JsonKey(name: "parent_thread_id") required this.parentThreadId, @JsonKey(name: "thread_source", unknownEnumValue: CodexRolloutThreadSource.unknown) required this.threadSource, @JsonKey(name: "agent_nickname") required this.agentNickname, @JsonKey(name: "agent_path") required this.agentPath, @JsonKey(name: "history_base") required this.historyBase, @JsonKey(name: "attached_thread") this.attachedThread = false});
  factory _CodexRolloutSessionMetadataPayloadDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutSessionMetadataPayloadDtoFromJson(json);

@override final  String? id;
@override final  String? cwd;
@override final  String? timestamp;
@override@JsonKey(name: "model_provider") final  String? modelProvider;
@override@JsonKey(name: "parent_thread_id") final  String? parentThreadId;
@override@JsonKey(name: "thread_source", unknownEnumValue: CodexRolloutThreadSource.unknown) final  CodexRolloutThreadSource? threadSource;
@override@JsonKey(name: "agent_nickname") final  String? agentNickname;
@override@JsonKey(name: "agent_path") final  String? agentPath;
/// Set on a rollout written by `thread/revert` or a paginated
/// `thread/fork`: its history starts with another rollout's prefix.
@override@JsonKey(name: "history_base") final  CodexRolloutHistoryBaseDto? historyBase;
/// A fork Codex keeps attached to `forked_from_id`, such as a side chat
/// from its terminal workspace. Codex writes the key only when true.
@override@JsonKey(name: "attached_thread") final  bool attachedThread;

/// Create a copy of CodexRolloutSessionMetadataPayloadDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexRolloutSessionMetadataPayloadDtoCopyWith<_CodexRolloutSessionMetadataPayloadDto> get copyWith => __$CodexRolloutSessionMetadataPayloadDtoCopyWithImpl<_CodexRolloutSessionMetadataPayloadDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexRolloutSessionMetadataPayloadDto&&(identical(other.id, id) || other.id == id)&&(identical(other.cwd, cwd) || other.cwd == cwd)&&(identical(other.timestamp, timestamp) || other.timestamp == timestamp)&&(identical(other.modelProvider, modelProvider) || other.modelProvider == modelProvider)&&(identical(other.parentThreadId, parentThreadId) || other.parentThreadId == parentThreadId)&&(identical(other.threadSource, threadSource) || other.threadSource == threadSource)&&(identical(other.agentNickname, agentNickname) || other.agentNickname == agentNickname)&&(identical(other.agentPath, agentPath) || other.agentPath == agentPath)&&(identical(other.historyBase, historyBase) || other.historyBase == historyBase)&&(identical(other.attachedThread, attachedThread) || other.attachedThread == attachedThread));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,cwd,timestamp,modelProvider,parentThreadId,threadSource,agentNickname,agentPath,historyBase,attachedThread);
}

@override
String toString() {
    return 'CodexRolloutSessionMetadataPayloadDto(id: $id, cwd: $cwd, timestamp: $timestamp, modelProvider: $modelProvider, parentThreadId: $parentThreadId, threadSource: $threadSource, agentNickname: $agentNickname, agentPath: $agentPath, historyBase: $historyBase, attachedThread: $attachedThread)';
}


}

/// @nodoc
abstract mixin class _$CodexRolloutSessionMetadataPayloadDtoCopyWith<$Res> implements $CodexRolloutSessionMetadataPayloadDtoCopyWith<$Res> {
  factory _$CodexRolloutSessionMetadataPayloadDtoCopyWith(_CodexRolloutSessionMetadataPayloadDto value, $Res Function(_CodexRolloutSessionMetadataPayloadDto) _then) = __$CodexRolloutSessionMetadataPayloadDtoCopyWithImpl;
@override @useResult
$Res call({
 String? id, String? cwd, String? timestamp,@JsonKey(name: "model_provider") String? modelProvider,@JsonKey(name: "parent_thread_id") String? parentThreadId,@JsonKey(name: "thread_source", unknownEnumValue: CodexRolloutThreadSource.unknown) CodexRolloutThreadSource? threadSource,@JsonKey(name: "agent_nickname") String? agentNickname,@JsonKey(name: "agent_path") String? agentPath,@JsonKey(name: "history_base") CodexRolloutHistoryBaseDto? historyBase,@JsonKey(name: "attached_thread") bool attachedThread
});


@override $CodexRolloutHistoryBaseDtoCopyWith<$Res>? get historyBase;

}
/// @nodoc
class __$CodexRolloutSessionMetadataPayloadDtoCopyWithImpl<$Res>
    implements _$CodexRolloutSessionMetadataPayloadDtoCopyWith<$Res> {
  __$CodexRolloutSessionMetadataPayloadDtoCopyWithImpl(this._self, this._then);

  final _CodexRolloutSessionMetadataPayloadDto _self;
  final $Res Function(_CodexRolloutSessionMetadataPayloadDto) _then;

/// Create a copy of CodexRolloutSessionMetadataPayloadDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? cwd = freezed,Object? timestamp = freezed,Object? modelProvider = freezed,Object? parentThreadId = freezed,Object? threadSource = freezed,Object? agentNickname = freezed,Object? agentPath = freezed,Object? historyBase = freezed,Object? attachedThread = null,}) {
  return _then(_CodexRolloutSessionMetadataPayloadDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,cwd: freezed == cwd ? _self.cwd : cwd // ignore: cast_nullable_to_non_nullable
as String?,timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as String?,modelProvider: freezed == modelProvider ? _self.modelProvider : modelProvider // ignore: cast_nullable_to_non_nullable
as String?,parentThreadId: freezed == parentThreadId ? _self.parentThreadId : parentThreadId // ignore: cast_nullable_to_non_nullable
as String?,threadSource: freezed == threadSource ? _self.threadSource : threadSource // ignore: cast_nullable_to_non_nullable
as CodexRolloutThreadSource?,agentNickname: freezed == agentNickname ? _self.agentNickname : agentNickname // ignore: cast_nullable_to_non_nullable
as String?,agentPath: freezed == agentPath ? _self.agentPath : agentPath // ignore: cast_nullable_to_non_nullable
as String?,historyBase: freezed == historyBase ? _self.historyBase : historyBase // ignore: cast_nullable_to_non_nullable
as CodexRolloutHistoryBaseDto?,attachedThread: null == attachedThread ? _self.attachedThread : attachedThread // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of CodexRolloutSessionMetadataPayloadDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutHistoryBaseDtoCopyWith<$Res>? get historyBase {
    if (_self.historyBase == null) {
    return null;
  }

  return $CodexRolloutHistoryBaseDtoCopyWith<$Res>(_self.historyBase!, (value) {
    return _then(_self.copyWith(historyBase: value));
  });
}
}


/// @nodoc
mixin _$CodexRolloutHistoryBaseDto {

/// Codex names this field `thread_id`, but it holds a rollout id: a
/// reverted thread's base can be its own earlier rollout.
@JsonKey(name: "thread_id") String get rolloutId;/// The byte offset just past the prefix's last JSONL record.
@JsonKey(name: "end_byte_offset") int get endByteOffset;
/// Create a copy of CodexRolloutHistoryBaseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutHistoryBaseDtoCopyWith<CodexRolloutHistoryBaseDto> get copyWith => _$CodexRolloutHistoryBaseDtoCopyWithImpl<CodexRolloutHistoryBaseDto>(this as CodexRolloutHistoryBaseDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexRolloutHistoryBaseDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutHistoryBaseDto&&(identical(other.rolloutId, _this.rolloutId) || other.rolloutId == _this.rolloutId)&&(identical(other.endByteOffset, _this.endByteOffset) || other.endByteOffset == _this.endByteOffset));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexRolloutHistoryBaseDto;
  return Object.hash(runtimeType,_this.rolloutId,_this.endByteOffset);
}

@override
String toString() {
  final _this = this as CodexRolloutHistoryBaseDto;
  return 'CodexRolloutHistoryBaseDto(rolloutId: ${_this.rolloutId}, endByteOffset: ${_this.endByteOffset})';
}


}

/// @nodoc
abstract mixin class $CodexRolloutHistoryBaseDtoCopyWith<$Res>  {
  factory $CodexRolloutHistoryBaseDtoCopyWith(CodexRolloutHistoryBaseDto value, $Res Function(CodexRolloutHistoryBaseDto) _then) = _$CodexRolloutHistoryBaseDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "thread_id") String rolloutId,@JsonKey(name: "end_byte_offset") int endByteOffset
});




}
/// @nodoc
class _$CodexRolloutHistoryBaseDtoCopyWithImpl<$Res>
    implements $CodexRolloutHistoryBaseDtoCopyWith<$Res> {
  _$CodexRolloutHistoryBaseDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutHistoryBaseDto _self;
  final $Res Function(CodexRolloutHistoryBaseDto) _then;

/// Create a copy of CodexRolloutHistoryBaseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rolloutId = null,Object? endByteOffset = null,}) {
  return _then(CodexRolloutHistoryBaseDto(
rolloutId: null == rolloutId ? _self.rolloutId : rolloutId // ignore: cast_nullable_to_non_nullable
as String,endByteOffset: null == endByteOffset ? _self.endByteOffset : endByteOffset // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexRolloutHistoryBaseDto implements CodexRolloutHistoryBaseDto {
  const _CodexRolloutHistoryBaseDto({@JsonKey(name: "thread_id") required this.rolloutId, @JsonKey(name: "end_byte_offset") required this.endByteOffset});
  factory _CodexRolloutHistoryBaseDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutHistoryBaseDtoFromJson(json);

/// Codex names this field `thread_id`, but it holds a rollout id: a
/// reverted thread's base can be its own earlier rollout.
@override@JsonKey(name: "thread_id") final  String rolloutId;
/// The byte offset just past the prefix's last JSONL record.
@override@JsonKey(name: "end_byte_offset") final  int endByteOffset;

/// Create a copy of CodexRolloutHistoryBaseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexRolloutHistoryBaseDtoCopyWith<_CodexRolloutHistoryBaseDto> get copyWith => __$CodexRolloutHistoryBaseDtoCopyWithImpl<_CodexRolloutHistoryBaseDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexRolloutHistoryBaseDto&&(identical(other.rolloutId, rolloutId) || other.rolloutId == rolloutId)&&(identical(other.endByteOffset, endByteOffset) || other.endByteOffset == endByteOffset));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,rolloutId,endByteOffset);
}

@override
String toString() {
    return 'CodexRolloutHistoryBaseDto(rolloutId: $rolloutId, endByteOffset: $endByteOffset)';
}


}

/// @nodoc
abstract mixin class _$CodexRolloutHistoryBaseDtoCopyWith<$Res> implements $CodexRolloutHistoryBaseDtoCopyWith<$Res> {
  factory _$CodexRolloutHistoryBaseDtoCopyWith(_CodexRolloutHistoryBaseDto value, $Res Function(_CodexRolloutHistoryBaseDto) _then) = __$CodexRolloutHistoryBaseDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "thread_id") String rolloutId,@JsonKey(name: "end_byte_offset") int endByteOffset
});




}
/// @nodoc
class __$CodexRolloutHistoryBaseDtoCopyWithImpl<$Res>
    implements _$CodexRolloutHistoryBaseDtoCopyWith<$Res> {
  __$CodexRolloutHistoryBaseDtoCopyWithImpl(this._self, this._then);

  final _CodexRolloutHistoryBaseDto _self;
  final $Res Function(_CodexRolloutHistoryBaseDto) _then;

/// Create a copy of CodexRolloutHistoryBaseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rolloutId = null,Object? endByteOffset = null,}) {
  return _then(_CodexRolloutHistoryBaseDto(
rolloutId: null == rolloutId ? _self.rolloutId : rolloutId // ignore: cast_nullable_to_non_nullable
as String,endByteOffset: null == endByteOffset ? _self.endByteOffset : endByteOffset // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$CodexRolloutTurnContextPayloadDto {

 String? get model;@JsonKey(fromJson: _stringOrNull) String? get effort;
/// Create a copy of CodexRolloutTurnContextPayloadDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutTurnContextPayloadDtoCopyWith<CodexRolloutTurnContextPayloadDto> get copyWith => _$CodexRolloutTurnContextPayloadDtoCopyWithImpl<CodexRolloutTurnContextPayloadDto>(this as CodexRolloutTurnContextPayloadDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexRolloutTurnContextPayloadDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutTurnContextPayloadDto&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.effort, _this.effort) || other.effort == _this.effort));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexRolloutTurnContextPayloadDto;
  return Object.hash(runtimeType,_this.model,_this.effort);
}

@override
String toString() {
  final _this = this as CodexRolloutTurnContextPayloadDto;
  return 'CodexRolloutTurnContextPayloadDto(model: ${_this.model}, effort: ${_this.effort})';
}


}

/// @nodoc
abstract mixin class $CodexRolloutTurnContextPayloadDtoCopyWith<$Res>  {
  factory $CodexRolloutTurnContextPayloadDtoCopyWith(CodexRolloutTurnContextPayloadDto value, $Res Function(CodexRolloutTurnContextPayloadDto) _then) = _$CodexRolloutTurnContextPayloadDtoCopyWithImpl;
@useResult
$Res call({
 String? model,@JsonKey(fromJson: _stringOrNull) String? effort
});




}
/// @nodoc
class _$CodexRolloutTurnContextPayloadDtoCopyWithImpl<$Res>
    implements $CodexRolloutTurnContextPayloadDtoCopyWith<$Res> {
  _$CodexRolloutTurnContextPayloadDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutTurnContextPayloadDto _self;
  final $Res Function(CodexRolloutTurnContextPayloadDto) _then;

/// Create a copy of CodexRolloutTurnContextPayloadDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? model = freezed,Object? effort = freezed,}) {
  return _then(CodexRolloutTurnContextPayloadDto(
model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,effort: freezed == effort ? _self.effort : effort // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexRolloutTurnContextPayloadDto implements CodexRolloutTurnContextPayloadDto {
  const _CodexRolloutTurnContextPayloadDto({required this.model, @JsonKey(fromJson: _stringOrNull) required this.effort});
  factory _CodexRolloutTurnContextPayloadDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutTurnContextPayloadDtoFromJson(json);

@override final  String? model;
@override@JsonKey(fromJson: _stringOrNull) final  String? effort;

/// Create a copy of CodexRolloutTurnContextPayloadDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexRolloutTurnContextPayloadDtoCopyWith<_CodexRolloutTurnContextPayloadDto> get copyWith => __$CodexRolloutTurnContextPayloadDtoCopyWithImpl<_CodexRolloutTurnContextPayloadDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexRolloutTurnContextPayloadDto&&(identical(other.model, model) || other.model == model)&&(identical(other.effort, effort) || other.effort == effort));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,model,effort);
}

@override
String toString() {
    return 'CodexRolloutTurnContextPayloadDto(model: $model, effort: $effort)';
}


}

/// @nodoc
abstract mixin class _$CodexRolloutTurnContextPayloadDtoCopyWith<$Res> implements $CodexRolloutTurnContextPayloadDtoCopyWith<$Res> {
  factory _$CodexRolloutTurnContextPayloadDtoCopyWith(_CodexRolloutTurnContextPayloadDto value, $Res Function(_CodexRolloutTurnContextPayloadDto) _then) = __$CodexRolloutTurnContextPayloadDtoCopyWithImpl;
@override @useResult
$Res call({
 String? model,@JsonKey(fromJson: _stringOrNull) String? effort
});




}
/// @nodoc
class __$CodexRolloutTurnContextPayloadDtoCopyWithImpl<$Res>
    implements _$CodexRolloutTurnContextPayloadDtoCopyWith<$Res> {
  __$CodexRolloutTurnContextPayloadDtoCopyWithImpl(this._self, this._then);

  final _CodexRolloutTurnContextPayloadDto _self;
  final $Res Function(_CodexRolloutTurnContextPayloadDto) _then;

/// Create a copy of CodexRolloutTurnContextPayloadDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? model = freezed,Object? effort = freezed,}) {
  return _then(_CodexRolloutTurnContextPayloadDto(
model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,effort: freezed == effort ? _self.effort : effort // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$CodexRolloutItemMetadataDto {

@JsonKey(name: "turn_id") String? get turnId;
/// Create a copy of CodexRolloutItemMetadataDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutItemMetadataDtoCopyWith<CodexRolloutItemMetadataDto> get copyWith => _$CodexRolloutItemMetadataDtoCopyWithImpl<CodexRolloutItemMetadataDto>(this as CodexRolloutItemMetadataDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexRolloutItemMetadataDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutItemMetadataDto&&(identical(other.turnId, _this.turnId) || other.turnId == _this.turnId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexRolloutItemMetadataDto;
  return Object.hash(runtimeType,_this.turnId);
}

@override
String toString() {
  final _this = this as CodexRolloutItemMetadataDto;
  return 'CodexRolloutItemMetadataDto(turnId: ${_this.turnId})';
}


}

/// @nodoc
abstract mixin class $CodexRolloutItemMetadataDtoCopyWith<$Res>  {
  factory $CodexRolloutItemMetadataDtoCopyWith(CodexRolloutItemMetadataDto value, $Res Function(CodexRolloutItemMetadataDto) _then) = _$CodexRolloutItemMetadataDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "turn_id") String? turnId
});




}
/// @nodoc
class _$CodexRolloutItemMetadataDtoCopyWithImpl<$Res>
    implements $CodexRolloutItemMetadataDtoCopyWith<$Res> {
  _$CodexRolloutItemMetadataDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutItemMetadataDto _self;
  final $Res Function(CodexRolloutItemMetadataDto) _then;

/// Create a copy of CodexRolloutItemMetadataDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? turnId = freezed,}) {
  return _then(CodexRolloutItemMetadataDto(
turnId: freezed == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexRolloutItemMetadataDto implements CodexRolloutItemMetadataDto {
  const _CodexRolloutItemMetadataDto({@JsonKey(name: "turn_id") required this.turnId});
  factory _CodexRolloutItemMetadataDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutItemMetadataDtoFromJson(json);

@override@JsonKey(name: "turn_id") final  String? turnId;

/// Create a copy of CodexRolloutItemMetadataDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexRolloutItemMetadataDtoCopyWith<_CodexRolloutItemMetadataDto> get copyWith => __$CodexRolloutItemMetadataDtoCopyWithImpl<_CodexRolloutItemMetadataDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexRolloutItemMetadataDto&&(identical(other.turnId, turnId) || other.turnId == turnId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,turnId);
}

@override
String toString() {
    return 'CodexRolloutItemMetadataDto(turnId: $turnId)';
}


}

/// @nodoc
abstract mixin class _$CodexRolloutItemMetadataDtoCopyWith<$Res> implements $CodexRolloutItemMetadataDtoCopyWith<$Res> {
  factory _$CodexRolloutItemMetadataDtoCopyWith(_CodexRolloutItemMetadataDto value, $Res Function(_CodexRolloutItemMetadataDto) _then) = __$CodexRolloutItemMetadataDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "turn_id") String? turnId
});




}
/// @nodoc
class __$CodexRolloutItemMetadataDtoCopyWithImpl<$Res>
    implements _$CodexRolloutItemMetadataDtoCopyWith<$Res> {
  __$CodexRolloutItemMetadataDtoCopyWithImpl(this._self, this._then);

  final _CodexRolloutItemMetadataDto _self;
  final $Res Function(_CodexRolloutItemMetadataDto) _then;

/// Create a copy of CodexRolloutItemMetadataDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? turnId = freezed,}) {
  return _then(_CodexRolloutItemMetadataDto(
turnId: freezed == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

CodexRolloutResponseItemDto _$CodexRolloutResponseItemDtoFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'message':
          return CodexRolloutMessageDto.fromJson(
            json
          );
                case 'reasoning':
          return CodexRolloutReasoningDto.fromJson(
            json
          );
                case 'agent_message':
          return CodexRolloutAgentMessageDto.fromJson(
            json
          );
                case 'function_call':
          return CodexRolloutFunctionCallDto.fromJson(
            json
          );
                case 'function_call_output':
          return CodexRolloutFunctionCallOutputDto.fromJson(
            json
          );
                case 'custom_tool_call':
          return CodexRolloutCustomToolCallDto.fromJson(
            json
          );
                case 'custom_tool_call_output':
          return CodexRolloutCustomToolCallOutputDto.fromJson(
            json
          );
                case 'web_search_call':
          return CodexRolloutWebSearchCallDto.fromJson(
            json
          );
                case 'image_generation_call':
          return CodexRolloutImageGenerationDto.fromJson(
            json
          );
        
          default:
            return CodexRolloutUnknownResponseItemDto.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$CodexRolloutResponseItemDto {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutResponseItemDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexRolloutResponseItemDto()';
}


}

/// @nodoc
class $CodexRolloutResponseItemDtoCopyWith<$Res>  {
$CodexRolloutResponseItemDtoCopyWith(CodexRolloutResponseItemDto _, $Res Function(CodexRolloutResponseItemDto) __);
}



/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutMessageDto implements CodexRolloutResponseItemDto {
  const CodexRolloutMessageDto({required this.id, @JsonKey(unknownEnumValue: CodexRolloutRole.unknown) required this.role, @CodexRolloutContentListConverter() required  List<CodexRolloutContentDto> content,  String? $type}): _content = content,$type = $type ?? 'message';
  factory CodexRolloutMessageDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutMessageDtoFromJson(json);

 final  String? id;
@JsonKey(unknownEnumValue: CodexRolloutRole.unknown) final  CodexRolloutRole role;
 final  List<CodexRolloutContentDto> _content;
@CodexRolloutContentListConverter() List<CodexRolloutContentDto> get content {
  if (_content is EqualUnmodifiableListView) return _content;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_content);
}


@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutMessageDtoCopyWith<CodexRolloutMessageDto> get copyWith => _$CodexRolloutMessageDtoCopyWithImpl<CodexRolloutMessageDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutMessageDto&&(identical(other.id, id) || other.id == id)&&(identical(other.role, role) || other.role == role)&&const DeepCollectionEquality().equals(other.content, _content));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,role,const DeepCollectionEquality().hash(_content));
}

@override
String toString() {
    return 'CodexRolloutResponseItemDto.message(id: $id, role: $role, content: $content)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutMessageDtoCopyWith<$Res> implements $CodexRolloutResponseItemDtoCopyWith<$Res> {
  factory $CodexRolloutMessageDtoCopyWith(CodexRolloutMessageDto value, $Res Function(CodexRolloutMessageDto) _then) = _$CodexRolloutMessageDtoCopyWithImpl;
@useResult
$Res call({
 String? id,@JsonKey(unknownEnumValue: CodexRolloutRole.unknown) CodexRolloutRole role,@CodexRolloutContentListConverter() List<CodexRolloutContentDto> content
});




}
/// @nodoc
class _$CodexRolloutMessageDtoCopyWithImpl<$Res>
    implements $CodexRolloutMessageDtoCopyWith<$Res> {
  _$CodexRolloutMessageDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutMessageDto _self;
  final $Res Function(CodexRolloutMessageDto) _then;

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? role = null,Object? content = null,}) {
  return _then(CodexRolloutMessageDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as CodexRolloutRole,content: null == content ? _self._content : content // ignore: cast_nullable_to_non_nullable
as List<CodexRolloutContentDto>,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutReasoningDto implements CodexRolloutResponseItemDto {
  const CodexRolloutReasoningDto({required this.id, @CodexRolloutContentListConverter() required  List<CodexRolloutContentDto> summary,  String? $type}): _summary = summary,$type = $type ?? 'reasoning';
  factory CodexRolloutReasoningDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutReasoningDtoFromJson(json);

 final  String? id;
 final  List<CodexRolloutContentDto> _summary;
@CodexRolloutContentListConverter() List<CodexRolloutContentDto> get summary {
  if (_summary is EqualUnmodifiableListView) return _summary;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_summary);
}


@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutReasoningDtoCopyWith<CodexRolloutReasoningDto> get copyWith => _$CodexRolloutReasoningDtoCopyWithImpl<CodexRolloutReasoningDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutReasoningDto&&(identical(other.id, id) || other.id == id)&&const DeepCollectionEquality().equals(other.summary, _summary));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,const DeepCollectionEquality().hash(_summary));
}

@override
String toString() {
    return 'CodexRolloutResponseItemDto.reasoning(id: $id, summary: $summary)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutReasoningDtoCopyWith<$Res> implements $CodexRolloutResponseItemDtoCopyWith<$Res> {
  factory $CodexRolloutReasoningDtoCopyWith(CodexRolloutReasoningDto value, $Res Function(CodexRolloutReasoningDto) _then) = _$CodexRolloutReasoningDtoCopyWithImpl;
@useResult
$Res call({
 String? id,@CodexRolloutContentListConverter() List<CodexRolloutContentDto> summary
});




}
/// @nodoc
class _$CodexRolloutReasoningDtoCopyWithImpl<$Res>
    implements $CodexRolloutReasoningDtoCopyWith<$Res> {
  _$CodexRolloutReasoningDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutReasoningDto _self;
  final $Res Function(CodexRolloutReasoningDto) _then;

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? summary = null,}) {
  return _then(CodexRolloutReasoningDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,summary: null == summary ? _self._summary : summary // ignore: cast_nullable_to_non_nullable
as List<CodexRolloutContentDto>,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutAgentMessageDto implements CodexRolloutResponseItemDto {
  const CodexRolloutAgentMessageDto({required this.id, required this.author, required this.recipient, @CodexRolloutAgentMessageContentListConverter() required  List<CodexRolloutAgentMessageContentDto> content, @JsonKey(name: "internal_chat_message_metadata_passthrough") required this.metadata,  String? $type}): _content = content,$type = $type ?? 'agent_message';
  factory CodexRolloutAgentMessageDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutAgentMessageDtoFromJson(json);

 final  String? id;
 final  String author;
 final  String recipient;
 final  List<CodexRolloutAgentMessageContentDto> _content;
@CodexRolloutAgentMessageContentListConverter() List<CodexRolloutAgentMessageContentDto> get content {
  if (_content is EqualUnmodifiableListView) return _content;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_content);
}

@JsonKey(name: "internal_chat_message_metadata_passthrough") final  CodexRolloutItemMetadataDto? metadata;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutAgentMessageDtoCopyWith<CodexRolloutAgentMessageDto> get copyWith => _$CodexRolloutAgentMessageDtoCopyWithImpl<CodexRolloutAgentMessageDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutAgentMessageDto&&(identical(other.id, id) || other.id == id)&&(identical(other.author, author) || other.author == author)&&(identical(other.recipient, recipient) || other.recipient == recipient)&&const DeepCollectionEquality().equals(other.content, _content)&&(identical(other.metadata, metadata) || other.metadata == metadata));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,author,recipient,const DeepCollectionEquality().hash(_content),metadata);
}

@override
String toString() {
    return 'CodexRolloutResponseItemDto.agentMessage(id: $id, author: $author, recipient: $recipient, content: $content, metadata: $metadata)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutAgentMessageDtoCopyWith<$Res> implements $CodexRolloutResponseItemDtoCopyWith<$Res> {
  factory $CodexRolloutAgentMessageDtoCopyWith(CodexRolloutAgentMessageDto value, $Res Function(CodexRolloutAgentMessageDto) _then) = _$CodexRolloutAgentMessageDtoCopyWithImpl;
@useResult
$Res call({
 String? id, String author, String recipient,@CodexRolloutAgentMessageContentListConverter() List<CodexRolloutAgentMessageContentDto> content,@JsonKey(name: "internal_chat_message_metadata_passthrough") CodexRolloutItemMetadataDto? metadata
});


$CodexRolloutItemMetadataDtoCopyWith<$Res>? get metadata;

}
/// @nodoc
class _$CodexRolloutAgentMessageDtoCopyWithImpl<$Res>
    implements $CodexRolloutAgentMessageDtoCopyWith<$Res> {
  _$CodexRolloutAgentMessageDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutAgentMessageDto _self;
  final $Res Function(CodexRolloutAgentMessageDto) _then;

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? author = null,Object? recipient = null,Object? content = null,Object? metadata = freezed,}) {
  return _then(CodexRolloutAgentMessageDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,author: null == author ? _self.author : author // ignore: cast_nullable_to_non_nullable
as String,recipient: null == recipient ? _self.recipient : recipient // ignore: cast_nullable_to_non_nullable
as String,content: null == content ? _self._content : content // ignore: cast_nullable_to_non_nullable
as List<CodexRolloutAgentMessageContentDto>,metadata: freezed == metadata ? _self.metadata : metadata // ignore: cast_nullable_to_non_nullable
as CodexRolloutItemMetadataDto?,
  ));
}

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutItemMetadataDtoCopyWith<$Res>? get metadata {
    if (_self.metadata == null) {
    return null;
  }

  return $CodexRolloutItemMetadataDtoCopyWith<$Res>(_self.metadata!, (value) {
    return _then(_self.copyWith(metadata: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutFunctionCallDto implements CodexRolloutResponseItemDto {
  const CodexRolloutFunctionCallDto({required this.id, @JsonKey(name: "call_id") required this.callId, required this.name, required this.namespace, required this.arguments, @JsonKey(name: "internal_chat_message_metadata_passthrough") required this.metadata,  String? $type}): $type = $type ?? 'function_call';
  factory CodexRolloutFunctionCallDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutFunctionCallDtoFromJson(json);

 final  String? id;
@JsonKey(name: "call_id") final  String callId;
 final  String name;
/// The namespace [name] lives in, such as `mcp__<server>` for an MCP
/// tool. Older Codex versions wrote the flat `mcp__<server>__<tool>` as
/// [name] and no namespace.
 final  String? namespace;
 final  String arguments;
@JsonKey(name: "internal_chat_message_metadata_passthrough") final  CodexRolloutItemMetadataDto? metadata;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutFunctionCallDtoCopyWith<CodexRolloutFunctionCallDto> get copyWith => _$CodexRolloutFunctionCallDtoCopyWithImpl<CodexRolloutFunctionCallDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutFunctionCallDto&&(identical(other.id, id) || other.id == id)&&(identical(other.callId, callId) || other.callId == callId)&&(identical(other.name, name) || other.name == name)&&(identical(other.namespace, namespace) || other.namespace == namespace)&&(identical(other.arguments, arguments) || other.arguments == arguments)&&(identical(other.metadata, metadata) || other.metadata == metadata));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,callId,name,namespace,arguments,metadata);
}

@override
String toString() {
    return 'CodexRolloutResponseItemDto.functionCall(id: $id, callId: $callId, name: $name, namespace: $namespace, arguments: $arguments, metadata: $metadata)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutFunctionCallDtoCopyWith<$Res> implements $CodexRolloutResponseItemDtoCopyWith<$Res> {
  factory $CodexRolloutFunctionCallDtoCopyWith(CodexRolloutFunctionCallDto value, $Res Function(CodexRolloutFunctionCallDto) _then) = _$CodexRolloutFunctionCallDtoCopyWithImpl;
@useResult
$Res call({
 String? id,@JsonKey(name: "call_id") String callId, String name, String? namespace, String arguments,@JsonKey(name: "internal_chat_message_metadata_passthrough") CodexRolloutItemMetadataDto? metadata
});


$CodexRolloutItemMetadataDtoCopyWith<$Res>? get metadata;

}
/// @nodoc
class _$CodexRolloutFunctionCallDtoCopyWithImpl<$Res>
    implements $CodexRolloutFunctionCallDtoCopyWith<$Res> {
  _$CodexRolloutFunctionCallDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutFunctionCallDto _self;
  final $Res Function(CodexRolloutFunctionCallDto) _then;

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? callId = null,Object? name = null,Object? namespace = freezed,Object? arguments = null,Object? metadata = freezed,}) {
  return _then(CodexRolloutFunctionCallDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,callId: null == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,namespace: freezed == namespace ? _self.namespace : namespace // ignore: cast_nullable_to_non_nullable
as String?,arguments: null == arguments ? _self.arguments : arguments // ignore: cast_nullable_to_non_nullable
as String,metadata: freezed == metadata ? _self.metadata : metadata // ignore: cast_nullable_to_non_nullable
as CodexRolloutItemMetadataDto?,
  ));
}

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutItemMetadataDtoCopyWith<$Res>? get metadata {
    if (_self.metadata == null) {
    return null;
  }

  return $CodexRolloutItemMetadataDtoCopyWith<$Res>(_self.metadata!, (value) {
    return _then(_self.copyWith(metadata: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutFunctionCallOutputDto implements CodexRolloutResponseItemDto {
  const CodexRolloutFunctionCallOutputDto({@JsonKey(name: "call_id") required this.callId, @CodexRolloutOutputConverter() required  List<CodexRolloutContentDto> output,  String? $type}): _output = output,$type = $type ?? 'function_call_output';
  factory CodexRolloutFunctionCallOutputDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutFunctionCallOutputDtoFromJson(json);

@JsonKey(name: "call_id") final  String callId;
 final  List<CodexRolloutContentDto> _output;
@CodexRolloutOutputConverter() List<CodexRolloutContentDto> get output {
  if (_output is EqualUnmodifiableListView) return _output;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_output);
}


@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutFunctionCallOutputDtoCopyWith<CodexRolloutFunctionCallOutputDto> get copyWith => _$CodexRolloutFunctionCallOutputDtoCopyWithImpl<CodexRolloutFunctionCallOutputDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutFunctionCallOutputDto&&(identical(other.callId, callId) || other.callId == callId)&&const DeepCollectionEquality().equals(other.output, _output));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,callId,const DeepCollectionEquality().hash(_output));
}

@override
String toString() {
    return 'CodexRolloutResponseItemDto.functionCallOutput(callId: $callId, output: $output)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutFunctionCallOutputDtoCopyWith<$Res> implements $CodexRolloutResponseItemDtoCopyWith<$Res> {
  factory $CodexRolloutFunctionCallOutputDtoCopyWith(CodexRolloutFunctionCallOutputDto value, $Res Function(CodexRolloutFunctionCallOutputDto) _then) = _$CodexRolloutFunctionCallOutputDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "call_id") String callId,@CodexRolloutOutputConverter() List<CodexRolloutContentDto> output
});




}
/// @nodoc
class _$CodexRolloutFunctionCallOutputDtoCopyWithImpl<$Res>
    implements $CodexRolloutFunctionCallOutputDtoCopyWith<$Res> {
  _$CodexRolloutFunctionCallOutputDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutFunctionCallOutputDto _self;
  final $Res Function(CodexRolloutFunctionCallOutputDto) _then;

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? callId = null,Object? output = null,}) {
  return _then(CodexRolloutFunctionCallOutputDto(
callId: null == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String,output: null == output ? _self._output : output // ignore: cast_nullable_to_non_nullable
as List<CodexRolloutContentDto>,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutCustomToolCallDto implements CodexRolloutResponseItemDto {
  const CodexRolloutCustomToolCallDto({required this.id, @JsonKey(name: "call_id") required this.callId, required this.name, required this.input, @JsonKey(name: "internal_chat_message_metadata_passthrough") required this.metadata,  String? $type}): $type = $type ?? 'custom_tool_call';
  factory CodexRolloutCustomToolCallDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutCustomToolCallDtoFromJson(json);

 final  String? id;
@JsonKey(name: "call_id") final  String callId;
 final  String name;
 final  String input;
@JsonKey(name: "internal_chat_message_metadata_passthrough") final  CodexRolloutItemMetadataDto? metadata;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutCustomToolCallDtoCopyWith<CodexRolloutCustomToolCallDto> get copyWith => _$CodexRolloutCustomToolCallDtoCopyWithImpl<CodexRolloutCustomToolCallDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutCustomToolCallDto&&(identical(other.id, id) || other.id == id)&&(identical(other.callId, callId) || other.callId == callId)&&(identical(other.name, name) || other.name == name)&&(identical(other.input, input) || other.input == input)&&(identical(other.metadata, metadata) || other.metadata == metadata));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,callId,name,input,metadata);
}

@override
String toString() {
    return 'CodexRolloutResponseItemDto.customToolCall(id: $id, callId: $callId, name: $name, input: $input, metadata: $metadata)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutCustomToolCallDtoCopyWith<$Res> implements $CodexRolloutResponseItemDtoCopyWith<$Res> {
  factory $CodexRolloutCustomToolCallDtoCopyWith(CodexRolloutCustomToolCallDto value, $Res Function(CodexRolloutCustomToolCallDto) _then) = _$CodexRolloutCustomToolCallDtoCopyWithImpl;
@useResult
$Res call({
 String? id,@JsonKey(name: "call_id") String callId, String name, String input,@JsonKey(name: "internal_chat_message_metadata_passthrough") CodexRolloutItemMetadataDto? metadata
});


$CodexRolloutItemMetadataDtoCopyWith<$Res>? get metadata;

}
/// @nodoc
class _$CodexRolloutCustomToolCallDtoCopyWithImpl<$Res>
    implements $CodexRolloutCustomToolCallDtoCopyWith<$Res> {
  _$CodexRolloutCustomToolCallDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutCustomToolCallDto _self;
  final $Res Function(CodexRolloutCustomToolCallDto) _then;

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? callId = null,Object? name = null,Object? input = null,Object? metadata = freezed,}) {
  return _then(CodexRolloutCustomToolCallDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,callId: null == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,input: null == input ? _self.input : input // ignore: cast_nullable_to_non_nullable
as String,metadata: freezed == metadata ? _self.metadata : metadata // ignore: cast_nullable_to_non_nullable
as CodexRolloutItemMetadataDto?,
  ));
}

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutItemMetadataDtoCopyWith<$Res>? get metadata {
    if (_self.metadata == null) {
    return null;
  }

  return $CodexRolloutItemMetadataDtoCopyWith<$Res>(_self.metadata!, (value) {
    return _then(_self.copyWith(metadata: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutCustomToolCallOutputDto implements CodexRolloutResponseItemDto {
  const CodexRolloutCustomToolCallOutputDto({@JsonKey(name: "call_id") required this.callId, @CodexRolloutOutputConverter() required  List<CodexRolloutContentDto> output,  String? $type}): _output = output,$type = $type ?? 'custom_tool_call_output';
  factory CodexRolloutCustomToolCallOutputDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutCustomToolCallOutputDtoFromJson(json);

@JsonKey(name: "call_id") final  String callId;
 final  List<CodexRolloutContentDto> _output;
@CodexRolloutOutputConverter() List<CodexRolloutContentDto> get output {
  if (_output is EqualUnmodifiableListView) return _output;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_output);
}


@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutCustomToolCallOutputDtoCopyWith<CodexRolloutCustomToolCallOutputDto> get copyWith => _$CodexRolloutCustomToolCallOutputDtoCopyWithImpl<CodexRolloutCustomToolCallOutputDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutCustomToolCallOutputDto&&(identical(other.callId, callId) || other.callId == callId)&&const DeepCollectionEquality().equals(other.output, _output));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,callId,const DeepCollectionEquality().hash(_output));
}

@override
String toString() {
    return 'CodexRolloutResponseItemDto.customToolCallOutput(callId: $callId, output: $output)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutCustomToolCallOutputDtoCopyWith<$Res> implements $CodexRolloutResponseItemDtoCopyWith<$Res> {
  factory $CodexRolloutCustomToolCallOutputDtoCopyWith(CodexRolloutCustomToolCallOutputDto value, $Res Function(CodexRolloutCustomToolCallOutputDto) _then) = _$CodexRolloutCustomToolCallOutputDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "call_id") String callId,@CodexRolloutOutputConverter() List<CodexRolloutContentDto> output
});




}
/// @nodoc
class _$CodexRolloutCustomToolCallOutputDtoCopyWithImpl<$Res>
    implements $CodexRolloutCustomToolCallOutputDtoCopyWith<$Res> {
  _$CodexRolloutCustomToolCallOutputDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutCustomToolCallOutputDto _self;
  final $Res Function(CodexRolloutCustomToolCallOutputDto) _then;

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? callId = null,Object? output = null,}) {
  return _then(CodexRolloutCustomToolCallOutputDto(
callId: null == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String,output: null == output ? _self._output : output // ignore: cast_nullable_to_non_nullable
as List<CodexRolloutContentDto>,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutWebSearchCallDto implements CodexRolloutResponseItemDto {
  const CodexRolloutWebSearchCallDto({required this.id, required this.action,  String? $type}): $type = $type ?? 'web_search_call';
  factory CodexRolloutWebSearchCallDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutWebSearchCallDtoFromJson(json);

 final  String? id;
 final  CodexRolloutActionDto? action;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutWebSearchCallDtoCopyWith<CodexRolloutWebSearchCallDto> get copyWith => _$CodexRolloutWebSearchCallDtoCopyWithImpl<CodexRolloutWebSearchCallDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutWebSearchCallDto&&(identical(other.id, id) || other.id == id)&&(identical(other.action, action) || other.action == action));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,action);
}

@override
String toString() {
    return 'CodexRolloutResponseItemDto.webSearchCall(id: $id, action: $action)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutWebSearchCallDtoCopyWith<$Res> implements $CodexRolloutResponseItemDtoCopyWith<$Res> {
  factory $CodexRolloutWebSearchCallDtoCopyWith(CodexRolloutWebSearchCallDto value, $Res Function(CodexRolloutWebSearchCallDto) _then) = _$CodexRolloutWebSearchCallDtoCopyWithImpl;
@useResult
$Res call({
 String? id, CodexRolloutActionDto? action
});


$CodexRolloutActionDtoCopyWith<$Res>? get action;

}
/// @nodoc
class _$CodexRolloutWebSearchCallDtoCopyWithImpl<$Res>
    implements $CodexRolloutWebSearchCallDtoCopyWith<$Res> {
  _$CodexRolloutWebSearchCallDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutWebSearchCallDto _self;
  final $Res Function(CodexRolloutWebSearchCallDto) _then;

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? action = freezed,}) {
  return _then(CodexRolloutWebSearchCallDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as CodexRolloutActionDto?,
  ));
}

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRolloutActionDtoCopyWith<$Res>? get action {
    if (_self.action == null) {
    return null;
  }

  return $CodexRolloutActionDtoCopyWith<$Res>(_self.action!, (value) {
    return _then(_self.copyWith(action: value));
  });
}
}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutImageGenerationDto implements CodexRolloutResponseItemDto {
  const CodexRolloutImageGenerationDto({required this.id, @JsonKey(unknownEnumValue: CodexRolloutImageGenerationStatus.unknown) required this.status, required this.result,  String? $type}): $type = $type ?? 'image_generation_call';
  factory CodexRolloutImageGenerationDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutImageGenerationDtoFromJson(json);

 final  String? id;
@JsonKey(unknownEnumValue: CodexRolloutImageGenerationStatus.unknown) final  CodexRolloutImageGenerationStatus status;
 final  String result;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutImageGenerationDtoCopyWith<CodexRolloutImageGenerationDto> get copyWith => _$CodexRolloutImageGenerationDtoCopyWithImpl<CodexRolloutImageGenerationDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutImageGenerationDto&&(identical(other.id, id) || other.id == id)&&(identical(other.status, status) || other.status == status)&&(identical(other.result, result) || other.result == result));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,status,result);
}

@override
String toString() {
    return 'CodexRolloutResponseItemDto.imageGeneration(id: $id, status: $status, result: $result)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutImageGenerationDtoCopyWith<$Res> implements $CodexRolloutResponseItemDtoCopyWith<$Res> {
  factory $CodexRolloutImageGenerationDtoCopyWith(CodexRolloutImageGenerationDto value, $Res Function(CodexRolloutImageGenerationDto) _then) = _$CodexRolloutImageGenerationDtoCopyWithImpl;
@useResult
$Res call({
 String? id,@JsonKey(unknownEnumValue: CodexRolloutImageGenerationStatus.unknown) CodexRolloutImageGenerationStatus status, String result
});




}
/// @nodoc
class _$CodexRolloutImageGenerationDtoCopyWithImpl<$Res>
    implements $CodexRolloutImageGenerationDtoCopyWith<$Res> {
  _$CodexRolloutImageGenerationDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutImageGenerationDto _self;
  final $Res Function(CodexRolloutImageGenerationDto) _then;

/// Create a copy of CodexRolloutResponseItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? status = null,Object? result = null,}) {
  return _then(CodexRolloutImageGenerationDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CodexRolloutImageGenerationStatus,result: null == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutUnknownResponseItemDto implements CodexRolloutResponseItemDto {
  const CodexRolloutUnknownResponseItemDto({ String? $type}): $type = $type ?? 'unknown';
  factory CodexRolloutUnknownResponseItemDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutUnknownResponseItemDtoFromJson(json);



@JsonKey(name: 'type')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutUnknownResponseItemDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexRolloutResponseItemDto.unknown()';
}


}




CodexRolloutAgentMessageContentDto _$CodexRolloutAgentMessageContentDtoFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'input_text':
          return CodexRolloutAgentMessageInputTextDto.fromJson(
            json
          );
                case 'encrypted_content':
          return CodexRolloutAgentMessageEncryptedContentDto.fromJson(
            json
          );
        
          default:
            return CodexRolloutUnknownAgentMessageContentDto.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$CodexRolloutAgentMessageContentDto {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutAgentMessageContentDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexRolloutAgentMessageContentDto()';
}


}

/// @nodoc
class $CodexRolloutAgentMessageContentDtoCopyWith<$Res>  {
$CodexRolloutAgentMessageContentDtoCopyWith(CodexRolloutAgentMessageContentDto _, $Res Function(CodexRolloutAgentMessageContentDto) __);
}



/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutAgentMessageInputTextDto implements CodexRolloutAgentMessageContentDto {
  const CodexRolloutAgentMessageInputTextDto({required this.text,  String? $type}): $type = $type ?? 'input_text';
  factory CodexRolloutAgentMessageInputTextDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutAgentMessageInputTextDtoFromJson(json);

 final  String text;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutAgentMessageContentDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutAgentMessageInputTextDtoCopyWith<CodexRolloutAgentMessageInputTextDto> get copyWith => _$CodexRolloutAgentMessageInputTextDtoCopyWithImpl<CodexRolloutAgentMessageInputTextDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutAgentMessageInputTextDto&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,text);
}

@override
String toString() {
    return 'CodexRolloutAgentMessageContentDto.inputText(text: $text)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutAgentMessageInputTextDtoCopyWith<$Res> implements $CodexRolloutAgentMessageContentDtoCopyWith<$Res> {
  factory $CodexRolloutAgentMessageInputTextDtoCopyWith(CodexRolloutAgentMessageInputTextDto value, $Res Function(CodexRolloutAgentMessageInputTextDto) _then) = _$CodexRolloutAgentMessageInputTextDtoCopyWithImpl;
@useResult
$Res call({
 String text
});




}
/// @nodoc
class _$CodexRolloutAgentMessageInputTextDtoCopyWithImpl<$Res>
    implements $CodexRolloutAgentMessageInputTextDtoCopyWith<$Res> {
  _$CodexRolloutAgentMessageInputTextDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutAgentMessageInputTextDto _self;
  final $Res Function(CodexRolloutAgentMessageInputTextDto) _then;

/// Create a copy of CodexRolloutAgentMessageContentDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? text = null,}) {
  return _then(CodexRolloutAgentMessageInputTextDto(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutAgentMessageEncryptedContentDto implements CodexRolloutAgentMessageContentDto {
  const CodexRolloutAgentMessageEncryptedContentDto({ String? $type}): $type = $type ?? 'encrypted_content';
  factory CodexRolloutAgentMessageEncryptedContentDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutAgentMessageEncryptedContentDtoFromJson(json);



@JsonKey(name: 'type')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutAgentMessageEncryptedContentDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexRolloutAgentMessageContentDto.encrypted()';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class CodexRolloutUnknownAgentMessageContentDto implements CodexRolloutAgentMessageContentDto {
  const CodexRolloutUnknownAgentMessageContentDto({ String? $type}): $type = $type ?? 'unknown';
  factory CodexRolloutUnknownAgentMessageContentDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutUnknownAgentMessageContentDtoFromJson(json);



@JsonKey(name: 'type')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutUnknownAgentMessageContentDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexRolloutAgentMessageContentDto.unknown()';
}


}




CodexRolloutContentDto _$CodexRolloutContentDtoFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'input_text':
          return CodexRolloutInputTextDto.fromJson(
            json
          );
                case 'output_text':
          return CodexRolloutOutputTextDto.fromJson(
            json
          );
                case 'summary_text':
          return CodexRolloutSummaryTextDto.fromJson(
            json
          );
                case 'input_image':
          return CodexRolloutInputImageDto.fromJson(
            json
          );
        
          default:
            return CodexRolloutUnknownContentDto.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$CodexRolloutContentDto {



  /// Serializes this CodexRolloutContentDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutContentDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexRolloutContentDto()';
}


}

/// @nodoc
class $CodexRolloutContentDtoCopyWith<$Res>  {
$CodexRolloutContentDtoCopyWith(CodexRolloutContentDto _, $Res Function(CodexRolloutContentDto) __);
}



/// @nodoc
@JsonSerializable()

class CodexRolloutInputTextDto implements CodexRolloutContentDto {
  const CodexRolloutInputTextDto({required this.text,  String? $type}): $type = $type ?? 'input_text';
  factory CodexRolloutInputTextDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutInputTextDtoFromJson(json);

 final  String text;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutContentDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutInputTextDtoCopyWith<CodexRolloutInputTextDto> get copyWith => _$CodexRolloutInputTextDtoCopyWithImpl<CodexRolloutInputTextDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CodexRolloutInputTextDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutInputTextDto&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,text);
}

@override
String toString() {
    return 'CodexRolloutContentDto.inputText(text: $text)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutInputTextDtoCopyWith<$Res> implements $CodexRolloutContentDtoCopyWith<$Res> {
  factory $CodexRolloutInputTextDtoCopyWith(CodexRolloutInputTextDto value, $Res Function(CodexRolloutInputTextDto) _then) = _$CodexRolloutInputTextDtoCopyWithImpl;
@useResult
$Res call({
 String text
});




}
/// @nodoc
class _$CodexRolloutInputTextDtoCopyWithImpl<$Res>
    implements $CodexRolloutInputTextDtoCopyWith<$Res> {
  _$CodexRolloutInputTextDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutInputTextDto _self;
  final $Res Function(CodexRolloutInputTextDto) _then;

/// Create a copy of CodexRolloutContentDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? text = null,}) {
  return _then(CodexRolloutInputTextDto(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class CodexRolloutOutputTextDto implements CodexRolloutContentDto {
  const CodexRolloutOutputTextDto({required this.text,  String? $type}): $type = $type ?? 'output_text';
  factory CodexRolloutOutputTextDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutOutputTextDtoFromJson(json);

 final  String text;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutContentDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutOutputTextDtoCopyWith<CodexRolloutOutputTextDto> get copyWith => _$CodexRolloutOutputTextDtoCopyWithImpl<CodexRolloutOutputTextDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CodexRolloutOutputTextDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutOutputTextDto&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,text);
}

@override
String toString() {
    return 'CodexRolloutContentDto.outputText(text: $text)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutOutputTextDtoCopyWith<$Res> implements $CodexRolloutContentDtoCopyWith<$Res> {
  factory $CodexRolloutOutputTextDtoCopyWith(CodexRolloutOutputTextDto value, $Res Function(CodexRolloutOutputTextDto) _then) = _$CodexRolloutOutputTextDtoCopyWithImpl;
@useResult
$Res call({
 String text
});




}
/// @nodoc
class _$CodexRolloutOutputTextDtoCopyWithImpl<$Res>
    implements $CodexRolloutOutputTextDtoCopyWith<$Res> {
  _$CodexRolloutOutputTextDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutOutputTextDto _self;
  final $Res Function(CodexRolloutOutputTextDto) _then;

/// Create a copy of CodexRolloutContentDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? text = null,}) {
  return _then(CodexRolloutOutputTextDto(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class CodexRolloutSummaryTextDto implements CodexRolloutContentDto {
  const CodexRolloutSummaryTextDto({required this.text,  String? $type}): $type = $type ?? 'summary_text';
  factory CodexRolloutSummaryTextDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutSummaryTextDtoFromJson(json);

 final  String text;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutContentDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutSummaryTextDtoCopyWith<CodexRolloutSummaryTextDto> get copyWith => _$CodexRolloutSummaryTextDtoCopyWithImpl<CodexRolloutSummaryTextDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CodexRolloutSummaryTextDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutSummaryTextDto&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,text);
}

@override
String toString() {
    return 'CodexRolloutContentDto.summaryText(text: $text)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutSummaryTextDtoCopyWith<$Res> implements $CodexRolloutContentDtoCopyWith<$Res> {
  factory $CodexRolloutSummaryTextDtoCopyWith(CodexRolloutSummaryTextDto value, $Res Function(CodexRolloutSummaryTextDto) _then) = _$CodexRolloutSummaryTextDtoCopyWithImpl;
@useResult
$Res call({
 String text
});




}
/// @nodoc
class _$CodexRolloutSummaryTextDtoCopyWithImpl<$Res>
    implements $CodexRolloutSummaryTextDtoCopyWith<$Res> {
  _$CodexRolloutSummaryTextDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutSummaryTextDto _self;
  final $Res Function(CodexRolloutSummaryTextDto) _then;

/// Create a copy of CodexRolloutContentDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? text = null,}) {
  return _then(CodexRolloutSummaryTextDto(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class CodexRolloutInputImageDto implements CodexRolloutContentDto {
  const CodexRolloutInputImageDto({@JsonKey(name: "image_url") required this.imageUrl,  String? $type}): $type = $type ?? 'input_image';
  factory CodexRolloutInputImageDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutInputImageDtoFromJson(json);

@JsonKey(name: "image_url") final  String imageUrl;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexRolloutContentDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutInputImageDtoCopyWith<CodexRolloutInputImageDto> get copyWith => _$CodexRolloutInputImageDtoCopyWithImpl<CodexRolloutInputImageDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CodexRolloutInputImageDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutInputImageDto&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,imageUrl);
}

@override
String toString() {
    return 'CodexRolloutContentDto.inputImage(imageUrl: $imageUrl)';
}


}

/// @nodoc
abstract mixin class $CodexRolloutInputImageDtoCopyWith<$Res> implements $CodexRolloutContentDtoCopyWith<$Res> {
  factory $CodexRolloutInputImageDtoCopyWith(CodexRolloutInputImageDto value, $Res Function(CodexRolloutInputImageDto) _then) = _$CodexRolloutInputImageDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "image_url") String imageUrl
});




}
/// @nodoc
class _$CodexRolloutInputImageDtoCopyWithImpl<$Res>
    implements $CodexRolloutInputImageDtoCopyWith<$Res> {
  _$CodexRolloutInputImageDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutInputImageDto _self;
  final $Res Function(CodexRolloutInputImageDto) _then;

/// Create a copy of CodexRolloutContentDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? imageUrl = null,}) {
  return _then(CodexRolloutInputImageDto(
imageUrl: null == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class CodexRolloutUnknownContentDto implements CodexRolloutContentDto {
  const CodexRolloutUnknownContentDto({ String? $type}): $type = $type ?? 'unknown';
  factory CodexRolloutUnknownContentDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutUnknownContentDtoFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$CodexRolloutUnknownContentDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutUnknownContentDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexRolloutContentDto.unknown()';
}


}





/// @nodoc
mixin _$CodexRolloutActionDto {

 String? get query;
/// Create a copy of CodexRolloutActionDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRolloutActionDtoCopyWith<CodexRolloutActionDto> get copyWith => _$CodexRolloutActionDtoCopyWithImpl<CodexRolloutActionDto>(this as CodexRolloutActionDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexRolloutActionDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRolloutActionDto&&(identical(other.query, _this.query) || other.query == _this.query));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexRolloutActionDto;
  return Object.hash(runtimeType,_this.query);
}

@override
String toString() {
  final _this = this as CodexRolloutActionDto;
  return 'CodexRolloutActionDto(query: ${_this.query})';
}


}

/// @nodoc
abstract mixin class $CodexRolloutActionDtoCopyWith<$Res>  {
  factory $CodexRolloutActionDtoCopyWith(CodexRolloutActionDto value, $Res Function(CodexRolloutActionDto) _then) = _$CodexRolloutActionDtoCopyWithImpl;
@useResult
$Res call({
 String? query
});




}
/// @nodoc
class _$CodexRolloutActionDtoCopyWithImpl<$Res>
    implements $CodexRolloutActionDtoCopyWith<$Res> {
  _$CodexRolloutActionDtoCopyWithImpl(this._self, this._then);

  final CodexRolloutActionDto _self;
  final $Res Function(CodexRolloutActionDto) _then;

/// Create a copy of CodexRolloutActionDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? query = freezed,}) {
  return _then(CodexRolloutActionDto(
query: freezed == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexRolloutActionDto implements CodexRolloutActionDto {
  const _CodexRolloutActionDto({required this.query});
  factory _CodexRolloutActionDto.fromJson(Map<String, dynamic> json) => _$CodexRolloutActionDtoFromJson(json);

@override final  String? query;

/// Create a copy of CodexRolloutActionDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexRolloutActionDtoCopyWith<_CodexRolloutActionDto> get copyWith => __$CodexRolloutActionDtoCopyWithImpl<_CodexRolloutActionDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexRolloutActionDto&&(identical(other.query, query) || other.query == query));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,query);
}

@override
String toString() {
    return 'CodexRolloutActionDto(query: $query)';
}


}

/// @nodoc
abstract mixin class _$CodexRolloutActionDtoCopyWith<$Res> implements $CodexRolloutActionDtoCopyWith<$Res> {
  factory _$CodexRolloutActionDtoCopyWith(_CodexRolloutActionDto value, $Res Function(_CodexRolloutActionDto) _then) = __$CodexRolloutActionDtoCopyWithImpl;
@override @useResult
$Res call({
 String? query
});




}
/// @nodoc
class __$CodexRolloutActionDtoCopyWithImpl<$Res>
    implements _$CodexRolloutActionDtoCopyWith<$Res> {
  __$CodexRolloutActionDtoCopyWithImpl(this._self, this._then);

  final _CodexRolloutActionDto _self;
  final $Res Function(_CodexRolloutActionDto) _then;

/// Create a copy of CodexRolloutActionDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? query = freezed,}) {
  return _then(_CodexRolloutActionDto(
query: freezed == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$CodexToolArgumentsDto {

 Object? get cmd; Object? get command; Object? get path;@JsonKey(name: "file_path") Object? get filePath; Object? get query;@JsonKey(name: "cell_id") Object? get cellId;@JsonKey(fromJson: _stringOrNull) String? get message;@JsonKey(name: "agent_type", fromJson: _stringOrNull) String? get agentType; Object? get targets;
/// Create a copy of CodexToolArgumentsDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexToolArgumentsDtoCopyWith<CodexToolArgumentsDto> get copyWith => _$CodexToolArgumentsDtoCopyWithImpl<CodexToolArgumentsDto>(this as CodexToolArgumentsDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexToolArgumentsDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexToolArgumentsDto&&const DeepCollectionEquality().equals(other.cmd, _this.cmd)&&const DeepCollectionEquality().equals(other.command, _this.command)&&const DeepCollectionEquality().equals(other.path, _this.path)&&const DeepCollectionEquality().equals(other.filePath, _this.filePath)&&const DeepCollectionEquality().equals(other.query, _this.query)&&const DeepCollectionEquality().equals(other.cellId, _this.cellId)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.agentType, _this.agentType) || other.agentType == _this.agentType)&&const DeepCollectionEquality().equals(other.targets, _this.targets));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexToolArgumentsDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.cmd),const DeepCollectionEquality().hash(_this.command),const DeepCollectionEquality().hash(_this.path),const DeepCollectionEquality().hash(_this.filePath),const DeepCollectionEquality().hash(_this.query),const DeepCollectionEquality().hash(_this.cellId),_this.message,_this.agentType,const DeepCollectionEquality().hash(_this.targets));
}

@override
String toString() {
  final _this = this as CodexToolArgumentsDto;
  return 'CodexToolArgumentsDto(cmd: ${_this.cmd}, command: ${_this.command}, path: ${_this.path}, filePath: ${_this.filePath}, query: ${_this.query}, cellId: ${_this.cellId}, message: ${_this.message}, agentType: ${_this.agentType}, targets: ${_this.targets})';
}


}

/// @nodoc
abstract mixin class $CodexToolArgumentsDtoCopyWith<$Res>  {
  factory $CodexToolArgumentsDtoCopyWith(CodexToolArgumentsDto value, $Res Function(CodexToolArgumentsDto) _then) = _$CodexToolArgumentsDtoCopyWithImpl;
@useResult
$Res call({
 Object? cmd, Object? command, Object? path,@JsonKey(name: "file_path") Object? filePath, Object? query,@JsonKey(name: "cell_id") Object? cellId,@JsonKey(fromJson: _stringOrNull) String? message,@JsonKey(name: "agent_type", fromJson: _stringOrNull) String? agentType, Object? targets
});




}
/// @nodoc
class _$CodexToolArgumentsDtoCopyWithImpl<$Res>
    implements $CodexToolArgumentsDtoCopyWith<$Res> {
  _$CodexToolArgumentsDtoCopyWithImpl(this._self, this._then);

  final CodexToolArgumentsDto _self;
  final $Res Function(CodexToolArgumentsDto) _then;

/// Create a copy of CodexToolArgumentsDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? cmd = freezed,Object? command = freezed,Object? path = freezed,Object? filePath = freezed,Object? query = freezed,Object? cellId = freezed,Object? message = freezed,Object? agentType = freezed,Object? targets = freezed,}) {
  return _then(CodexToolArgumentsDto(
cmd: freezed == cmd ? _self.cmd : cmd ,command: freezed == command ? _self.command : command ,path: freezed == path ? _self.path : path ,filePath: freezed == filePath ? _self.filePath : filePath ,query: freezed == query ? _self.query : query ,cellId: freezed == cellId ? _self.cellId : cellId ,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,agentType: freezed == agentType ? _self.agentType : agentType // ignore: cast_nullable_to_non_nullable
as String?,targets: freezed == targets ? _self.targets : targets ,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexToolArgumentsDto implements CodexToolArgumentsDto {
  const _CodexToolArgumentsDto({required this.cmd, required this.command, required this.path, @JsonKey(name: "file_path") required this.filePath, required this.query, @JsonKey(name: "cell_id") required this.cellId, @JsonKey(fromJson: _stringOrNull) required this.message, @JsonKey(name: "agent_type", fromJson: _stringOrNull) required this.agentType, required this.targets});
  factory _CodexToolArgumentsDto.fromJson(Map<String, dynamic> json) => _$CodexToolArgumentsDtoFromJson(json);

@override final  Object? cmd;
@override final  Object? command;
@override final  Object? path;
@override@JsonKey(name: "file_path") final  Object? filePath;
@override final  Object? query;
@override@JsonKey(name: "cell_id") final  Object? cellId;
@override@JsonKey(fromJson: _stringOrNull) final  String? message;
@override@JsonKey(name: "agent_type", fromJson: _stringOrNull) final  String? agentType;
@override final  Object? targets;

/// Create a copy of CodexToolArgumentsDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexToolArgumentsDtoCopyWith<_CodexToolArgumentsDto> get copyWith => __$CodexToolArgumentsDtoCopyWithImpl<_CodexToolArgumentsDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexToolArgumentsDto&&const DeepCollectionEquality().equals(other.cmd, cmd)&&const DeepCollectionEquality().equals(other.command, command)&&const DeepCollectionEquality().equals(other.path, path)&&const DeepCollectionEquality().equals(other.filePath, filePath)&&const DeepCollectionEquality().equals(other.query, query)&&const DeepCollectionEquality().equals(other.cellId, cellId)&&(identical(other.message, message) || other.message == message)&&(identical(other.agentType, agentType) || other.agentType == agentType)&&const DeepCollectionEquality().equals(other.targets, targets));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(cmd),const DeepCollectionEquality().hash(command),const DeepCollectionEquality().hash(path),const DeepCollectionEquality().hash(filePath),const DeepCollectionEquality().hash(query),const DeepCollectionEquality().hash(cellId),message,agentType,const DeepCollectionEquality().hash(targets));
}

@override
String toString() {
    return 'CodexToolArgumentsDto(cmd: $cmd, command: $command, path: $path, filePath: $filePath, query: $query, cellId: $cellId, message: $message, agentType: $agentType, targets: $targets)';
}


}

/// @nodoc
abstract mixin class _$CodexToolArgumentsDtoCopyWith<$Res> implements $CodexToolArgumentsDtoCopyWith<$Res> {
  factory _$CodexToolArgumentsDtoCopyWith(_CodexToolArgumentsDto value, $Res Function(_CodexToolArgumentsDto) _then) = __$CodexToolArgumentsDtoCopyWithImpl;
@override @useResult
$Res call({
 Object? cmd, Object? command, Object? path,@JsonKey(name: "file_path") Object? filePath, Object? query,@JsonKey(name: "cell_id") Object? cellId,@JsonKey(fromJson: _stringOrNull) String? message,@JsonKey(name: "agent_type", fromJson: _stringOrNull) String? agentType, Object? targets
});




}
/// @nodoc
class __$CodexToolArgumentsDtoCopyWithImpl<$Res>
    implements _$CodexToolArgumentsDtoCopyWith<$Res> {
  __$CodexToolArgumentsDtoCopyWithImpl(this._self, this._then);

  final _CodexToolArgumentsDto _self;
  final $Res Function(_CodexToolArgumentsDto) _then;

/// Create a copy of CodexToolArgumentsDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? cmd = freezed,Object? command = freezed,Object? path = freezed,Object? filePath = freezed,Object? query = freezed,Object? cellId = freezed,Object? message = freezed,Object? agentType = freezed,Object? targets = freezed,}) {
  return _then(_CodexToolArgumentsDto(
cmd: freezed == cmd ? _self.cmd : cmd ,command: freezed == command ? _self.command : command ,path: freezed == path ? _self.path : path ,filePath: freezed == filePath ? _self.filePath : filePath ,query: freezed == query ? _self.query : query ,cellId: freezed == cellId ? _self.cellId : cellId ,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,agentType: freezed == agentType ? _self.agentType : agentType // ignore: cast_nullable_to_non_nullable
as String?,targets: freezed == targets ? _self.targets : targets ,
  ));
}


}

// dart format on
