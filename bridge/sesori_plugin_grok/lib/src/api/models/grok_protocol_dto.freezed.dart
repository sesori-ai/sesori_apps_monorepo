// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'grok_protocol_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GrokSubagentCancelRequestDto {

 String get subagentId;
/// Create a copy of GrokSubagentCancelRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrokSubagentCancelRequestDtoCopyWith<GrokSubagentCancelRequestDto> get copyWith => _$GrokSubagentCancelRequestDtoCopyWithImpl<GrokSubagentCancelRequestDto>(this as GrokSubagentCancelRequestDto, _$identity);

  /// Serializes this GrokSubagentCancelRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GrokSubagentCancelRequestDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GrokSubagentCancelRequestDto&&(identical(other.subagentId, _this.subagentId) || other.subagentId == _this.subagentId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GrokSubagentCancelRequestDto;
  return Object.hash(runtimeType,_this.subagentId);
}

@override
String toString() {
  final _this = this as GrokSubagentCancelRequestDto;
  return 'GrokSubagentCancelRequestDto(subagentId: ${_this.subagentId})';
}


}

/// @nodoc
abstract mixin class $GrokSubagentCancelRequestDtoCopyWith<$Res>  {
  factory $GrokSubagentCancelRequestDtoCopyWith(GrokSubagentCancelRequestDto value, $Res Function(GrokSubagentCancelRequestDto) _then) = _$GrokSubagentCancelRequestDtoCopyWithImpl;
@useResult
$Res call({
 String subagentId
});




}
/// @nodoc
class _$GrokSubagentCancelRequestDtoCopyWithImpl<$Res>
    implements $GrokSubagentCancelRequestDtoCopyWith<$Res> {
  _$GrokSubagentCancelRequestDtoCopyWithImpl(this._self, this._then);

  final GrokSubagentCancelRequestDto _self;
  final $Res Function(GrokSubagentCancelRequestDto) _then;

/// Create a copy of GrokSubagentCancelRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? subagentId = null,}) {
  return _then(GrokSubagentCancelRequestDto(
subagentId: null == subagentId ? _self.subagentId : subagentId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _GrokSubagentCancelRequestDto implements GrokSubagentCancelRequestDto {
  const _GrokSubagentCancelRequestDto({required this.subagentId});
  factory _GrokSubagentCancelRequestDto.fromJson(Map<String, dynamic> json) => _$GrokSubagentCancelRequestDtoFromJson(json);

@override final  String subagentId;

/// Create a copy of GrokSubagentCancelRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GrokSubagentCancelRequestDtoCopyWith<_GrokSubagentCancelRequestDto> get copyWith => __$GrokSubagentCancelRequestDtoCopyWithImpl<_GrokSubagentCancelRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GrokSubagentCancelRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GrokSubagentCancelRequestDto&&(identical(other.subagentId, subagentId) || other.subagentId == subagentId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,subagentId);
}

@override
String toString() {
    return 'GrokSubagentCancelRequestDto(subagentId: $subagentId)';
}


}

/// @nodoc
abstract mixin class _$GrokSubagentCancelRequestDtoCopyWith<$Res> implements $GrokSubagentCancelRequestDtoCopyWith<$Res> {
  factory _$GrokSubagentCancelRequestDtoCopyWith(_GrokSubagentCancelRequestDto value, $Res Function(_GrokSubagentCancelRequestDto) _then) = __$GrokSubagentCancelRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String subagentId
});




}
/// @nodoc
class __$GrokSubagentCancelRequestDtoCopyWithImpl<$Res>
    implements _$GrokSubagentCancelRequestDtoCopyWith<$Res> {
  __$GrokSubagentCancelRequestDtoCopyWithImpl(this._self, this._then);

  final _GrokSubagentCancelRequestDto _self;
  final $Res Function(_GrokSubagentCancelRequestDto) _then;

/// Create a copy of GrokSubagentCancelRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? subagentId = null,}) {
  return _then(_GrokSubagentCancelRequestDto(
subagentId: null == subagentId ? _self.subagentId : subagentId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$GrokSubagentCancelOutcomeDto {

@JsonKey(unknownEnumValue: GrokSubagentCancelOutcomeKind.unknown) GrokSubagentCancelOutcomeKind get kind;@JsonKey(unknownEnumValue: GrokSubagentStatus.unknown) GrokSubagentStatus? get status;
/// Create a copy of GrokSubagentCancelOutcomeDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrokSubagentCancelOutcomeDtoCopyWith<GrokSubagentCancelOutcomeDto> get copyWith => _$GrokSubagentCancelOutcomeDtoCopyWithImpl<GrokSubagentCancelOutcomeDto>(this as GrokSubagentCancelOutcomeDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GrokSubagentCancelOutcomeDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GrokSubagentCancelOutcomeDto&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.status, _this.status) || other.status == _this.status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GrokSubagentCancelOutcomeDto;
  return Object.hash(runtimeType,_this.kind,_this.status);
}

@override
String toString() {
  final _this = this as GrokSubagentCancelOutcomeDto;
  return 'GrokSubagentCancelOutcomeDto(kind: ${_this.kind}, status: ${_this.status})';
}


}

/// @nodoc
abstract mixin class $GrokSubagentCancelOutcomeDtoCopyWith<$Res>  {
  factory $GrokSubagentCancelOutcomeDtoCopyWith(GrokSubagentCancelOutcomeDto value, $Res Function(GrokSubagentCancelOutcomeDto) _then) = _$GrokSubagentCancelOutcomeDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: GrokSubagentCancelOutcomeKind.unknown) GrokSubagentCancelOutcomeKind kind,@JsonKey(unknownEnumValue: GrokSubagentStatus.unknown) GrokSubagentStatus? status
});




}
/// @nodoc
class _$GrokSubagentCancelOutcomeDtoCopyWithImpl<$Res>
    implements $GrokSubagentCancelOutcomeDtoCopyWith<$Res> {
  _$GrokSubagentCancelOutcomeDtoCopyWithImpl(this._self, this._then);

  final GrokSubagentCancelOutcomeDto _self;
  final $Res Function(GrokSubagentCancelOutcomeDto) _then;

/// Create a copy of GrokSubagentCancelOutcomeDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? status = freezed,}) {
  return _then(GrokSubagentCancelOutcomeDto(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as GrokSubagentCancelOutcomeKind,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GrokSubagentStatus?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GrokSubagentCancelOutcomeDto implements GrokSubagentCancelOutcomeDto {
  const _GrokSubagentCancelOutcomeDto({@JsonKey(unknownEnumValue: GrokSubagentCancelOutcomeKind.unknown) required this.kind, @JsonKey(unknownEnumValue: GrokSubagentStatus.unknown) required this.status});
  factory _GrokSubagentCancelOutcomeDto.fromJson(Map<String, dynamic> json) => _$GrokSubagentCancelOutcomeDtoFromJson(json);

@override@JsonKey(unknownEnumValue: GrokSubagentCancelOutcomeKind.unknown) final  GrokSubagentCancelOutcomeKind kind;
@override@JsonKey(unknownEnumValue: GrokSubagentStatus.unknown) final  GrokSubagentStatus? status;

/// Create a copy of GrokSubagentCancelOutcomeDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GrokSubagentCancelOutcomeDtoCopyWith<_GrokSubagentCancelOutcomeDto> get copyWith => __$GrokSubagentCancelOutcomeDtoCopyWithImpl<_GrokSubagentCancelOutcomeDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GrokSubagentCancelOutcomeDto&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,kind,status);
}

@override
String toString() {
    return 'GrokSubagentCancelOutcomeDto(kind: $kind, status: $status)';
}


}

/// @nodoc
abstract mixin class _$GrokSubagentCancelOutcomeDtoCopyWith<$Res> implements $GrokSubagentCancelOutcomeDtoCopyWith<$Res> {
  factory _$GrokSubagentCancelOutcomeDtoCopyWith(_GrokSubagentCancelOutcomeDto value, $Res Function(_GrokSubagentCancelOutcomeDto) _then) = __$GrokSubagentCancelOutcomeDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: GrokSubagentCancelOutcomeKind.unknown) GrokSubagentCancelOutcomeKind kind,@JsonKey(unknownEnumValue: GrokSubagentStatus.unknown) GrokSubagentStatus? status
});




}
/// @nodoc
class __$GrokSubagentCancelOutcomeDtoCopyWithImpl<$Res>
    implements _$GrokSubagentCancelOutcomeDtoCopyWith<$Res> {
  __$GrokSubagentCancelOutcomeDtoCopyWithImpl(this._self, this._then);

  final _GrokSubagentCancelOutcomeDto _self;
  final $Res Function(_GrokSubagentCancelOutcomeDto) _then;

/// Create a copy of GrokSubagentCancelOutcomeDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? status = freezed,}) {
  return _then(_GrokSubagentCancelOutcomeDto(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as GrokSubagentCancelOutcomeKind,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GrokSubagentStatus?,
  ));
}


}


/// @nodoc
mixin _$GrokSubagentCancelResponseEnvelopeDto {

 GrokSubagentCancelResponseDto get result;
/// Create a copy of GrokSubagentCancelResponseEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrokSubagentCancelResponseEnvelopeDtoCopyWith<GrokSubagentCancelResponseEnvelopeDto> get copyWith => _$GrokSubagentCancelResponseEnvelopeDtoCopyWithImpl<GrokSubagentCancelResponseEnvelopeDto>(this as GrokSubagentCancelResponseEnvelopeDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GrokSubagentCancelResponseEnvelopeDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GrokSubagentCancelResponseEnvelopeDto&&(identical(other.result, _this.result) || other.result == _this.result));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GrokSubagentCancelResponseEnvelopeDto;
  return Object.hash(runtimeType,_this.result);
}

@override
String toString() {
  final _this = this as GrokSubagentCancelResponseEnvelopeDto;
  return 'GrokSubagentCancelResponseEnvelopeDto(result: ${_this.result})';
}


}

/// @nodoc
abstract mixin class $GrokSubagentCancelResponseEnvelopeDtoCopyWith<$Res>  {
  factory $GrokSubagentCancelResponseEnvelopeDtoCopyWith(GrokSubagentCancelResponseEnvelopeDto value, $Res Function(GrokSubagentCancelResponseEnvelopeDto) _then) = _$GrokSubagentCancelResponseEnvelopeDtoCopyWithImpl;
@useResult
$Res call({
 GrokSubagentCancelResponseDto result
});


$GrokSubagentCancelResponseDtoCopyWith<$Res> get result;

}
/// @nodoc
class _$GrokSubagentCancelResponseEnvelopeDtoCopyWithImpl<$Res>
    implements $GrokSubagentCancelResponseEnvelopeDtoCopyWith<$Res> {
  _$GrokSubagentCancelResponseEnvelopeDtoCopyWithImpl(this._self, this._then);

  final GrokSubagentCancelResponseEnvelopeDto _self;
  final $Res Function(GrokSubagentCancelResponseEnvelopeDto) _then;

/// Create a copy of GrokSubagentCancelResponseEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? result = null,}) {
  return _then(GrokSubagentCancelResponseEnvelopeDto(
result: null == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as GrokSubagentCancelResponseDto,
  ));
}
/// Create a copy of GrokSubagentCancelResponseEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokSubagentCancelResponseDtoCopyWith<$Res> get result {
  
  return $GrokSubagentCancelResponseDtoCopyWith<$Res>(_self.result, (value) {
    return _then(_self.copyWith(result: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GrokSubagentCancelResponseEnvelopeDto implements GrokSubagentCancelResponseEnvelopeDto {
  const _GrokSubagentCancelResponseEnvelopeDto({required this.result});
  factory _GrokSubagentCancelResponseEnvelopeDto.fromJson(Map<String, dynamic> json) => _$GrokSubagentCancelResponseEnvelopeDtoFromJson(json);

@override final  GrokSubagentCancelResponseDto result;

/// Create a copy of GrokSubagentCancelResponseEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GrokSubagentCancelResponseEnvelopeDtoCopyWith<_GrokSubagentCancelResponseEnvelopeDto> get copyWith => __$GrokSubagentCancelResponseEnvelopeDtoCopyWithImpl<_GrokSubagentCancelResponseEnvelopeDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GrokSubagentCancelResponseEnvelopeDto&&(identical(other.result, result) || other.result == result));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,result);
}

@override
String toString() {
    return 'GrokSubagentCancelResponseEnvelopeDto(result: $result)';
}


}

/// @nodoc
abstract mixin class _$GrokSubagentCancelResponseEnvelopeDtoCopyWith<$Res> implements $GrokSubagentCancelResponseEnvelopeDtoCopyWith<$Res> {
  factory _$GrokSubagentCancelResponseEnvelopeDtoCopyWith(_GrokSubagentCancelResponseEnvelopeDto value, $Res Function(_GrokSubagentCancelResponseEnvelopeDto) _then) = __$GrokSubagentCancelResponseEnvelopeDtoCopyWithImpl;
@override @useResult
$Res call({
 GrokSubagentCancelResponseDto result
});


@override $GrokSubagentCancelResponseDtoCopyWith<$Res> get result;

}
/// @nodoc
class __$GrokSubagentCancelResponseEnvelopeDtoCopyWithImpl<$Res>
    implements _$GrokSubagentCancelResponseEnvelopeDtoCopyWith<$Res> {
  __$GrokSubagentCancelResponseEnvelopeDtoCopyWithImpl(this._self, this._then);

  final _GrokSubagentCancelResponseEnvelopeDto _self;
  final $Res Function(_GrokSubagentCancelResponseEnvelopeDto) _then;

/// Create a copy of GrokSubagentCancelResponseEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? result = null,}) {
  return _then(_GrokSubagentCancelResponseEnvelopeDto(
result: null == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as GrokSubagentCancelResponseDto,
  ));
}

/// Create a copy of GrokSubagentCancelResponseEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokSubagentCancelResponseDtoCopyWith<$Res> get result {
  
  return $GrokSubagentCancelResponseDtoCopyWith<$Res>(_self.result, (value) {
    return _then(_self.copyWith(result: value));
  });
}
}


/// @nodoc
mixin _$GrokSubagentCancelResponseDto {

 String get subagentId; bool get cancelled; GrokSubagentCancelOutcomeDto get outcome;
/// Create a copy of GrokSubagentCancelResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrokSubagentCancelResponseDtoCopyWith<GrokSubagentCancelResponseDto> get copyWith => _$GrokSubagentCancelResponseDtoCopyWithImpl<GrokSubagentCancelResponseDto>(this as GrokSubagentCancelResponseDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GrokSubagentCancelResponseDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GrokSubagentCancelResponseDto&&(identical(other.subagentId, _this.subagentId) || other.subagentId == _this.subagentId)&&(identical(other.cancelled, _this.cancelled) || other.cancelled == _this.cancelled)&&(identical(other.outcome, _this.outcome) || other.outcome == _this.outcome));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GrokSubagentCancelResponseDto;
  return Object.hash(runtimeType,_this.subagentId,_this.cancelled,_this.outcome);
}

@override
String toString() {
  final _this = this as GrokSubagentCancelResponseDto;
  return 'GrokSubagentCancelResponseDto(subagentId: ${_this.subagentId}, cancelled: ${_this.cancelled}, outcome: ${_this.outcome})';
}


}

/// @nodoc
abstract mixin class $GrokSubagentCancelResponseDtoCopyWith<$Res>  {
  factory $GrokSubagentCancelResponseDtoCopyWith(GrokSubagentCancelResponseDto value, $Res Function(GrokSubagentCancelResponseDto) _then) = _$GrokSubagentCancelResponseDtoCopyWithImpl;
@useResult
$Res call({
 String subagentId, bool cancelled, GrokSubagentCancelOutcomeDto outcome
});


$GrokSubagentCancelOutcomeDtoCopyWith<$Res> get outcome;

}
/// @nodoc
class _$GrokSubagentCancelResponseDtoCopyWithImpl<$Res>
    implements $GrokSubagentCancelResponseDtoCopyWith<$Res> {
  _$GrokSubagentCancelResponseDtoCopyWithImpl(this._self, this._then);

  final GrokSubagentCancelResponseDto _self;
  final $Res Function(GrokSubagentCancelResponseDto) _then;

/// Create a copy of GrokSubagentCancelResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? subagentId = null,Object? cancelled = null,Object? outcome = null,}) {
  return _then(GrokSubagentCancelResponseDto(
subagentId: null == subagentId ? _self.subagentId : subagentId // ignore: cast_nullable_to_non_nullable
as String,cancelled: null == cancelled ? _self.cancelled : cancelled // ignore: cast_nullable_to_non_nullable
as bool,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as GrokSubagentCancelOutcomeDto,
  ));
}
/// Create a copy of GrokSubagentCancelResponseDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokSubagentCancelOutcomeDtoCopyWith<$Res> get outcome {
  
  return $GrokSubagentCancelOutcomeDtoCopyWith<$Res>(_self.outcome, (value) {
    return _then(_self.copyWith(outcome: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GrokSubagentCancelResponseDto implements GrokSubagentCancelResponseDto {
  const _GrokSubagentCancelResponseDto({required this.subagentId, required this.cancelled, required this.outcome});
  factory _GrokSubagentCancelResponseDto.fromJson(Map<String, dynamic> json) => _$GrokSubagentCancelResponseDtoFromJson(json);

@override final  String subagentId;
@override final  bool cancelled;
@override final  GrokSubagentCancelOutcomeDto outcome;

/// Create a copy of GrokSubagentCancelResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GrokSubagentCancelResponseDtoCopyWith<_GrokSubagentCancelResponseDto> get copyWith => __$GrokSubagentCancelResponseDtoCopyWithImpl<_GrokSubagentCancelResponseDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GrokSubagentCancelResponseDto&&(identical(other.subagentId, subagentId) || other.subagentId == subagentId)&&(identical(other.cancelled, cancelled) || other.cancelled == cancelled)&&(identical(other.outcome, outcome) || other.outcome == outcome));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,subagentId,cancelled,outcome);
}

@override
String toString() {
    return 'GrokSubagentCancelResponseDto(subagentId: $subagentId, cancelled: $cancelled, outcome: $outcome)';
}


}

/// @nodoc
abstract mixin class _$GrokSubagentCancelResponseDtoCopyWith<$Res> implements $GrokSubagentCancelResponseDtoCopyWith<$Res> {
  factory _$GrokSubagentCancelResponseDtoCopyWith(_GrokSubagentCancelResponseDto value, $Res Function(_GrokSubagentCancelResponseDto) _then) = __$GrokSubagentCancelResponseDtoCopyWithImpl;
@override @useResult
$Res call({
 String subagentId, bool cancelled, GrokSubagentCancelOutcomeDto outcome
});


@override $GrokSubagentCancelOutcomeDtoCopyWith<$Res> get outcome;

}
/// @nodoc
class __$GrokSubagentCancelResponseDtoCopyWithImpl<$Res>
    implements _$GrokSubagentCancelResponseDtoCopyWith<$Res> {
  __$GrokSubagentCancelResponseDtoCopyWithImpl(this._self, this._then);

  final _GrokSubagentCancelResponseDto _self;
  final $Res Function(_GrokSubagentCancelResponseDto) _then;

/// Create a copy of GrokSubagentCancelResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? subagentId = null,Object? cancelled = null,Object? outcome = null,}) {
  return _then(_GrokSubagentCancelResponseDto(
subagentId: null == subagentId ? _self.subagentId : subagentId // ignore: cast_nullable_to_non_nullable
as String,cancelled: null == cancelled ? _self.cancelled : cancelled // ignore: cast_nullable_to_non_nullable
as bool,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as GrokSubagentCancelOutcomeDto,
  ));
}

/// Create a copy of GrokSubagentCancelResponseDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokSubagentCancelOutcomeDtoCopyWith<$Res> get outcome {
  
  return $GrokSubagentCancelOutcomeDtoCopyWith<$Res>(_self.outcome, (value) {
    return _then(_self.copyWith(outcome: value));
  });
}
}


/// @nodoc
mixin _$GrokReasoningEffortOptionDto {

 String? get id; String? get value; String? get label; String? get description;@JsonKey(name: "default") bool get isDefault;
/// Create a copy of GrokReasoningEffortOptionDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrokReasoningEffortOptionDtoCopyWith<GrokReasoningEffortOptionDto> get copyWith => _$GrokReasoningEffortOptionDtoCopyWithImpl<GrokReasoningEffortOptionDto>(this as GrokReasoningEffortOptionDto, _$identity);

  /// Serializes this GrokReasoningEffortOptionDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GrokReasoningEffortOptionDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GrokReasoningEffortOptionDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.value, _this.value) || other.value == _this.value)&&(identical(other.label, _this.label) || other.label == _this.label)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.isDefault, _this.isDefault) || other.isDefault == _this.isDefault));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GrokReasoningEffortOptionDto;
  return Object.hash(runtimeType,_this.id,_this.value,_this.label,_this.description,_this.isDefault);
}

@override
String toString() {
  final _this = this as GrokReasoningEffortOptionDto;
  return 'GrokReasoningEffortOptionDto(id: ${_this.id}, value: ${_this.value}, label: ${_this.label}, description: ${_this.description}, isDefault: ${_this.isDefault})';
}


}

/// @nodoc
abstract mixin class $GrokReasoningEffortOptionDtoCopyWith<$Res>  {
  factory $GrokReasoningEffortOptionDtoCopyWith(GrokReasoningEffortOptionDto value, $Res Function(GrokReasoningEffortOptionDto) _then) = _$GrokReasoningEffortOptionDtoCopyWithImpl;
@useResult
$Res call({
 String? id, String? value, String? label, String? description,@JsonKey(name: "default") bool isDefault
});




}
/// @nodoc
class _$GrokReasoningEffortOptionDtoCopyWithImpl<$Res>
    implements $GrokReasoningEffortOptionDtoCopyWith<$Res> {
  _$GrokReasoningEffortOptionDtoCopyWithImpl(this._self, this._then);

  final GrokReasoningEffortOptionDto _self;
  final $Res Function(GrokReasoningEffortOptionDto) _then;

/// Create a copy of GrokReasoningEffortOptionDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? value = freezed,Object? label = freezed,Object? description = freezed,Object? isDefault = null,}) {
  return _then(GrokReasoningEffortOptionDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String?,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _GrokReasoningEffortOptionDto implements GrokReasoningEffortOptionDto {
  const _GrokReasoningEffortOptionDto({required this.id, required this.value, required this.label, required this.description, @JsonKey(name: "default") this.isDefault = false});
  factory _GrokReasoningEffortOptionDto.fromJson(Map<String, dynamic> json) => _$GrokReasoningEffortOptionDtoFromJson(json);

@override final  String? id;
@override final  String? value;
@override final  String? label;
@override final  String? description;
@override@JsonKey(name: "default") final  bool isDefault;

/// Create a copy of GrokReasoningEffortOptionDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GrokReasoningEffortOptionDtoCopyWith<_GrokReasoningEffortOptionDto> get copyWith => __$GrokReasoningEffortOptionDtoCopyWithImpl<_GrokReasoningEffortOptionDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GrokReasoningEffortOptionDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GrokReasoningEffortOptionDto&&(identical(other.id, id) || other.id == id)&&(identical(other.value, value) || other.value == value)&&(identical(other.label, label) || other.label == label)&&(identical(other.description, description) || other.description == description)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,value,label,description,isDefault);
}

@override
String toString() {
    return 'GrokReasoningEffortOptionDto(id: $id, value: $value, label: $label, description: $description, isDefault: $isDefault)';
}


}

/// @nodoc
abstract mixin class _$GrokReasoningEffortOptionDtoCopyWith<$Res> implements $GrokReasoningEffortOptionDtoCopyWith<$Res> {
  factory _$GrokReasoningEffortOptionDtoCopyWith(_GrokReasoningEffortOptionDto value, $Res Function(_GrokReasoningEffortOptionDto) _then) = __$GrokReasoningEffortOptionDtoCopyWithImpl;
@override @useResult
$Res call({
 String? id, String? value, String? label, String? description,@JsonKey(name: "default") bool isDefault
});




}
/// @nodoc
class __$GrokReasoningEffortOptionDtoCopyWithImpl<$Res>
    implements _$GrokReasoningEffortOptionDtoCopyWith<$Res> {
  __$GrokReasoningEffortOptionDtoCopyWithImpl(this._self, this._then);

  final _GrokReasoningEffortOptionDto _self;
  final $Res Function(_GrokReasoningEffortOptionDto) _then;

/// Create a copy of GrokReasoningEffortOptionDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? value = freezed,Object? label = freezed,Object? description = freezed,Object? isDefault = null,}) {
  return _then(_GrokReasoningEffortOptionDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String?,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$GrokModelMetadataDto {

 bool? get supportsReasoningEffort; List<GrokReasoningEffortOptionDto> get reasoningEfforts; String? get reasoningEffort;
/// Create a copy of GrokModelMetadataDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrokModelMetadataDtoCopyWith<GrokModelMetadataDto> get copyWith => _$GrokModelMetadataDtoCopyWithImpl<GrokModelMetadataDto>(this as GrokModelMetadataDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GrokModelMetadataDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GrokModelMetadataDto&&(identical(other.supportsReasoningEffort, _this.supportsReasoningEffort) || other.supportsReasoningEffort == _this.supportsReasoningEffort)&&const DeepCollectionEquality().equals(other.reasoningEfforts, _this.reasoningEfforts)&&(identical(other.reasoningEffort, _this.reasoningEffort) || other.reasoningEffort == _this.reasoningEffort));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GrokModelMetadataDto;
  return Object.hash(runtimeType,_this.supportsReasoningEffort,const DeepCollectionEquality().hash(_this.reasoningEfforts),_this.reasoningEffort);
}

@override
String toString() {
  final _this = this as GrokModelMetadataDto;
  return 'GrokModelMetadataDto(supportsReasoningEffort: ${_this.supportsReasoningEffort}, reasoningEfforts: ${_this.reasoningEfforts}, reasoningEffort: ${_this.reasoningEffort})';
}


}

/// @nodoc
abstract mixin class $GrokModelMetadataDtoCopyWith<$Res>  {
  factory $GrokModelMetadataDtoCopyWith(GrokModelMetadataDto value, $Res Function(GrokModelMetadataDto) _then) = _$GrokModelMetadataDtoCopyWithImpl;
@useResult
$Res call({
 bool? supportsReasoningEffort, List<GrokReasoningEffortOptionDto> reasoningEfforts, String? reasoningEffort
});




}
/// @nodoc
class _$GrokModelMetadataDtoCopyWithImpl<$Res>
    implements $GrokModelMetadataDtoCopyWith<$Res> {
  _$GrokModelMetadataDtoCopyWithImpl(this._self, this._then);

  final GrokModelMetadataDto _self;
  final $Res Function(GrokModelMetadataDto) _then;

/// Create a copy of GrokModelMetadataDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? supportsReasoningEffort = freezed,Object? reasoningEfforts = null,Object? reasoningEffort = freezed,}) {
  return _then(GrokModelMetadataDto(
supportsReasoningEffort: freezed == supportsReasoningEffort ? _self.supportsReasoningEffort : supportsReasoningEffort // ignore: cast_nullable_to_non_nullable
as bool?,reasoningEfforts: null == reasoningEfforts ? _self.reasoningEfforts : reasoningEfforts // ignore: cast_nullable_to_non_nullable
as List<GrokReasoningEffortOptionDto>,reasoningEffort: freezed == reasoningEffort ? _self.reasoningEffort : reasoningEffort // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GrokModelMetadataDto implements GrokModelMetadataDto {
  const _GrokModelMetadataDto({required this.supportsReasoningEffort,  List<GrokReasoningEffortOptionDto> reasoningEfforts = const <GrokReasoningEffortOptionDto>[], required this.reasoningEffort}): _reasoningEfforts = reasoningEfforts;
  factory _GrokModelMetadataDto.fromJson(Map<String, dynamic> json) => _$GrokModelMetadataDtoFromJson(json);

@override final  bool? supportsReasoningEffort;
 final  List<GrokReasoningEffortOptionDto> _reasoningEfforts;
@override@JsonKey() List<GrokReasoningEffortOptionDto> get reasoningEfforts {
  if (_reasoningEfforts is EqualUnmodifiableListView) return _reasoningEfforts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_reasoningEfforts);
}

@override final  String? reasoningEffort;

/// Create a copy of GrokModelMetadataDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GrokModelMetadataDtoCopyWith<_GrokModelMetadataDto> get copyWith => __$GrokModelMetadataDtoCopyWithImpl<_GrokModelMetadataDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GrokModelMetadataDto&&(identical(other.supportsReasoningEffort, supportsReasoningEffort) || other.supportsReasoningEffort == supportsReasoningEffort)&&const DeepCollectionEquality().equals(other.reasoningEfforts, _reasoningEfforts)&&(identical(other.reasoningEffort, reasoningEffort) || other.reasoningEffort == reasoningEffort));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,supportsReasoningEffort,const DeepCollectionEquality().hash(_reasoningEfforts),reasoningEffort);
}

@override
String toString() {
    return 'GrokModelMetadataDto(supportsReasoningEffort: $supportsReasoningEffort, reasoningEfforts: $reasoningEfforts, reasoningEffort: $reasoningEffort)';
}


}

/// @nodoc
abstract mixin class _$GrokModelMetadataDtoCopyWith<$Res> implements $GrokModelMetadataDtoCopyWith<$Res> {
  factory _$GrokModelMetadataDtoCopyWith(_GrokModelMetadataDto value, $Res Function(_GrokModelMetadataDto) _then) = __$GrokModelMetadataDtoCopyWithImpl;
@override @useResult
$Res call({
 bool? supportsReasoningEffort, List<GrokReasoningEffortOptionDto> reasoningEfforts, String? reasoningEffort
});




}
/// @nodoc
class __$GrokModelMetadataDtoCopyWithImpl<$Res>
    implements _$GrokModelMetadataDtoCopyWith<$Res> {
  __$GrokModelMetadataDtoCopyWithImpl(this._self, this._then);

  final _GrokModelMetadataDto _self;
  final $Res Function(_GrokModelMetadataDto) _then;

/// Create a copy of GrokModelMetadataDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? supportsReasoningEffort = freezed,Object? reasoningEfforts = null,Object? reasoningEffort = freezed,}) {
  return _then(_GrokModelMetadataDto(
supportsReasoningEffort: freezed == supportsReasoningEffort ? _self.supportsReasoningEffort : supportsReasoningEffort // ignore: cast_nullable_to_non_nullable
as bool?,reasoningEfforts: null == reasoningEfforts ? _self._reasoningEfforts : reasoningEfforts // ignore: cast_nullable_to_non_nullable
as List<GrokReasoningEffortOptionDto>,reasoningEffort: freezed == reasoningEffort ? _self.reasoningEffort : reasoningEffort // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$GrokModelInfoDto {

 String? get modelId; String? get name; String? get description;@JsonKey(name: "_meta") GrokModelMetadataDto? get metadata;
/// Create a copy of GrokModelInfoDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrokModelInfoDtoCopyWith<GrokModelInfoDto> get copyWith => _$GrokModelInfoDtoCopyWithImpl<GrokModelInfoDto>(this as GrokModelInfoDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GrokModelInfoDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GrokModelInfoDto&&(identical(other.modelId, _this.modelId) || other.modelId == _this.modelId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.metadata, _this.metadata) || other.metadata == _this.metadata));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GrokModelInfoDto;
  return Object.hash(runtimeType,_this.modelId,_this.name,_this.description,_this.metadata);
}

@override
String toString() {
  final _this = this as GrokModelInfoDto;
  return 'GrokModelInfoDto(modelId: ${_this.modelId}, name: ${_this.name}, description: ${_this.description}, metadata: ${_this.metadata})';
}


}

/// @nodoc
abstract mixin class $GrokModelInfoDtoCopyWith<$Res>  {
  factory $GrokModelInfoDtoCopyWith(GrokModelInfoDto value, $Res Function(GrokModelInfoDto) _then) = _$GrokModelInfoDtoCopyWithImpl;
@useResult
$Res call({
 String? modelId, String? name, String? description,@JsonKey(name: "_meta") GrokModelMetadataDto? metadata
});


$GrokModelMetadataDtoCopyWith<$Res>? get metadata;

}
/// @nodoc
class _$GrokModelInfoDtoCopyWithImpl<$Res>
    implements $GrokModelInfoDtoCopyWith<$Res> {
  _$GrokModelInfoDtoCopyWithImpl(this._self, this._then);

  final GrokModelInfoDto _self;
  final $Res Function(GrokModelInfoDto) _then;

/// Create a copy of GrokModelInfoDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? modelId = freezed,Object? name = freezed,Object? description = freezed,Object? metadata = freezed,}) {
  return _then(GrokModelInfoDto(
modelId: freezed == modelId ? _self.modelId : modelId // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,metadata: freezed == metadata ? _self.metadata : metadata // ignore: cast_nullable_to_non_nullable
as GrokModelMetadataDto?,
  ));
}
/// Create a copy of GrokModelInfoDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokModelMetadataDtoCopyWith<$Res>? get metadata {
    if (_self.metadata == null) {
    return null;
  }

  return $GrokModelMetadataDtoCopyWith<$Res>(_self.metadata!, (value) {
    return _then(_self.copyWith(metadata: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GrokModelInfoDto implements GrokModelInfoDto {
  const _GrokModelInfoDto({required this.modelId, required this.name, required this.description, @JsonKey(name: "_meta") required this.metadata});
  factory _GrokModelInfoDto.fromJson(Map<String, dynamic> json) => _$GrokModelInfoDtoFromJson(json);

@override final  String? modelId;
@override final  String? name;
@override final  String? description;
@override@JsonKey(name: "_meta") final  GrokModelMetadataDto? metadata;

/// Create a copy of GrokModelInfoDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GrokModelInfoDtoCopyWith<_GrokModelInfoDto> get copyWith => __$GrokModelInfoDtoCopyWithImpl<_GrokModelInfoDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GrokModelInfoDto&&(identical(other.modelId, modelId) || other.modelId == modelId)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.metadata, metadata) || other.metadata == metadata));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,modelId,name,description,metadata);
}

@override
String toString() {
    return 'GrokModelInfoDto(modelId: $modelId, name: $name, description: $description, metadata: $metadata)';
}


}

/// @nodoc
abstract mixin class _$GrokModelInfoDtoCopyWith<$Res> implements $GrokModelInfoDtoCopyWith<$Res> {
  factory _$GrokModelInfoDtoCopyWith(_GrokModelInfoDto value, $Res Function(_GrokModelInfoDto) _then) = __$GrokModelInfoDtoCopyWithImpl;
@override @useResult
$Res call({
 String? modelId, String? name, String? description,@JsonKey(name: "_meta") GrokModelMetadataDto? metadata
});


@override $GrokModelMetadataDtoCopyWith<$Res>? get metadata;

}
/// @nodoc
class __$GrokModelInfoDtoCopyWithImpl<$Res>
    implements _$GrokModelInfoDtoCopyWith<$Res> {
  __$GrokModelInfoDtoCopyWithImpl(this._self, this._then);

  final _GrokModelInfoDto _self;
  final $Res Function(_GrokModelInfoDto) _then;

/// Create a copy of GrokModelInfoDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? modelId = freezed,Object? name = freezed,Object? description = freezed,Object? metadata = freezed,}) {
  return _then(_GrokModelInfoDto(
modelId: freezed == modelId ? _self.modelId : modelId // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,metadata: freezed == metadata ? _self.metadata : metadata // ignore: cast_nullable_to_non_nullable
as GrokModelMetadataDto?,
  ));
}

/// Create a copy of GrokModelInfoDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokModelMetadataDtoCopyWith<$Res>? get metadata {
    if (_self.metadata == null) {
    return null;
  }

  return $GrokModelMetadataDtoCopyWith<$Res>(_self.metadata!, (value) {
    return _then(_self.copyWith(metadata: value));
  });
}
}


/// @nodoc
mixin _$GrokSessionModelStateDto {

 List<GrokModelInfoDto> get availableModels; String? get currentModelId;
/// Create a copy of GrokSessionModelStateDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrokSessionModelStateDtoCopyWith<GrokSessionModelStateDto> get copyWith => _$GrokSessionModelStateDtoCopyWithImpl<GrokSessionModelStateDto>(this as GrokSessionModelStateDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GrokSessionModelStateDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GrokSessionModelStateDto&&const DeepCollectionEquality().equals(other.availableModels, _this.availableModels)&&(identical(other.currentModelId, _this.currentModelId) || other.currentModelId == _this.currentModelId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GrokSessionModelStateDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.availableModels),_this.currentModelId);
}

@override
String toString() {
  final _this = this as GrokSessionModelStateDto;
  return 'GrokSessionModelStateDto(availableModels: ${_this.availableModels}, currentModelId: ${_this.currentModelId})';
}


}

/// @nodoc
abstract mixin class $GrokSessionModelStateDtoCopyWith<$Res>  {
  factory $GrokSessionModelStateDtoCopyWith(GrokSessionModelStateDto value, $Res Function(GrokSessionModelStateDto) _then) = _$GrokSessionModelStateDtoCopyWithImpl;
@useResult
$Res call({
 List<GrokModelInfoDto> availableModels, String? currentModelId
});




}
/// @nodoc
class _$GrokSessionModelStateDtoCopyWithImpl<$Res>
    implements $GrokSessionModelStateDtoCopyWith<$Res> {
  _$GrokSessionModelStateDtoCopyWithImpl(this._self, this._then);

  final GrokSessionModelStateDto _self;
  final $Res Function(GrokSessionModelStateDto) _then;

/// Create a copy of GrokSessionModelStateDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? availableModels = null,Object? currentModelId = freezed,}) {
  return _then(GrokSessionModelStateDto(
availableModels: null == availableModels ? _self.availableModels : availableModels // ignore: cast_nullable_to_non_nullable
as List<GrokModelInfoDto>,currentModelId: freezed == currentModelId ? _self.currentModelId : currentModelId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GrokSessionModelStateDto implements GrokSessionModelStateDto {
  const _GrokSessionModelStateDto({ List<GrokModelInfoDto> availableModels = const <GrokModelInfoDto>[], required this.currentModelId}): _availableModels = availableModels;
  factory _GrokSessionModelStateDto.fromJson(Map<String, dynamic> json) => _$GrokSessionModelStateDtoFromJson(json);

 final  List<GrokModelInfoDto> _availableModels;
@override@JsonKey() List<GrokModelInfoDto> get availableModels {
  if (_availableModels is EqualUnmodifiableListView) return _availableModels;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_availableModels);
}

@override final  String? currentModelId;

/// Create a copy of GrokSessionModelStateDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GrokSessionModelStateDtoCopyWith<_GrokSessionModelStateDto> get copyWith => __$GrokSessionModelStateDtoCopyWithImpl<_GrokSessionModelStateDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GrokSessionModelStateDto&&const DeepCollectionEquality().equals(other.availableModels, _availableModels)&&(identical(other.currentModelId, currentModelId) || other.currentModelId == currentModelId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_availableModels),currentModelId);
}

@override
String toString() {
    return 'GrokSessionModelStateDto(availableModels: $availableModels, currentModelId: $currentModelId)';
}


}

/// @nodoc
abstract mixin class _$GrokSessionModelStateDtoCopyWith<$Res> implements $GrokSessionModelStateDtoCopyWith<$Res> {
  factory _$GrokSessionModelStateDtoCopyWith(_GrokSessionModelStateDto value, $Res Function(_GrokSessionModelStateDto) _then) = __$GrokSessionModelStateDtoCopyWithImpl;
@override @useResult
$Res call({
 List<GrokModelInfoDto> availableModels, String? currentModelId
});




}
/// @nodoc
class __$GrokSessionModelStateDtoCopyWithImpl<$Res>
    implements _$GrokSessionModelStateDtoCopyWith<$Res> {
  __$GrokSessionModelStateDtoCopyWithImpl(this._self, this._then);

  final _GrokSessionModelStateDto _self;
  final $Res Function(_GrokSessionModelStateDto) _then;

/// Create a copy of GrokSessionModelStateDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? availableModels = null,Object? currentModelId = freezed,}) {
  return _then(_GrokSessionModelStateDto(
availableModels: null == availableModels ? _self._availableModels : availableModels // ignore: cast_nullable_to_non_nullable
as List<GrokModelInfoDto>,currentModelId: freezed == currentModelId ? _self.currentModelId : currentModelId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$GrokInitializeMetadataDto {

 bool? get grokShell; String? get agentVersion; GrokSessionModelStateDto? get modelState;
/// Create a copy of GrokInitializeMetadataDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrokInitializeMetadataDtoCopyWith<GrokInitializeMetadataDto> get copyWith => _$GrokInitializeMetadataDtoCopyWithImpl<GrokInitializeMetadataDto>(this as GrokInitializeMetadataDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GrokInitializeMetadataDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GrokInitializeMetadataDto&&(identical(other.grokShell, _this.grokShell) || other.grokShell == _this.grokShell)&&(identical(other.agentVersion, _this.agentVersion) || other.agentVersion == _this.agentVersion)&&(identical(other.modelState, _this.modelState) || other.modelState == _this.modelState));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GrokInitializeMetadataDto;
  return Object.hash(runtimeType,_this.grokShell,_this.agentVersion,_this.modelState);
}

@override
String toString() {
  final _this = this as GrokInitializeMetadataDto;
  return 'GrokInitializeMetadataDto(grokShell: ${_this.grokShell}, agentVersion: ${_this.agentVersion}, modelState: ${_this.modelState})';
}


}

/// @nodoc
abstract mixin class $GrokInitializeMetadataDtoCopyWith<$Res>  {
  factory $GrokInitializeMetadataDtoCopyWith(GrokInitializeMetadataDto value, $Res Function(GrokInitializeMetadataDto) _then) = _$GrokInitializeMetadataDtoCopyWithImpl;
@useResult
$Res call({
 bool? grokShell, String? agentVersion, GrokSessionModelStateDto? modelState
});


$GrokSessionModelStateDtoCopyWith<$Res>? get modelState;

}
/// @nodoc
class _$GrokInitializeMetadataDtoCopyWithImpl<$Res>
    implements $GrokInitializeMetadataDtoCopyWith<$Res> {
  _$GrokInitializeMetadataDtoCopyWithImpl(this._self, this._then);

  final GrokInitializeMetadataDto _self;
  final $Res Function(GrokInitializeMetadataDto) _then;

/// Create a copy of GrokInitializeMetadataDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? grokShell = freezed,Object? agentVersion = freezed,Object? modelState = freezed,}) {
  return _then(GrokInitializeMetadataDto(
grokShell: freezed == grokShell ? _self.grokShell : grokShell // ignore: cast_nullable_to_non_nullable
as bool?,agentVersion: freezed == agentVersion ? _self.agentVersion : agentVersion // ignore: cast_nullable_to_non_nullable
as String?,modelState: freezed == modelState ? _self.modelState : modelState // ignore: cast_nullable_to_non_nullable
as GrokSessionModelStateDto?,
  ));
}
/// Create a copy of GrokInitializeMetadataDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokSessionModelStateDtoCopyWith<$Res>? get modelState {
    if (_self.modelState == null) {
    return null;
  }

  return $GrokSessionModelStateDtoCopyWith<$Res>(_self.modelState!, (value) {
    return _then(_self.copyWith(modelState: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GrokInitializeMetadataDto implements GrokInitializeMetadataDto {
  const _GrokInitializeMetadataDto({required this.grokShell, required this.agentVersion, required this.modelState});
  factory _GrokInitializeMetadataDto.fromJson(Map<String, dynamic> json) => _$GrokInitializeMetadataDtoFromJson(json);

@override final  bool? grokShell;
@override final  String? agentVersion;
@override final  GrokSessionModelStateDto? modelState;

/// Create a copy of GrokInitializeMetadataDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GrokInitializeMetadataDtoCopyWith<_GrokInitializeMetadataDto> get copyWith => __$GrokInitializeMetadataDtoCopyWithImpl<_GrokInitializeMetadataDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GrokInitializeMetadataDto&&(identical(other.grokShell, grokShell) || other.grokShell == grokShell)&&(identical(other.agentVersion, agentVersion) || other.agentVersion == agentVersion)&&(identical(other.modelState, modelState) || other.modelState == modelState));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,grokShell,agentVersion,modelState);
}

@override
String toString() {
    return 'GrokInitializeMetadataDto(grokShell: $grokShell, agentVersion: $agentVersion, modelState: $modelState)';
}


}

/// @nodoc
abstract mixin class _$GrokInitializeMetadataDtoCopyWith<$Res> implements $GrokInitializeMetadataDtoCopyWith<$Res> {
  factory _$GrokInitializeMetadataDtoCopyWith(_GrokInitializeMetadataDto value, $Res Function(_GrokInitializeMetadataDto) _then) = __$GrokInitializeMetadataDtoCopyWithImpl;
@override @useResult
$Res call({
 bool? grokShell, String? agentVersion, GrokSessionModelStateDto? modelState
});


@override $GrokSessionModelStateDtoCopyWith<$Res>? get modelState;

}
/// @nodoc
class __$GrokInitializeMetadataDtoCopyWithImpl<$Res>
    implements _$GrokInitializeMetadataDtoCopyWith<$Res> {
  __$GrokInitializeMetadataDtoCopyWithImpl(this._self, this._then);

  final _GrokInitializeMetadataDto _self;
  final $Res Function(_GrokInitializeMetadataDto) _then;

/// Create a copy of GrokInitializeMetadataDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? grokShell = freezed,Object? agentVersion = freezed,Object? modelState = freezed,}) {
  return _then(_GrokInitializeMetadataDto(
grokShell: freezed == grokShell ? _self.grokShell : grokShell // ignore: cast_nullable_to_non_nullable
as bool?,agentVersion: freezed == agentVersion ? _self.agentVersion : agentVersion // ignore: cast_nullable_to_non_nullable
as String?,modelState: freezed == modelState ? _self.modelState : modelState // ignore: cast_nullable_to_non_nullable
as GrokSessionModelStateDto?,
  ));
}

/// Create a copy of GrokInitializeMetadataDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokSessionModelStateDtoCopyWith<$Res>? get modelState {
    if (_self.modelState == null) {
    return null;
  }

  return $GrokSessionModelStateDtoCopyWith<$Res>(_self.modelState!, (value) {
    return _then(_self.copyWith(modelState: value));
  });
}
}


/// @nodoc
mixin _$GrokModelStateEnvelopeDto {

@JsonKey(name: "_meta") GrokInitializeMetadataDto? get metadata; GrokSessionModelStateDto? get models;
/// Create a copy of GrokModelStateEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrokModelStateEnvelopeDtoCopyWith<GrokModelStateEnvelopeDto> get copyWith => _$GrokModelStateEnvelopeDtoCopyWithImpl<GrokModelStateEnvelopeDto>(this as GrokModelStateEnvelopeDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GrokModelStateEnvelopeDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GrokModelStateEnvelopeDto&&(identical(other.metadata, _this.metadata) || other.metadata == _this.metadata)&&(identical(other.models, _this.models) || other.models == _this.models));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GrokModelStateEnvelopeDto;
  return Object.hash(runtimeType,_this.metadata,_this.models);
}

@override
String toString() {
  final _this = this as GrokModelStateEnvelopeDto;
  return 'GrokModelStateEnvelopeDto(metadata: ${_this.metadata}, models: ${_this.models})';
}


}

/// @nodoc
abstract mixin class $GrokModelStateEnvelopeDtoCopyWith<$Res>  {
  factory $GrokModelStateEnvelopeDtoCopyWith(GrokModelStateEnvelopeDto value, $Res Function(GrokModelStateEnvelopeDto) _then) = _$GrokModelStateEnvelopeDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "_meta") GrokInitializeMetadataDto? metadata, GrokSessionModelStateDto? models
});


$GrokInitializeMetadataDtoCopyWith<$Res>? get metadata;$GrokSessionModelStateDtoCopyWith<$Res>? get models;

}
/// @nodoc
class _$GrokModelStateEnvelopeDtoCopyWithImpl<$Res>
    implements $GrokModelStateEnvelopeDtoCopyWith<$Res> {
  _$GrokModelStateEnvelopeDtoCopyWithImpl(this._self, this._then);

  final GrokModelStateEnvelopeDto _self;
  final $Res Function(GrokModelStateEnvelopeDto) _then;

/// Create a copy of GrokModelStateEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? metadata = freezed,Object? models = freezed,}) {
  return _then(GrokModelStateEnvelopeDto(
metadata: freezed == metadata ? _self.metadata : metadata // ignore: cast_nullable_to_non_nullable
as GrokInitializeMetadataDto?,models: freezed == models ? _self.models : models // ignore: cast_nullable_to_non_nullable
as GrokSessionModelStateDto?,
  ));
}
/// Create a copy of GrokModelStateEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokInitializeMetadataDtoCopyWith<$Res>? get metadata {
    if (_self.metadata == null) {
    return null;
  }

  return $GrokInitializeMetadataDtoCopyWith<$Res>(_self.metadata!, (value) {
    return _then(_self.copyWith(metadata: value));
  });
}/// Create a copy of GrokModelStateEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokSessionModelStateDtoCopyWith<$Res>? get models {
    if (_self.models == null) {
    return null;
  }

  return $GrokSessionModelStateDtoCopyWith<$Res>(_self.models!, (value) {
    return _then(_self.copyWith(models: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GrokModelStateEnvelopeDto implements GrokModelStateEnvelopeDto {
  const _GrokModelStateEnvelopeDto({@JsonKey(name: "_meta") required this.metadata, required this.models});
  factory _GrokModelStateEnvelopeDto.fromJson(Map<String, dynamic> json) => _$GrokModelStateEnvelopeDtoFromJson(json);

@override@JsonKey(name: "_meta") final  GrokInitializeMetadataDto? metadata;
@override final  GrokSessionModelStateDto? models;

/// Create a copy of GrokModelStateEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GrokModelStateEnvelopeDtoCopyWith<_GrokModelStateEnvelopeDto> get copyWith => __$GrokModelStateEnvelopeDtoCopyWithImpl<_GrokModelStateEnvelopeDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GrokModelStateEnvelopeDto&&(identical(other.metadata, metadata) || other.metadata == metadata)&&(identical(other.models, models) || other.models == models));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,metadata,models);
}

@override
String toString() {
    return 'GrokModelStateEnvelopeDto(metadata: $metadata, models: $models)';
}


}

/// @nodoc
abstract mixin class _$GrokModelStateEnvelopeDtoCopyWith<$Res> implements $GrokModelStateEnvelopeDtoCopyWith<$Res> {
  factory _$GrokModelStateEnvelopeDtoCopyWith(_GrokModelStateEnvelopeDto value, $Res Function(_GrokModelStateEnvelopeDto) _then) = __$GrokModelStateEnvelopeDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "_meta") GrokInitializeMetadataDto? metadata, GrokSessionModelStateDto? models
});


@override $GrokInitializeMetadataDtoCopyWith<$Res>? get metadata;@override $GrokSessionModelStateDtoCopyWith<$Res>? get models;

}
/// @nodoc
class __$GrokModelStateEnvelopeDtoCopyWithImpl<$Res>
    implements _$GrokModelStateEnvelopeDtoCopyWith<$Res> {
  __$GrokModelStateEnvelopeDtoCopyWithImpl(this._self, this._then);

  final _GrokModelStateEnvelopeDto _self;
  final $Res Function(_GrokModelStateEnvelopeDto) _then;

/// Create a copy of GrokModelStateEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? metadata = freezed,Object? models = freezed,}) {
  return _then(_GrokModelStateEnvelopeDto(
metadata: freezed == metadata ? _self.metadata : metadata // ignore: cast_nullable_to_non_nullable
as GrokInitializeMetadataDto?,models: freezed == models ? _self.models : models // ignore: cast_nullable_to_non_nullable
as GrokSessionModelStateDto?,
  ));
}

/// Create a copy of GrokModelStateEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokInitializeMetadataDtoCopyWith<$Res>? get metadata {
    if (_self.metadata == null) {
    return null;
  }

  return $GrokInitializeMetadataDtoCopyWith<$Res>(_self.metadata!, (value) {
    return _then(_self.copyWith(metadata: value));
  });
}/// Create a copy of GrokModelStateEnvelopeDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokSessionModelStateDtoCopyWith<$Res>? get models {
    if (_self.models == null) {
    return null;
  }

  return $GrokSessionModelStateDtoCopyWith<$Res>(_self.models!, (value) {
    return _then(_self.copyWith(models: value));
  });
}
}


/// @nodoc
mixin _$GrokSessionUsageResponseDto {

 GrokSessionUsageDto get usage;
/// Create a copy of GrokSessionUsageResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrokSessionUsageResponseDtoCopyWith<GrokSessionUsageResponseDto> get copyWith => _$GrokSessionUsageResponseDtoCopyWithImpl<GrokSessionUsageResponseDto>(this as GrokSessionUsageResponseDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GrokSessionUsageResponseDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GrokSessionUsageResponseDto&&(identical(other.usage, _this.usage) || other.usage == _this.usage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GrokSessionUsageResponseDto;
  return Object.hash(runtimeType,_this.usage);
}

@override
String toString() {
  final _this = this as GrokSessionUsageResponseDto;
  return 'GrokSessionUsageResponseDto(usage: ${_this.usage})';
}


}

/// @nodoc
abstract mixin class $GrokSessionUsageResponseDtoCopyWith<$Res>  {
  factory $GrokSessionUsageResponseDtoCopyWith(GrokSessionUsageResponseDto value, $Res Function(GrokSessionUsageResponseDto) _then) = _$GrokSessionUsageResponseDtoCopyWithImpl;
@useResult
$Res call({
 GrokSessionUsageDto usage
});


$GrokSessionUsageDtoCopyWith<$Res> get usage;

}
/// @nodoc
class _$GrokSessionUsageResponseDtoCopyWithImpl<$Res>
    implements $GrokSessionUsageResponseDtoCopyWith<$Res> {
  _$GrokSessionUsageResponseDtoCopyWithImpl(this._self, this._then);

  final GrokSessionUsageResponseDto _self;
  final $Res Function(GrokSessionUsageResponseDto) _then;

/// Create a copy of GrokSessionUsageResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? usage = null,}) {
  return _then(GrokSessionUsageResponseDto(
usage: null == usage ? _self.usage : usage // ignore: cast_nullable_to_non_nullable
as GrokSessionUsageDto,
  ));
}
/// Create a copy of GrokSessionUsageResponseDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokSessionUsageDtoCopyWith<$Res> get usage {
  
  return $GrokSessionUsageDtoCopyWith<$Res>(_self.usage, (value) {
    return _then(_self.copyWith(usage: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GrokSessionUsageResponseDto implements GrokSessionUsageResponseDto {
  const _GrokSessionUsageResponseDto({required this.usage});
  factory _GrokSessionUsageResponseDto.fromJson(Map<String, dynamic> json) => _$GrokSessionUsageResponseDtoFromJson(json);

@override final  GrokSessionUsageDto usage;

/// Create a copy of GrokSessionUsageResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GrokSessionUsageResponseDtoCopyWith<_GrokSessionUsageResponseDto> get copyWith => __$GrokSessionUsageResponseDtoCopyWithImpl<_GrokSessionUsageResponseDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GrokSessionUsageResponseDto&&(identical(other.usage, usage) || other.usage == usage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,usage);
}

@override
String toString() {
    return 'GrokSessionUsageResponseDto(usage: $usage)';
}


}

/// @nodoc
abstract mixin class _$GrokSessionUsageResponseDtoCopyWith<$Res> implements $GrokSessionUsageResponseDtoCopyWith<$Res> {
  factory _$GrokSessionUsageResponseDtoCopyWith(_GrokSessionUsageResponseDto value, $Res Function(_GrokSessionUsageResponseDto) _then) = __$GrokSessionUsageResponseDtoCopyWithImpl;
@override @useResult
$Res call({
 GrokSessionUsageDto usage
});


@override $GrokSessionUsageDtoCopyWith<$Res> get usage;

}
/// @nodoc
class __$GrokSessionUsageResponseDtoCopyWithImpl<$Res>
    implements _$GrokSessionUsageResponseDtoCopyWith<$Res> {
  __$GrokSessionUsageResponseDtoCopyWithImpl(this._self, this._then);

  final _GrokSessionUsageResponseDto _self;
  final $Res Function(_GrokSessionUsageResponseDto) _then;

/// Create a copy of GrokSessionUsageResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? usage = null,}) {
  return _then(_GrokSessionUsageResponseDto(
usage: null == usage ? _self.usage : usage // ignore: cast_nullable_to_non_nullable
as GrokSessionUsageDto,
  ));
}

/// Create a copy of GrokSessionUsageResponseDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GrokSessionUsageDtoCopyWith<$Res> get usage {
  
  return $GrokSessionUsageDtoCopyWith<$Res>(_self.usage, (value) {
    return _then(_self.copyWith(usage: value));
  });
}
}


/// @nodoc
mixin _$GrokSessionUsageDto {

/// Includes [cachedReadTokens] and [cacheCreationTokens].
 int get inputTokens;/// Includes reasoning.
 int get outputTokens; int get cachedReadTokens;/// Only a model behind the Messages API reports this. Grok fills in 0 for
/// every other one.
 int get cacheCreationTokens;
/// Create a copy of GrokSessionUsageDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrokSessionUsageDtoCopyWith<GrokSessionUsageDto> get copyWith => _$GrokSessionUsageDtoCopyWithImpl<GrokSessionUsageDto>(this as GrokSessionUsageDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GrokSessionUsageDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GrokSessionUsageDto&&(identical(other.inputTokens, _this.inputTokens) || other.inputTokens == _this.inputTokens)&&(identical(other.outputTokens, _this.outputTokens) || other.outputTokens == _this.outputTokens)&&(identical(other.cachedReadTokens, _this.cachedReadTokens) || other.cachedReadTokens == _this.cachedReadTokens)&&(identical(other.cacheCreationTokens, _this.cacheCreationTokens) || other.cacheCreationTokens == _this.cacheCreationTokens));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GrokSessionUsageDto;
  return Object.hash(runtimeType,_this.inputTokens,_this.outputTokens,_this.cachedReadTokens,_this.cacheCreationTokens);
}

@override
String toString() {
  final _this = this as GrokSessionUsageDto;
  return 'GrokSessionUsageDto(inputTokens: ${_this.inputTokens}, outputTokens: ${_this.outputTokens}, cachedReadTokens: ${_this.cachedReadTokens}, cacheCreationTokens: ${_this.cacheCreationTokens})';
}


}

/// @nodoc
abstract mixin class $GrokSessionUsageDtoCopyWith<$Res>  {
  factory $GrokSessionUsageDtoCopyWith(GrokSessionUsageDto value, $Res Function(GrokSessionUsageDto) _then) = _$GrokSessionUsageDtoCopyWithImpl;
@useResult
$Res call({
 int inputTokens, int outputTokens, int cachedReadTokens, int cacheCreationTokens
});




}
/// @nodoc
class _$GrokSessionUsageDtoCopyWithImpl<$Res>
    implements $GrokSessionUsageDtoCopyWith<$Res> {
  _$GrokSessionUsageDtoCopyWithImpl(this._self, this._then);

  final GrokSessionUsageDto _self;
  final $Res Function(GrokSessionUsageDto) _then;

/// Create a copy of GrokSessionUsageDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? inputTokens = null,Object? outputTokens = null,Object? cachedReadTokens = null,Object? cacheCreationTokens = null,}) {
  return _then(GrokSessionUsageDto(
inputTokens: null == inputTokens ? _self.inputTokens : inputTokens // ignore: cast_nullable_to_non_nullable
as int,outputTokens: null == outputTokens ? _self.outputTokens : outputTokens // ignore: cast_nullable_to_non_nullable
as int,cachedReadTokens: null == cachedReadTokens ? _self.cachedReadTokens : cachedReadTokens // ignore: cast_nullable_to_non_nullable
as int,cacheCreationTokens: null == cacheCreationTokens ? _self.cacheCreationTokens : cacheCreationTokens // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GrokSessionUsageDto implements GrokSessionUsageDto {
  const _GrokSessionUsageDto({required this.inputTokens, required this.outputTokens, required this.cachedReadTokens, required this.cacheCreationTokens});
  factory _GrokSessionUsageDto.fromJson(Map<String, dynamic> json) => _$GrokSessionUsageDtoFromJson(json);

/// Includes [cachedReadTokens] and [cacheCreationTokens].
@override final  int inputTokens;
/// Includes reasoning.
@override final  int outputTokens;
@override final  int cachedReadTokens;
/// Only a model behind the Messages API reports this. Grok fills in 0 for
/// every other one.
@override final  int cacheCreationTokens;

/// Create a copy of GrokSessionUsageDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GrokSessionUsageDtoCopyWith<_GrokSessionUsageDto> get copyWith => __$GrokSessionUsageDtoCopyWithImpl<_GrokSessionUsageDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GrokSessionUsageDto&&(identical(other.inputTokens, inputTokens) || other.inputTokens == inputTokens)&&(identical(other.outputTokens, outputTokens) || other.outputTokens == outputTokens)&&(identical(other.cachedReadTokens, cachedReadTokens) || other.cachedReadTokens == cachedReadTokens)&&(identical(other.cacheCreationTokens, cacheCreationTokens) || other.cacheCreationTokens == cacheCreationTokens));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,inputTokens,outputTokens,cachedReadTokens,cacheCreationTokens);
}

@override
String toString() {
    return 'GrokSessionUsageDto(inputTokens: $inputTokens, outputTokens: $outputTokens, cachedReadTokens: $cachedReadTokens, cacheCreationTokens: $cacheCreationTokens)';
}


}

/// @nodoc
abstract mixin class _$GrokSessionUsageDtoCopyWith<$Res> implements $GrokSessionUsageDtoCopyWith<$Res> {
  factory _$GrokSessionUsageDtoCopyWith(_GrokSessionUsageDto value, $Res Function(_GrokSessionUsageDto) _then) = __$GrokSessionUsageDtoCopyWithImpl;
@override @useResult
$Res call({
 int inputTokens, int outputTokens, int cachedReadTokens, int cacheCreationTokens
});




}
/// @nodoc
class __$GrokSessionUsageDtoCopyWithImpl<$Res>
    implements _$GrokSessionUsageDtoCopyWith<$Res> {
  __$GrokSessionUsageDtoCopyWithImpl(this._self, this._then);

  final _GrokSessionUsageDto _self;
  final $Res Function(_GrokSessionUsageDto) _then;

/// Create a copy of GrokSessionUsageDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? inputTokens = null,Object? outputTokens = null,Object? cachedReadTokens = null,Object? cacheCreationTokens = null,}) {
  return _then(_GrokSessionUsageDto(
inputTokens: null == inputTokens ? _self.inputTokens : inputTokens // ignore: cast_nullable_to_non_nullable
as int,outputTokens: null == outputTokens ? _self.outputTokens : outputTokens // ignore: cast_nullable_to_non_nullable
as int,cachedReadTokens: null == cachedReadTokens ? _self.cachedReadTokens : cachedReadTokens // ignore: cast_nullable_to_non_nullable
as int,cacheCreationTokens: null == cacheCreationTokens ? _self.cacheCreationTokens : cacheCreationTokens // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
