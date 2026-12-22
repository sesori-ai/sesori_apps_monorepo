// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'claude_token_usage_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ClaudeTokenUsageDto {

@JsonKey(readValue: _readInput, fromJson: _intOrNull) int? get inputTokens;@JsonKey(readValue: _readCacheRead, fromJson: _intOrNull) int? get cacheReadTokens;@JsonKey(readValue: _readCacheCreation, fromJson: _intOrNull) int? get cacheCreationTokens;@JsonKey(readValue: _readOutput, fromJson: _intOrNull) int? get outputTokens;
/// Create a copy of ClaudeTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClaudeTokenUsageDtoCopyWith<ClaudeTokenUsageDto> get copyWith => _$ClaudeTokenUsageDtoCopyWithImpl<ClaudeTokenUsageDto>(this as ClaudeTokenUsageDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClaudeTokenUsageDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClaudeTokenUsageDto&&(identical(other.inputTokens, _this.inputTokens) || other.inputTokens == _this.inputTokens)&&(identical(other.cacheReadTokens, _this.cacheReadTokens) || other.cacheReadTokens == _this.cacheReadTokens)&&(identical(other.cacheCreationTokens, _this.cacheCreationTokens) || other.cacheCreationTokens == _this.cacheCreationTokens)&&(identical(other.outputTokens, _this.outputTokens) || other.outputTokens == _this.outputTokens));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ClaudeTokenUsageDto;
  return Object.hash(runtimeType,_this.inputTokens,_this.cacheReadTokens,_this.cacheCreationTokens,_this.outputTokens);
}

@override
String toString() {
  final _this = this as ClaudeTokenUsageDto;
  return 'ClaudeTokenUsageDto(inputTokens: ${_this.inputTokens}, cacheReadTokens: ${_this.cacheReadTokens}, cacheCreationTokens: ${_this.cacheCreationTokens}, outputTokens: ${_this.outputTokens})';
}


}

/// @nodoc
abstract mixin class $ClaudeTokenUsageDtoCopyWith<$Res>  {
  factory $ClaudeTokenUsageDtoCopyWith(ClaudeTokenUsageDto value, $Res Function(ClaudeTokenUsageDto) _then) = _$ClaudeTokenUsageDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(readValue: _readInput, fromJson: _intOrNull) int? inputTokens,@JsonKey(readValue: _readCacheRead, fromJson: _intOrNull) int? cacheReadTokens,@JsonKey(readValue: _readCacheCreation, fromJson: _intOrNull) int? cacheCreationTokens,@JsonKey(readValue: _readOutput, fromJson: _intOrNull) int? outputTokens
});




}
/// @nodoc
class _$ClaudeTokenUsageDtoCopyWithImpl<$Res>
    implements $ClaudeTokenUsageDtoCopyWith<$Res> {
  _$ClaudeTokenUsageDtoCopyWithImpl(this._self, this._then);

  final ClaudeTokenUsageDto _self;
  final $Res Function(ClaudeTokenUsageDto) _then;

/// Create a copy of ClaudeTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? inputTokens = freezed,Object? cacheReadTokens = freezed,Object? cacheCreationTokens = freezed,Object? outputTokens = freezed,}) {
  return _then(ClaudeTokenUsageDto(
inputTokens: freezed == inputTokens ? _self.inputTokens : inputTokens // ignore: cast_nullable_to_non_nullable
as int?,cacheReadTokens: freezed == cacheReadTokens ? _self.cacheReadTokens : cacheReadTokens // ignore: cast_nullable_to_non_nullable
as int?,cacheCreationTokens: freezed == cacheCreationTokens ? _self.cacheCreationTokens : cacheCreationTokens // ignore: cast_nullable_to_non_nullable
as int?,outputTokens: freezed == outputTokens ? _self.outputTokens : outputTokens // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _ClaudeTokenUsageDto implements ClaudeTokenUsageDto {
  const _ClaudeTokenUsageDto({@JsonKey(readValue: _readInput, fromJson: _intOrNull) required this.inputTokens, @JsonKey(readValue: _readCacheRead, fromJson: _intOrNull) required this.cacheReadTokens, @JsonKey(readValue: _readCacheCreation, fromJson: _intOrNull) required this.cacheCreationTokens, @JsonKey(readValue: _readOutput, fromJson: _intOrNull) required this.outputTokens});
  factory _ClaudeTokenUsageDto.fromJson(Map<String, dynamic> json) => _$ClaudeTokenUsageDtoFromJson(json);

@override@JsonKey(readValue: _readInput, fromJson: _intOrNull) final  int? inputTokens;
@override@JsonKey(readValue: _readCacheRead, fromJson: _intOrNull) final  int? cacheReadTokens;
@override@JsonKey(readValue: _readCacheCreation, fromJson: _intOrNull) final  int? cacheCreationTokens;
@override@JsonKey(readValue: _readOutput, fromJson: _intOrNull) final  int? outputTokens;

/// Create a copy of ClaudeTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClaudeTokenUsageDtoCopyWith<_ClaudeTokenUsageDto> get copyWith => __$ClaudeTokenUsageDtoCopyWithImpl<_ClaudeTokenUsageDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClaudeTokenUsageDto&&(identical(other.inputTokens, inputTokens) || other.inputTokens == inputTokens)&&(identical(other.cacheReadTokens, cacheReadTokens) || other.cacheReadTokens == cacheReadTokens)&&(identical(other.cacheCreationTokens, cacheCreationTokens) || other.cacheCreationTokens == cacheCreationTokens)&&(identical(other.outputTokens, outputTokens) || other.outputTokens == outputTokens));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,inputTokens,cacheReadTokens,cacheCreationTokens,outputTokens);
}

@override
String toString() {
    return 'ClaudeTokenUsageDto(inputTokens: $inputTokens, cacheReadTokens: $cacheReadTokens, cacheCreationTokens: $cacheCreationTokens, outputTokens: $outputTokens)';
}


}

/// @nodoc
abstract mixin class _$ClaudeTokenUsageDtoCopyWith<$Res> implements $ClaudeTokenUsageDtoCopyWith<$Res> {
  factory _$ClaudeTokenUsageDtoCopyWith(_ClaudeTokenUsageDto value, $Res Function(_ClaudeTokenUsageDto) _then) = __$ClaudeTokenUsageDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(readValue: _readInput, fromJson: _intOrNull) int? inputTokens,@JsonKey(readValue: _readCacheRead, fromJson: _intOrNull) int? cacheReadTokens,@JsonKey(readValue: _readCacheCreation, fromJson: _intOrNull) int? cacheCreationTokens,@JsonKey(readValue: _readOutput, fromJson: _intOrNull) int? outputTokens
});




}
/// @nodoc
class __$ClaudeTokenUsageDtoCopyWithImpl<$Res>
    implements _$ClaudeTokenUsageDtoCopyWith<$Res> {
  __$ClaudeTokenUsageDtoCopyWithImpl(this._self, this._then);

  final _ClaudeTokenUsageDto _self;
  final $Res Function(_ClaudeTokenUsageDto) _then;

/// Create a copy of ClaudeTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? inputTokens = freezed,Object? cacheReadTokens = freezed,Object? cacheCreationTokens = freezed,Object? outputTokens = freezed,}) {
  return _then(_ClaudeTokenUsageDto(
inputTokens: freezed == inputTokens ? _self.inputTokens : inputTokens // ignore: cast_nullable_to_non_nullable
as int?,cacheReadTokens: freezed == cacheReadTokens ? _self.cacheReadTokens : cacheReadTokens // ignore: cast_nullable_to_non_nullable
as int?,cacheCreationTokens: freezed == cacheCreationTokens ? _self.cacheCreationTokens : cacheCreationTokens // ignore: cast_nullable_to_non_nullable
as int?,outputTokens: freezed == outputTokens ? _self.outputTokens : outputTokens // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
