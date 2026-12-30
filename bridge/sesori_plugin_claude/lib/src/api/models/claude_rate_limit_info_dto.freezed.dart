// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'claude_rate_limit_info_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ClaudeRateLimitInfoDto {

@JsonKey(fromJson: _status) ClaudeRateLimitStatus get status;@JsonKey(fromJson: _type) ClaudeRateLimitType get rateLimitType;/// The limit's name as sent, to log an unknown one.
@JsonKey(readValue: _readRateLimitType, fromJson: _textOrNull) String? get rawRateLimitType;/// The share of that limit used. The SDK types leave the unit undocumented;
/// it mirrors the API's unified rate-limit headers, a fraction from 0 to 1.
@JsonKey(fromJson: _finiteOrNull) double? get utilization;/// When that limit's window resets, in Unix seconds as sent: read it with
/// `resetTimeFromUnixSeconds`.
@JsonKey(fromJson: _numOrNull) num? get resetsAt;
/// Create a copy of ClaudeRateLimitInfoDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClaudeRateLimitInfoDtoCopyWith<ClaudeRateLimitInfoDto> get copyWith => _$ClaudeRateLimitInfoDtoCopyWithImpl<ClaudeRateLimitInfoDto>(this as ClaudeRateLimitInfoDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClaudeRateLimitInfoDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClaudeRateLimitInfoDto&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.rateLimitType, _this.rateLimitType) || other.rateLimitType == _this.rateLimitType)&&(identical(other.rawRateLimitType, _this.rawRateLimitType) || other.rawRateLimitType == _this.rawRateLimitType)&&(identical(other.utilization, _this.utilization) || other.utilization == _this.utilization)&&(identical(other.resetsAt, _this.resetsAt) || other.resetsAt == _this.resetsAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ClaudeRateLimitInfoDto;
  return Object.hash(runtimeType,_this.status,_this.rateLimitType,_this.rawRateLimitType,_this.utilization,_this.resetsAt);
}

@override
String toString() {
  final _this = this as ClaudeRateLimitInfoDto;
  return 'ClaudeRateLimitInfoDto(status: ${_this.status}, rateLimitType: ${_this.rateLimitType}, rawRateLimitType: ${_this.rawRateLimitType}, utilization: ${_this.utilization}, resetsAt: ${_this.resetsAt})';
}


}

/// @nodoc
abstract mixin class $ClaudeRateLimitInfoDtoCopyWith<$Res>  {
  factory $ClaudeRateLimitInfoDtoCopyWith(ClaudeRateLimitInfoDto value, $Res Function(ClaudeRateLimitInfoDto) _then) = _$ClaudeRateLimitInfoDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: _status) ClaudeRateLimitStatus status,@JsonKey(fromJson: _type) ClaudeRateLimitType rateLimitType,@JsonKey(readValue: _readRateLimitType, fromJson: _textOrNull) String? rawRateLimitType,@JsonKey(fromJson: _finiteOrNull) double? utilization,@JsonKey(fromJson: _numOrNull) num? resetsAt
});




}
/// @nodoc
class _$ClaudeRateLimitInfoDtoCopyWithImpl<$Res>
    implements $ClaudeRateLimitInfoDtoCopyWith<$Res> {
  _$ClaudeRateLimitInfoDtoCopyWithImpl(this._self, this._then);

  final ClaudeRateLimitInfoDto _self;
  final $Res Function(ClaudeRateLimitInfoDto) _then;

/// Create a copy of ClaudeRateLimitInfoDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? rateLimitType = null,Object? rawRateLimitType = freezed,Object? utilization = freezed,Object? resetsAt = freezed,}) {
  return _then(ClaudeRateLimitInfoDto(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ClaudeRateLimitStatus,rateLimitType: null == rateLimitType ? _self.rateLimitType : rateLimitType // ignore: cast_nullable_to_non_nullable
as ClaudeRateLimitType,rawRateLimitType: freezed == rawRateLimitType ? _self.rawRateLimitType : rawRateLimitType // ignore: cast_nullable_to_non_nullable
as String?,utilization: freezed == utilization ? _self.utilization : utilization // ignore: cast_nullable_to_non_nullable
as double?,resetsAt: freezed == resetsAt ? _self.resetsAt : resetsAt // ignore: cast_nullable_to_non_nullable
as num?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _ClaudeRateLimitInfoDto implements ClaudeRateLimitInfoDto {
  const _ClaudeRateLimitInfoDto({@JsonKey(fromJson: _status) required this.status, @JsonKey(fromJson: _type) required this.rateLimitType, @JsonKey(readValue: _readRateLimitType, fromJson: _textOrNull) required this.rawRateLimitType, @JsonKey(fromJson: _finiteOrNull) required this.utilization, @JsonKey(fromJson: _numOrNull) required this.resetsAt});
  factory _ClaudeRateLimitInfoDto.fromJson(Map<String, dynamic> json) => _$ClaudeRateLimitInfoDtoFromJson(json);

@override@JsonKey(fromJson: _status) final  ClaudeRateLimitStatus status;
@override@JsonKey(fromJson: _type) final  ClaudeRateLimitType rateLimitType;
/// The limit's name as sent, to log an unknown one.
@override@JsonKey(readValue: _readRateLimitType, fromJson: _textOrNull) final  String? rawRateLimitType;
/// The share of that limit used. The SDK types leave the unit undocumented;
/// it mirrors the API's unified rate-limit headers, a fraction from 0 to 1.
@override@JsonKey(fromJson: _finiteOrNull) final  double? utilization;
/// When that limit's window resets, in Unix seconds as sent: read it with
/// `resetTimeFromUnixSeconds`.
@override@JsonKey(fromJson: _numOrNull) final  num? resetsAt;

/// Create a copy of ClaudeRateLimitInfoDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClaudeRateLimitInfoDtoCopyWith<_ClaudeRateLimitInfoDto> get copyWith => __$ClaudeRateLimitInfoDtoCopyWithImpl<_ClaudeRateLimitInfoDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClaudeRateLimitInfoDto&&(identical(other.status, status) || other.status == status)&&(identical(other.rateLimitType, rateLimitType) || other.rateLimitType == rateLimitType)&&(identical(other.rawRateLimitType, rawRateLimitType) || other.rawRateLimitType == rawRateLimitType)&&(identical(other.utilization, utilization) || other.utilization == utilization)&&(identical(other.resetsAt, resetsAt) || other.resetsAt == resetsAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,status,rateLimitType,rawRateLimitType,utilization,resetsAt);
}

@override
String toString() {
    return 'ClaudeRateLimitInfoDto(status: $status, rateLimitType: $rateLimitType, rawRateLimitType: $rawRateLimitType, utilization: $utilization, resetsAt: $resetsAt)';
}


}

/// @nodoc
abstract mixin class _$ClaudeRateLimitInfoDtoCopyWith<$Res> implements $ClaudeRateLimitInfoDtoCopyWith<$Res> {
  factory _$ClaudeRateLimitInfoDtoCopyWith(_ClaudeRateLimitInfoDto value, $Res Function(_ClaudeRateLimitInfoDto) _then) = __$ClaudeRateLimitInfoDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: _status) ClaudeRateLimitStatus status,@JsonKey(fromJson: _type) ClaudeRateLimitType rateLimitType,@JsonKey(readValue: _readRateLimitType, fromJson: _textOrNull) String? rawRateLimitType,@JsonKey(fromJson: _finiteOrNull) double? utilization,@JsonKey(fromJson: _numOrNull) num? resetsAt
});




}
/// @nodoc
class __$ClaudeRateLimitInfoDtoCopyWithImpl<$Res>
    implements _$ClaudeRateLimitInfoDtoCopyWith<$Res> {
  __$ClaudeRateLimitInfoDtoCopyWithImpl(this._self, this._then);

  final _ClaudeRateLimitInfoDto _self;
  final $Res Function(_ClaudeRateLimitInfoDto) _then;

/// Create a copy of ClaudeRateLimitInfoDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? rateLimitType = null,Object? rawRateLimitType = freezed,Object? utilization = freezed,Object? resetsAt = freezed,}) {
  return _then(_ClaudeRateLimitInfoDto(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ClaudeRateLimitStatus,rateLimitType: null == rateLimitType ? _self.rateLimitType : rateLimitType // ignore: cast_nullable_to_non_nullable
as ClaudeRateLimitType,rawRateLimitType: freezed == rawRateLimitType ? _self.rawRateLimitType : rawRateLimitType // ignore: cast_nullable_to_non_nullable
as String?,utilization: freezed == utilization ? _self.utilization : utilization // ignore: cast_nullable_to_non_nullable
as double?,resetsAt: freezed == resetsAt ? _self.resetsAt : resetsAt // ignore: cast_nullable_to_non_nullable
as num?,
  ));
}


}

// dart format on
