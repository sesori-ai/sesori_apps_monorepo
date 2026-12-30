// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'codex_rate_limits_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CodexRateLimitsReadResponseDto {

/// Backward-compatible single-bucket view.
 CodexRateLimitSnapshotDto get rateLimits;/// Every metered bucket, keyed by `limitId` (for example `codex`).
 Map<String, CodexRateLimitSnapshotDto>? get rateLimitsByLimitId;
/// Create a copy of CodexRateLimitsReadResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRateLimitsReadResponseDtoCopyWith<CodexRateLimitsReadResponseDto> get copyWith => _$CodexRateLimitsReadResponseDtoCopyWithImpl<CodexRateLimitsReadResponseDto>(this as CodexRateLimitsReadResponseDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexRateLimitsReadResponseDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRateLimitsReadResponseDto&&(identical(other.rateLimits, _this.rateLimits) || other.rateLimits == _this.rateLimits)&&const DeepCollectionEquality().equals(other.rateLimitsByLimitId, _this.rateLimitsByLimitId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexRateLimitsReadResponseDto;
  return Object.hash(runtimeType,_this.rateLimits,const DeepCollectionEquality().hash(_this.rateLimitsByLimitId));
}

@override
String toString() {
  final _this = this as CodexRateLimitsReadResponseDto;
  return 'CodexRateLimitsReadResponseDto(rateLimits: ${_this.rateLimits}, rateLimitsByLimitId: ${_this.rateLimitsByLimitId})';
}


}

/// @nodoc
abstract mixin class $CodexRateLimitsReadResponseDtoCopyWith<$Res>  {
  factory $CodexRateLimitsReadResponseDtoCopyWith(CodexRateLimitsReadResponseDto value, $Res Function(CodexRateLimitsReadResponseDto) _then) = _$CodexRateLimitsReadResponseDtoCopyWithImpl;
@useResult
$Res call({
 CodexRateLimitSnapshotDto rateLimits, Map<String, CodexRateLimitSnapshotDto>? rateLimitsByLimitId
});


$CodexRateLimitSnapshotDtoCopyWith<$Res> get rateLimits;

}
/// @nodoc
class _$CodexRateLimitsReadResponseDtoCopyWithImpl<$Res>
    implements $CodexRateLimitsReadResponseDtoCopyWith<$Res> {
  _$CodexRateLimitsReadResponseDtoCopyWithImpl(this._self, this._then);

  final CodexRateLimitsReadResponseDto _self;
  final $Res Function(CodexRateLimitsReadResponseDto) _then;

/// Create a copy of CodexRateLimitsReadResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rateLimits = null,Object? rateLimitsByLimitId = freezed,}) {
  return _then(CodexRateLimitsReadResponseDto(
rateLimits: null == rateLimits ? _self.rateLimits : rateLimits // ignore: cast_nullable_to_non_nullable
as CodexRateLimitSnapshotDto,rateLimitsByLimitId: freezed == rateLimitsByLimitId ? _self.rateLimitsByLimitId : rateLimitsByLimitId // ignore: cast_nullable_to_non_nullable
as Map<String, CodexRateLimitSnapshotDto>?,
  ));
}
/// Create a copy of CodexRateLimitsReadResponseDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRateLimitSnapshotDtoCopyWith<$Res> get rateLimits {
  
  return $CodexRateLimitSnapshotDtoCopyWith<$Res>(_self.rateLimits, (value) {
    return _then(_self.copyWith(rateLimits: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexRateLimitsReadResponseDto implements CodexRateLimitsReadResponseDto {
  const _CodexRateLimitsReadResponseDto({required this.rateLimits, required  Map<String, CodexRateLimitSnapshotDto>? rateLimitsByLimitId}): _rateLimitsByLimitId = rateLimitsByLimitId;
  factory _CodexRateLimitsReadResponseDto.fromJson(Map<String, dynamic> json) => _$CodexRateLimitsReadResponseDtoFromJson(json);

/// Backward-compatible single-bucket view.
@override final  CodexRateLimitSnapshotDto rateLimits;
/// Every metered bucket, keyed by `limitId` (for example `codex`).
 final  Map<String, CodexRateLimitSnapshotDto>? _rateLimitsByLimitId;
/// Every metered bucket, keyed by `limitId` (for example `codex`).
@override Map<String, CodexRateLimitSnapshotDto>? get rateLimitsByLimitId {
  final value = _rateLimitsByLimitId;
  if (value == null) return null;
  if (_rateLimitsByLimitId is EqualUnmodifiableMapView) return _rateLimitsByLimitId;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


/// Create a copy of CodexRateLimitsReadResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexRateLimitsReadResponseDtoCopyWith<_CodexRateLimitsReadResponseDto> get copyWith => __$CodexRateLimitsReadResponseDtoCopyWithImpl<_CodexRateLimitsReadResponseDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexRateLimitsReadResponseDto&&(identical(other.rateLimits, rateLimits) || other.rateLimits == rateLimits)&&const DeepCollectionEquality().equals(other.rateLimitsByLimitId, _rateLimitsByLimitId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,rateLimits,const DeepCollectionEquality().hash(_rateLimitsByLimitId));
}

@override
String toString() {
    return 'CodexRateLimitsReadResponseDto(rateLimits: $rateLimits, rateLimitsByLimitId: $rateLimitsByLimitId)';
}


}

/// @nodoc
abstract mixin class _$CodexRateLimitsReadResponseDtoCopyWith<$Res> implements $CodexRateLimitsReadResponseDtoCopyWith<$Res> {
  factory _$CodexRateLimitsReadResponseDtoCopyWith(_CodexRateLimitsReadResponseDto value, $Res Function(_CodexRateLimitsReadResponseDto) _then) = __$CodexRateLimitsReadResponseDtoCopyWithImpl;
@override @useResult
$Res call({
 CodexRateLimitSnapshotDto rateLimits, Map<String, CodexRateLimitSnapshotDto>? rateLimitsByLimitId
});


@override $CodexRateLimitSnapshotDtoCopyWith<$Res> get rateLimits;

}
/// @nodoc
class __$CodexRateLimitsReadResponseDtoCopyWithImpl<$Res>
    implements _$CodexRateLimitsReadResponseDtoCopyWith<$Res> {
  __$CodexRateLimitsReadResponseDtoCopyWithImpl(this._self, this._then);

  final _CodexRateLimitsReadResponseDto _self;
  final $Res Function(_CodexRateLimitsReadResponseDto) _then;

/// Create a copy of CodexRateLimitsReadResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rateLimits = null,Object? rateLimitsByLimitId = freezed,}) {
  return _then(_CodexRateLimitsReadResponseDto(
rateLimits: null == rateLimits ? _self.rateLimits : rateLimits // ignore: cast_nullable_to_non_nullable
as CodexRateLimitSnapshotDto,rateLimitsByLimitId: freezed == rateLimitsByLimitId ? _self._rateLimitsByLimitId : rateLimitsByLimitId // ignore: cast_nullable_to_non_nullable
as Map<String, CodexRateLimitSnapshotDto>?,
  ));
}

/// Create a copy of CodexRateLimitsReadResponseDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRateLimitSnapshotDtoCopyWith<$Res> get rateLimits {
  
  return $CodexRateLimitSnapshotDtoCopyWith<$Res>(_self.rateLimits, (value) {
    return _then(_self.copyWith(rateLimits: value));
  });
}
}


/// @nodoc
mixin _$CodexRateLimitsUpdatedDto {

 CodexRateLimitSnapshotDto get rateLimits;
/// Create a copy of CodexRateLimitsUpdatedDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRateLimitsUpdatedDtoCopyWith<CodexRateLimitsUpdatedDto> get copyWith => _$CodexRateLimitsUpdatedDtoCopyWithImpl<CodexRateLimitsUpdatedDto>(this as CodexRateLimitsUpdatedDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexRateLimitsUpdatedDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRateLimitsUpdatedDto&&(identical(other.rateLimits, _this.rateLimits) || other.rateLimits == _this.rateLimits));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexRateLimitsUpdatedDto;
  return Object.hash(runtimeType,_this.rateLimits);
}

@override
String toString() {
  final _this = this as CodexRateLimitsUpdatedDto;
  return 'CodexRateLimitsUpdatedDto(rateLimits: ${_this.rateLimits})';
}


}

/// @nodoc
abstract mixin class $CodexRateLimitsUpdatedDtoCopyWith<$Res>  {
  factory $CodexRateLimitsUpdatedDtoCopyWith(CodexRateLimitsUpdatedDto value, $Res Function(CodexRateLimitsUpdatedDto) _then) = _$CodexRateLimitsUpdatedDtoCopyWithImpl;
@useResult
$Res call({
 CodexRateLimitSnapshotDto rateLimits
});


$CodexRateLimitSnapshotDtoCopyWith<$Res> get rateLimits;

}
/// @nodoc
class _$CodexRateLimitsUpdatedDtoCopyWithImpl<$Res>
    implements $CodexRateLimitsUpdatedDtoCopyWith<$Res> {
  _$CodexRateLimitsUpdatedDtoCopyWithImpl(this._self, this._then);

  final CodexRateLimitsUpdatedDto _self;
  final $Res Function(CodexRateLimitsUpdatedDto) _then;

/// Create a copy of CodexRateLimitsUpdatedDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rateLimits = null,}) {
  return _then(CodexRateLimitsUpdatedDto(
rateLimits: null == rateLimits ? _self.rateLimits : rateLimits // ignore: cast_nullable_to_non_nullable
as CodexRateLimitSnapshotDto,
  ));
}
/// Create a copy of CodexRateLimitsUpdatedDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRateLimitSnapshotDtoCopyWith<$Res> get rateLimits {
  
  return $CodexRateLimitSnapshotDtoCopyWith<$Res>(_self.rateLimits, (value) {
    return _then(_self.copyWith(rateLimits: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexRateLimitsUpdatedDto implements CodexRateLimitsUpdatedDto {
  const _CodexRateLimitsUpdatedDto({required this.rateLimits});
  factory _CodexRateLimitsUpdatedDto.fromJson(Map<String, dynamic> json) => _$CodexRateLimitsUpdatedDtoFromJson(json);

@override final  CodexRateLimitSnapshotDto rateLimits;

/// Create a copy of CodexRateLimitsUpdatedDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexRateLimitsUpdatedDtoCopyWith<_CodexRateLimitsUpdatedDto> get copyWith => __$CodexRateLimitsUpdatedDtoCopyWithImpl<_CodexRateLimitsUpdatedDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexRateLimitsUpdatedDto&&(identical(other.rateLimits, rateLimits) || other.rateLimits == rateLimits));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,rateLimits);
}

@override
String toString() {
    return 'CodexRateLimitsUpdatedDto(rateLimits: $rateLimits)';
}


}

/// @nodoc
abstract mixin class _$CodexRateLimitsUpdatedDtoCopyWith<$Res> implements $CodexRateLimitsUpdatedDtoCopyWith<$Res> {
  factory _$CodexRateLimitsUpdatedDtoCopyWith(_CodexRateLimitsUpdatedDto value, $Res Function(_CodexRateLimitsUpdatedDto) _then) = __$CodexRateLimitsUpdatedDtoCopyWithImpl;
@override @useResult
$Res call({
 CodexRateLimitSnapshotDto rateLimits
});


@override $CodexRateLimitSnapshotDtoCopyWith<$Res> get rateLimits;

}
/// @nodoc
class __$CodexRateLimitsUpdatedDtoCopyWithImpl<$Res>
    implements _$CodexRateLimitsUpdatedDtoCopyWith<$Res> {
  __$CodexRateLimitsUpdatedDtoCopyWithImpl(this._self, this._then);

  final _CodexRateLimitsUpdatedDto _self;
  final $Res Function(_CodexRateLimitsUpdatedDto) _then;

/// Create a copy of CodexRateLimitsUpdatedDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rateLimits = null,}) {
  return _then(_CodexRateLimitsUpdatedDto(
rateLimits: null == rateLimits ? _self.rateLimits : rateLimits // ignore: cast_nullable_to_non_nullable
as CodexRateLimitSnapshotDto,
  ));
}

/// Create a copy of CodexRateLimitsUpdatedDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRateLimitSnapshotDtoCopyWith<$Res> get rateLimits {
  
  return $CodexRateLimitSnapshotDtoCopyWith<$Res>(_self.rateLimits, (value) {
    return _then(_self.copyWith(rateLimits: value));
  });
}
}


/// @nodoc
mixin _$CodexRateLimitSnapshotDto {

 String? get limitId; CodexRateLimitWindowDto? get primary; CodexRateLimitWindowDto? get secondary;/// Set only on the update a refused turn sends.
@JsonKey(unknownEnumValue: CodexRateLimitReachedType.unknown) CodexRateLimitReachedType? get rateLimitReachedType;
/// Create a copy of CodexRateLimitSnapshotDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRateLimitSnapshotDtoCopyWith<CodexRateLimitSnapshotDto> get copyWith => _$CodexRateLimitSnapshotDtoCopyWithImpl<CodexRateLimitSnapshotDto>(this as CodexRateLimitSnapshotDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexRateLimitSnapshotDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRateLimitSnapshotDto&&(identical(other.limitId, _this.limitId) || other.limitId == _this.limitId)&&(identical(other.primary, _this.primary) || other.primary == _this.primary)&&(identical(other.secondary, _this.secondary) || other.secondary == _this.secondary)&&(identical(other.rateLimitReachedType, _this.rateLimitReachedType) || other.rateLimitReachedType == _this.rateLimitReachedType));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexRateLimitSnapshotDto;
  return Object.hash(runtimeType,_this.limitId,_this.primary,_this.secondary,_this.rateLimitReachedType);
}

@override
String toString() {
  final _this = this as CodexRateLimitSnapshotDto;
  return 'CodexRateLimitSnapshotDto(limitId: ${_this.limitId}, primary: ${_this.primary}, secondary: ${_this.secondary}, rateLimitReachedType: ${_this.rateLimitReachedType})';
}


}

/// @nodoc
abstract mixin class $CodexRateLimitSnapshotDtoCopyWith<$Res>  {
  factory $CodexRateLimitSnapshotDtoCopyWith(CodexRateLimitSnapshotDto value, $Res Function(CodexRateLimitSnapshotDto) _then) = _$CodexRateLimitSnapshotDtoCopyWithImpl;
@useResult
$Res call({
 String? limitId, CodexRateLimitWindowDto? primary, CodexRateLimitWindowDto? secondary,@JsonKey(unknownEnumValue: CodexRateLimitReachedType.unknown) CodexRateLimitReachedType? rateLimitReachedType
});


$CodexRateLimitWindowDtoCopyWith<$Res>? get primary;$CodexRateLimitWindowDtoCopyWith<$Res>? get secondary;

}
/// @nodoc
class _$CodexRateLimitSnapshotDtoCopyWithImpl<$Res>
    implements $CodexRateLimitSnapshotDtoCopyWith<$Res> {
  _$CodexRateLimitSnapshotDtoCopyWithImpl(this._self, this._then);

  final CodexRateLimitSnapshotDto _self;
  final $Res Function(CodexRateLimitSnapshotDto) _then;

/// Create a copy of CodexRateLimitSnapshotDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? limitId = freezed,Object? primary = freezed,Object? secondary = freezed,Object? rateLimitReachedType = freezed,}) {
  return _then(CodexRateLimitSnapshotDto(
limitId: freezed == limitId ? _self.limitId : limitId // ignore: cast_nullable_to_non_nullable
as String?,primary: freezed == primary ? _self.primary : primary // ignore: cast_nullable_to_non_nullable
as CodexRateLimitWindowDto?,secondary: freezed == secondary ? _self.secondary : secondary // ignore: cast_nullable_to_non_nullable
as CodexRateLimitWindowDto?,rateLimitReachedType: freezed == rateLimitReachedType ? _self.rateLimitReachedType : rateLimitReachedType // ignore: cast_nullable_to_non_nullable
as CodexRateLimitReachedType?,
  ));
}
/// Create a copy of CodexRateLimitSnapshotDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRateLimitWindowDtoCopyWith<$Res>? get primary {
    if (_self.primary == null) {
    return null;
  }

  return $CodexRateLimitWindowDtoCopyWith<$Res>(_self.primary!, (value) {
    return _then(_self.copyWith(primary: value));
  });
}/// Create a copy of CodexRateLimitSnapshotDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRateLimitWindowDtoCopyWith<$Res>? get secondary {
    if (_self.secondary == null) {
    return null;
  }

  return $CodexRateLimitWindowDtoCopyWith<$Res>(_self.secondary!, (value) {
    return _then(_self.copyWith(secondary: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexRateLimitSnapshotDto implements CodexRateLimitSnapshotDto {
  const _CodexRateLimitSnapshotDto({required this.limitId, required this.primary, required this.secondary, @JsonKey(unknownEnumValue: CodexRateLimitReachedType.unknown) required this.rateLimitReachedType});
  factory _CodexRateLimitSnapshotDto.fromJson(Map<String, dynamic> json) => _$CodexRateLimitSnapshotDtoFromJson(json);

@override final  String? limitId;
@override final  CodexRateLimitWindowDto? primary;
@override final  CodexRateLimitWindowDto? secondary;
/// Set only on the update a refused turn sends.
@override@JsonKey(unknownEnumValue: CodexRateLimitReachedType.unknown) final  CodexRateLimitReachedType? rateLimitReachedType;

/// Create a copy of CodexRateLimitSnapshotDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexRateLimitSnapshotDtoCopyWith<_CodexRateLimitSnapshotDto> get copyWith => __$CodexRateLimitSnapshotDtoCopyWithImpl<_CodexRateLimitSnapshotDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexRateLimitSnapshotDto&&(identical(other.limitId, limitId) || other.limitId == limitId)&&(identical(other.primary, primary) || other.primary == primary)&&(identical(other.secondary, secondary) || other.secondary == secondary)&&(identical(other.rateLimitReachedType, rateLimitReachedType) || other.rateLimitReachedType == rateLimitReachedType));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,limitId,primary,secondary,rateLimitReachedType);
}

@override
String toString() {
    return 'CodexRateLimitSnapshotDto(limitId: $limitId, primary: $primary, secondary: $secondary, rateLimitReachedType: $rateLimitReachedType)';
}


}

/// @nodoc
abstract mixin class _$CodexRateLimitSnapshotDtoCopyWith<$Res> implements $CodexRateLimitSnapshotDtoCopyWith<$Res> {
  factory _$CodexRateLimitSnapshotDtoCopyWith(_CodexRateLimitSnapshotDto value, $Res Function(_CodexRateLimitSnapshotDto) _then) = __$CodexRateLimitSnapshotDtoCopyWithImpl;
@override @useResult
$Res call({
 String? limitId, CodexRateLimitWindowDto? primary, CodexRateLimitWindowDto? secondary,@JsonKey(unknownEnumValue: CodexRateLimitReachedType.unknown) CodexRateLimitReachedType? rateLimitReachedType
});


@override $CodexRateLimitWindowDtoCopyWith<$Res>? get primary;@override $CodexRateLimitWindowDtoCopyWith<$Res>? get secondary;

}
/// @nodoc
class __$CodexRateLimitSnapshotDtoCopyWithImpl<$Res>
    implements _$CodexRateLimitSnapshotDtoCopyWith<$Res> {
  __$CodexRateLimitSnapshotDtoCopyWithImpl(this._self, this._then);

  final _CodexRateLimitSnapshotDto _self;
  final $Res Function(_CodexRateLimitSnapshotDto) _then;

/// Create a copy of CodexRateLimitSnapshotDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? limitId = freezed,Object? primary = freezed,Object? secondary = freezed,Object? rateLimitReachedType = freezed,}) {
  return _then(_CodexRateLimitSnapshotDto(
limitId: freezed == limitId ? _self.limitId : limitId // ignore: cast_nullable_to_non_nullable
as String?,primary: freezed == primary ? _self.primary : primary // ignore: cast_nullable_to_non_nullable
as CodexRateLimitWindowDto?,secondary: freezed == secondary ? _self.secondary : secondary // ignore: cast_nullable_to_non_nullable
as CodexRateLimitWindowDto?,rateLimitReachedType: freezed == rateLimitReachedType ? _self.rateLimitReachedType : rateLimitReachedType // ignore: cast_nullable_to_non_nullable
as CodexRateLimitReachedType?,
  ));
}

/// Create a copy of CodexRateLimitSnapshotDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRateLimitWindowDtoCopyWith<$Res>? get primary {
    if (_self.primary == null) {
    return null;
  }

  return $CodexRateLimitWindowDtoCopyWith<$Res>(_self.primary!, (value) {
    return _then(_self.copyWith(primary: value));
  });
}/// Create a copy of CodexRateLimitSnapshotDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexRateLimitWindowDtoCopyWith<$Res>? get secondary {
    if (_self.secondary == null) {
    return null;
  }

  return $CodexRateLimitWindowDtoCopyWith<$Res>(_self.secondary!, (value) {
    return _then(_self.copyWith(secondary: value));
  });
}
}


/// @nodoc
mixin _$CodexRateLimitWindowDto {

/// 0-100.
 int get usedPercent; int? get windowDurationMins;/// Unix seconds.
 int? get resetsAt;
/// Create a copy of CodexRateLimitWindowDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexRateLimitWindowDtoCopyWith<CodexRateLimitWindowDto> get copyWith => _$CodexRateLimitWindowDtoCopyWithImpl<CodexRateLimitWindowDto>(this as CodexRateLimitWindowDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexRateLimitWindowDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexRateLimitWindowDto&&(identical(other.usedPercent, _this.usedPercent) || other.usedPercent == _this.usedPercent)&&(identical(other.windowDurationMins, _this.windowDurationMins) || other.windowDurationMins == _this.windowDurationMins)&&(identical(other.resetsAt, _this.resetsAt) || other.resetsAt == _this.resetsAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexRateLimitWindowDto;
  return Object.hash(runtimeType,_this.usedPercent,_this.windowDurationMins,_this.resetsAt);
}

@override
String toString() {
  final _this = this as CodexRateLimitWindowDto;
  return 'CodexRateLimitWindowDto(usedPercent: ${_this.usedPercent}, windowDurationMins: ${_this.windowDurationMins}, resetsAt: ${_this.resetsAt})';
}


}

/// @nodoc
abstract mixin class $CodexRateLimitWindowDtoCopyWith<$Res>  {
  factory $CodexRateLimitWindowDtoCopyWith(CodexRateLimitWindowDto value, $Res Function(CodexRateLimitWindowDto) _then) = _$CodexRateLimitWindowDtoCopyWithImpl;
@useResult
$Res call({
 int usedPercent, int? windowDurationMins, int? resetsAt
});




}
/// @nodoc
class _$CodexRateLimitWindowDtoCopyWithImpl<$Res>
    implements $CodexRateLimitWindowDtoCopyWith<$Res> {
  _$CodexRateLimitWindowDtoCopyWithImpl(this._self, this._then);

  final CodexRateLimitWindowDto _self;
  final $Res Function(CodexRateLimitWindowDto) _then;

/// Create a copy of CodexRateLimitWindowDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? usedPercent = null,Object? windowDurationMins = freezed,Object? resetsAt = freezed,}) {
  return _then(CodexRateLimitWindowDto(
usedPercent: null == usedPercent ? _self.usedPercent : usedPercent // ignore: cast_nullable_to_non_nullable
as int,windowDurationMins: freezed == windowDurationMins ? _self.windowDurationMins : windowDurationMins // ignore: cast_nullable_to_non_nullable
as int?,resetsAt: freezed == resetsAt ? _self.resetsAt : resetsAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexRateLimitWindowDto implements CodexRateLimitWindowDto {
  const _CodexRateLimitWindowDto({required this.usedPercent, required this.windowDurationMins, required this.resetsAt});
  factory _CodexRateLimitWindowDto.fromJson(Map<String, dynamic> json) => _$CodexRateLimitWindowDtoFromJson(json);

/// 0-100.
@override final  int usedPercent;
@override final  int? windowDurationMins;
/// Unix seconds.
@override final  int? resetsAt;

/// Create a copy of CodexRateLimitWindowDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexRateLimitWindowDtoCopyWith<_CodexRateLimitWindowDto> get copyWith => __$CodexRateLimitWindowDtoCopyWithImpl<_CodexRateLimitWindowDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexRateLimitWindowDto&&(identical(other.usedPercent, usedPercent) || other.usedPercent == usedPercent)&&(identical(other.windowDurationMins, windowDurationMins) || other.windowDurationMins == windowDurationMins)&&(identical(other.resetsAt, resetsAt) || other.resetsAt == resetsAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,usedPercent,windowDurationMins,resetsAt);
}

@override
String toString() {
    return 'CodexRateLimitWindowDto(usedPercent: $usedPercent, windowDurationMins: $windowDurationMins, resetsAt: $resetsAt)';
}


}

/// @nodoc
abstract mixin class _$CodexRateLimitWindowDtoCopyWith<$Res> implements $CodexRateLimitWindowDtoCopyWith<$Res> {
  factory _$CodexRateLimitWindowDtoCopyWith(_CodexRateLimitWindowDto value, $Res Function(_CodexRateLimitWindowDto) _then) = __$CodexRateLimitWindowDtoCopyWithImpl;
@override @useResult
$Res call({
 int usedPercent, int? windowDurationMins, int? resetsAt
});




}
/// @nodoc
class __$CodexRateLimitWindowDtoCopyWithImpl<$Res>
    implements _$CodexRateLimitWindowDtoCopyWith<$Res> {
  __$CodexRateLimitWindowDtoCopyWithImpl(this._self, this._then);

  final _CodexRateLimitWindowDto _self;
  final $Res Function(_CodexRateLimitWindowDto) _then;

/// Create a copy of CodexRateLimitWindowDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? usedPercent = null,Object? windowDurationMins = freezed,Object? resetsAt = freezed,}) {
  return _then(_CodexRateLimitWindowDto(
usedPercent: null == usedPercent ? _self.usedPercent : usedPercent // ignore: cast_nullable_to_non_nullable
as int,windowDurationMins: freezed == windowDurationMins ? _self.windowDurationMins : windowDurationMins // ignore: cast_nullable_to_non_nullable
as int?,resetsAt: freezed == resetsAt ? _self.resetsAt : resetsAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
