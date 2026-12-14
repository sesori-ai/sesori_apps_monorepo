// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'claude_usage_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ClaudeUsageDto {

/// False for API-key, Bedrock and Vertex logins, whose plans have no
/// rate limits; [rateLimits] is then null.
@JsonKey(name: "rate_limits_available") bool? get rateLimitsAvailable;@JsonKey(name: "rate_limits") ClaudeUsageRateLimitsDto? get rateLimits;
/// Create a copy of ClaudeUsageDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClaudeUsageDtoCopyWith<ClaudeUsageDto> get copyWith => _$ClaudeUsageDtoCopyWithImpl<ClaudeUsageDto>(this as ClaudeUsageDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClaudeUsageDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClaudeUsageDto&&(identical(other.rateLimitsAvailable, _this.rateLimitsAvailable) || other.rateLimitsAvailable == _this.rateLimitsAvailable)&&(identical(other.rateLimits, _this.rateLimits) || other.rateLimits == _this.rateLimits));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ClaudeUsageDto;
  return Object.hash(runtimeType,_this.rateLimitsAvailable,_this.rateLimits);
}

@override
String toString() {
  final _this = this as ClaudeUsageDto;
  return 'ClaudeUsageDto(rateLimitsAvailable: ${_this.rateLimitsAvailable}, rateLimits: ${_this.rateLimits})';
}


}

/// @nodoc
abstract mixin class $ClaudeUsageDtoCopyWith<$Res>  {
  factory $ClaudeUsageDtoCopyWith(ClaudeUsageDto value, $Res Function(ClaudeUsageDto) _then) = _$ClaudeUsageDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "rate_limits_available") bool? rateLimitsAvailable,@JsonKey(name: "rate_limits") ClaudeUsageRateLimitsDto? rateLimits
});


$ClaudeUsageRateLimitsDtoCopyWith<$Res>? get rateLimits;

}
/// @nodoc
class _$ClaudeUsageDtoCopyWithImpl<$Res>
    implements $ClaudeUsageDtoCopyWith<$Res> {
  _$ClaudeUsageDtoCopyWithImpl(this._self, this._then);

  final ClaudeUsageDto _self;
  final $Res Function(ClaudeUsageDto) _then;

/// Create a copy of ClaudeUsageDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rateLimitsAvailable = freezed,Object? rateLimits = freezed,}) {
  return _then(ClaudeUsageDto(
rateLimitsAvailable: freezed == rateLimitsAvailable ? _self.rateLimitsAvailable : rateLimitsAvailable // ignore: cast_nullable_to_non_nullable
as bool?,rateLimits: freezed == rateLimits ? _self.rateLimits : rateLimits // ignore: cast_nullable_to_non_nullable
as ClaudeUsageRateLimitsDto?,
  ));
}
/// Create a copy of ClaudeUsageDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClaudeUsageRateLimitsDtoCopyWith<$Res>? get rateLimits {
    if (_self.rateLimits == null) {
    return null;
  }

  return $ClaudeUsageRateLimitsDtoCopyWith<$Res>(_self.rateLimits!, (value) {
    return _then(_self.copyWith(rateLimits: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _ClaudeUsageDto implements ClaudeUsageDto {
  const _ClaudeUsageDto({@JsonKey(name: "rate_limits_available") required this.rateLimitsAvailable, @JsonKey(name: "rate_limits") required this.rateLimits});
  factory _ClaudeUsageDto.fromJson(Map<String, dynamic> json) => _$ClaudeUsageDtoFromJson(json);

/// False for API-key, Bedrock and Vertex logins, whose plans have no
/// rate limits; [rateLimits] is then null.
@override@JsonKey(name: "rate_limits_available") final  bool? rateLimitsAvailable;
@override@JsonKey(name: "rate_limits") final  ClaudeUsageRateLimitsDto? rateLimits;

/// Create a copy of ClaudeUsageDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClaudeUsageDtoCopyWith<_ClaudeUsageDto> get copyWith => __$ClaudeUsageDtoCopyWithImpl<_ClaudeUsageDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClaudeUsageDto&&(identical(other.rateLimitsAvailable, rateLimitsAvailable) || other.rateLimitsAvailable == rateLimitsAvailable)&&(identical(other.rateLimits, rateLimits) || other.rateLimits == rateLimits));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,rateLimitsAvailable,rateLimits);
}

@override
String toString() {
    return 'ClaudeUsageDto(rateLimitsAvailable: $rateLimitsAvailable, rateLimits: $rateLimits)';
}


}

/// @nodoc
abstract mixin class _$ClaudeUsageDtoCopyWith<$Res> implements $ClaudeUsageDtoCopyWith<$Res> {
  factory _$ClaudeUsageDtoCopyWith(_ClaudeUsageDto value, $Res Function(_ClaudeUsageDto) _then) = __$ClaudeUsageDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "rate_limits_available") bool? rateLimitsAvailable,@JsonKey(name: "rate_limits") ClaudeUsageRateLimitsDto? rateLimits
});


@override $ClaudeUsageRateLimitsDtoCopyWith<$Res>? get rateLimits;

}
/// @nodoc
class __$ClaudeUsageDtoCopyWithImpl<$Res>
    implements _$ClaudeUsageDtoCopyWith<$Res> {
  __$ClaudeUsageDtoCopyWithImpl(this._self, this._then);

  final _ClaudeUsageDto _self;
  final $Res Function(_ClaudeUsageDto) _then;

/// Create a copy of ClaudeUsageDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rateLimitsAvailable = freezed,Object? rateLimits = freezed,}) {
  return _then(_ClaudeUsageDto(
rateLimitsAvailable: freezed == rateLimitsAvailable ? _self.rateLimitsAvailable : rateLimitsAvailable // ignore: cast_nullable_to_non_nullable
as bool?,rateLimits: freezed == rateLimits ? _self.rateLimits : rateLimits // ignore: cast_nullable_to_non_nullable
as ClaudeUsageRateLimitsDto?,
  ));
}

/// Create a copy of ClaudeUsageDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClaudeUsageRateLimitsDtoCopyWith<$Res>? get rateLimits {
    if (_self.rateLimits == null) {
    return null;
  }

  return $ClaudeUsageRateLimitsDtoCopyWith<$Res>(_self.rateLimits!, (value) {
    return _then(_self.copyWith(rateLimits: value));
  });
}
}


/// @nodoc
mixin _$ClaudeUsageRateLimitsDto {

/// The weekly window across all models.
@JsonKey(name: "seven_day") ClaudeUsageWindowDto? get sevenDay;
/// Create a copy of ClaudeUsageRateLimitsDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClaudeUsageRateLimitsDtoCopyWith<ClaudeUsageRateLimitsDto> get copyWith => _$ClaudeUsageRateLimitsDtoCopyWithImpl<ClaudeUsageRateLimitsDto>(this as ClaudeUsageRateLimitsDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClaudeUsageRateLimitsDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClaudeUsageRateLimitsDto&&(identical(other.sevenDay, _this.sevenDay) || other.sevenDay == _this.sevenDay));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ClaudeUsageRateLimitsDto;
  return Object.hash(runtimeType,_this.sevenDay);
}

@override
String toString() {
  final _this = this as ClaudeUsageRateLimitsDto;
  return 'ClaudeUsageRateLimitsDto(sevenDay: ${_this.sevenDay})';
}


}

/// @nodoc
abstract mixin class $ClaudeUsageRateLimitsDtoCopyWith<$Res>  {
  factory $ClaudeUsageRateLimitsDtoCopyWith(ClaudeUsageRateLimitsDto value, $Res Function(ClaudeUsageRateLimitsDto) _then) = _$ClaudeUsageRateLimitsDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "seven_day") ClaudeUsageWindowDto? sevenDay
});


$ClaudeUsageWindowDtoCopyWith<$Res>? get sevenDay;

}
/// @nodoc
class _$ClaudeUsageRateLimitsDtoCopyWithImpl<$Res>
    implements $ClaudeUsageRateLimitsDtoCopyWith<$Res> {
  _$ClaudeUsageRateLimitsDtoCopyWithImpl(this._self, this._then);

  final ClaudeUsageRateLimitsDto _self;
  final $Res Function(ClaudeUsageRateLimitsDto) _then;

/// Create a copy of ClaudeUsageRateLimitsDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sevenDay = freezed,}) {
  return _then(ClaudeUsageRateLimitsDto(
sevenDay: freezed == sevenDay ? _self.sevenDay : sevenDay // ignore: cast_nullable_to_non_nullable
as ClaudeUsageWindowDto?,
  ));
}
/// Create a copy of ClaudeUsageRateLimitsDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClaudeUsageWindowDtoCopyWith<$Res>? get sevenDay {
    if (_self.sevenDay == null) {
    return null;
  }

  return $ClaudeUsageWindowDtoCopyWith<$Res>(_self.sevenDay!, (value) {
    return _then(_self.copyWith(sevenDay: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _ClaudeUsageRateLimitsDto implements ClaudeUsageRateLimitsDto {
  const _ClaudeUsageRateLimitsDto({@JsonKey(name: "seven_day") required this.sevenDay});
  factory _ClaudeUsageRateLimitsDto.fromJson(Map<String, dynamic> json) => _$ClaudeUsageRateLimitsDtoFromJson(json);

/// The weekly window across all models.
@override@JsonKey(name: "seven_day") final  ClaudeUsageWindowDto? sevenDay;

/// Create a copy of ClaudeUsageRateLimitsDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClaudeUsageRateLimitsDtoCopyWith<_ClaudeUsageRateLimitsDto> get copyWith => __$ClaudeUsageRateLimitsDtoCopyWithImpl<_ClaudeUsageRateLimitsDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClaudeUsageRateLimitsDto&&(identical(other.sevenDay, sevenDay) || other.sevenDay == sevenDay));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sevenDay);
}

@override
String toString() {
    return 'ClaudeUsageRateLimitsDto(sevenDay: $sevenDay)';
}


}

/// @nodoc
abstract mixin class _$ClaudeUsageRateLimitsDtoCopyWith<$Res> implements $ClaudeUsageRateLimitsDtoCopyWith<$Res> {
  factory _$ClaudeUsageRateLimitsDtoCopyWith(_ClaudeUsageRateLimitsDto value, $Res Function(_ClaudeUsageRateLimitsDto) _then) = __$ClaudeUsageRateLimitsDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "seven_day") ClaudeUsageWindowDto? sevenDay
});


@override $ClaudeUsageWindowDtoCopyWith<$Res>? get sevenDay;

}
/// @nodoc
class __$ClaudeUsageRateLimitsDtoCopyWithImpl<$Res>
    implements _$ClaudeUsageRateLimitsDtoCopyWith<$Res> {
  __$ClaudeUsageRateLimitsDtoCopyWithImpl(this._self, this._then);

  final _ClaudeUsageRateLimitsDto _self;
  final $Res Function(_ClaudeUsageRateLimitsDto) _then;

/// Create a copy of ClaudeUsageRateLimitsDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sevenDay = freezed,}) {
  return _then(_ClaudeUsageRateLimitsDto(
sevenDay: freezed == sevenDay ? _self.sevenDay : sevenDay // ignore: cast_nullable_to_non_nullable
as ClaudeUsageWindowDto?,
  ));
}

/// Create a copy of ClaudeUsageRateLimitsDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClaudeUsageWindowDtoCopyWith<$Res>? get sevenDay {
    if (_self.sevenDay == null) {
    return null;
  }

  return $ClaudeUsageWindowDtoCopyWith<$Res>(_self.sevenDay!, (value) {
    return _then(_self.copyWith(sevenDay: value));
  });
}
}


/// @nodoc
mixin _$ClaudeUsageWindowDto {

/// Percentage of the window used, 0-100.
 double? get utilization;/// ISO 8601 time the window resets.
@JsonKey(name: "resets_at") String? get resetsAt;
/// Create a copy of ClaudeUsageWindowDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClaudeUsageWindowDtoCopyWith<ClaudeUsageWindowDto> get copyWith => _$ClaudeUsageWindowDtoCopyWithImpl<ClaudeUsageWindowDto>(this as ClaudeUsageWindowDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClaudeUsageWindowDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClaudeUsageWindowDto&&(identical(other.utilization, _this.utilization) || other.utilization == _this.utilization)&&(identical(other.resetsAt, _this.resetsAt) || other.resetsAt == _this.resetsAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ClaudeUsageWindowDto;
  return Object.hash(runtimeType,_this.utilization,_this.resetsAt);
}

@override
String toString() {
  final _this = this as ClaudeUsageWindowDto;
  return 'ClaudeUsageWindowDto(utilization: ${_this.utilization}, resetsAt: ${_this.resetsAt})';
}


}

/// @nodoc
abstract mixin class $ClaudeUsageWindowDtoCopyWith<$Res>  {
  factory $ClaudeUsageWindowDtoCopyWith(ClaudeUsageWindowDto value, $Res Function(ClaudeUsageWindowDto) _then) = _$ClaudeUsageWindowDtoCopyWithImpl;
@useResult
$Res call({
 double? utilization,@JsonKey(name: "resets_at") String? resetsAt
});




}
/// @nodoc
class _$ClaudeUsageWindowDtoCopyWithImpl<$Res>
    implements $ClaudeUsageWindowDtoCopyWith<$Res> {
  _$ClaudeUsageWindowDtoCopyWithImpl(this._self, this._then);

  final ClaudeUsageWindowDto _self;
  final $Res Function(ClaudeUsageWindowDto) _then;

/// Create a copy of ClaudeUsageWindowDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? utilization = freezed,Object? resetsAt = freezed,}) {
  return _then(ClaudeUsageWindowDto(
utilization: freezed == utilization ? _self.utilization : utilization // ignore: cast_nullable_to_non_nullable
as double?,resetsAt: freezed == resetsAt ? _self.resetsAt : resetsAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _ClaudeUsageWindowDto implements ClaudeUsageWindowDto {
  const _ClaudeUsageWindowDto({required this.utilization, @JsonKey(name: "resets_at") required this.resetsAt});
  factory _ClaudeUsageWindowDto.fromJson(Map<String, dynamic> json) => _$ClaudeUsageWindowDtoFromJson(json);

/// Percentage of the window used, 0-100.
@override final  double? utilization;
/// ISO 8601 time the window resets.
@override@JsonKey(name: "resets_at") final  String? resetsAt;

/// Create a copy of ClaudeUsageWindowDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClaudeUsageWindowDtoCopyWith<_ClaudeUsageWindowDto> get copyWith => __$ClaudeUsageWindowDtoCopyWithImpl<_ClaudeUsageWindowDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClaudeUsageWindowDto&&(identical(other.utilization, utilization) || other.utilization == utilization)&&(identical(other.resetsAt, resetsAt) || other.resetsAt == resetsAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,utilization,resetsAt);
}

@override
String toString() {
    return 'ClaudeUsageWindowDto(utilization: $utilization, resetsAt: $resetsAt)';
}


}

/// @nodoc
abstract mixin class _$ClaudeUsageWindowDtoCopyWith<$Res> implements $ClaudeUsageWindowDtoCopyWith<$Res> {
  factory _$ClaudeUsageWindowDtoCopyWith(_ClaudeUsageWindowDto value, $Res Function(_ClaudeUsageWindowDto) _then) = __$ClaudeUsageWindowDtoCopyWithImpl;
@override @useResult
$Res call({
 double? utilization,@JsonKey(name: "resets_at") String? resetsAt
});




}
/// @nodoc
class __$ClaudeUsageWindowDtoCopyWithImpl<$Res>
    implements _$ClaudeUsageWindowDtoCopyWith<$Res> {
  __$ClaudeUsageWindowDtoCopyWithImpl(this._self, this._then);

  final _ClaudeUsageWindowDto _self;
  final $Res Function(_ClaudeUsageWindowDto) _then;

/// Create a copy of ClaudeUsageWindowDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? utilization = freezed,Object? resetsAt = freezed,}) {
  return _then(_ClaudeUsageWindowDto(
utilization: freezed == utilization ? _self.utilization : utilization // ignore: cast_nullable_to_non_nullable
as double?,resetsAt: freezed == resetsAt ? _self.resetsAt : resetsAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
