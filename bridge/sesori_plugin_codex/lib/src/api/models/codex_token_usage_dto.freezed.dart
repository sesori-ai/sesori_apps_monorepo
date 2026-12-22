// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'codex_token_usage_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CodexTokenUsageUpdatedDto {

 String get threadId; String get turnId; CodexThreadTokenUsageDto get tokenUsage;
/// Create a copy of CodexTokenUsageUpdatedDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexTokenUsageUpdatedDtoCopyWith<CodexTokenUsageUpdatedDto> get copyWith => _$CodexTokenUsageUpdatedDtoCopyWithImpl<CodexTokenUsageUpdatedDto>(this as CodexTokenUsageUpdatedDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexTokenUsageUpdatedDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexTokenUsageUpdatedDto&&(identical(other.threadId, _this.threadId) || other.threadId == _this.threadId)&&(identical(other.turnId, _this.turnId) || other.turnId == _this.turnId)&&(identical(other.tokenUsage, _this.tokenUsage) || other.tokenUsage == _this.tokenUsage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexTokenUsageUpdatedDto;
  return Object.hash(runtimeType,_this.threadId,_this.turnId,_this.tokenUsage);
}

@override
String toString() {
  final _this = this as CodexTokenUsageUpdatedDto;
  return 'CodexTokenUsageUpdatedDto(threadId: ${_this.threadId}, turnId: ${_this.turnId}, tokenUsage: ${_this.tokenUsage})';
}


}

/// @nodoc
abstract mixin class $CodexTokenUsageUpdatedDtoCopyWith<$Res>  {
  factory $CodexTokenUsageUpdatedDtoCopyWith(CodexTokenUsageUpdatedDto value, $Res Function(CodexTokenUsageUpdatedDto) _then) = _$CodexTokenUsageUpdatedDtoCopyWithImpl;
@useResult
$Res call({
 String threadId, String turnId, CodexThreadTokenUsageDto tokenUsage
});


$CodexThreadTokenUsageDtoCopyWith<$Res> get tokenUsage;

}
/// @nodoc
class _$CodexTokenUsageUpdatedDtoCopyWithImpl<$Res>
    implements $CodexTokenUsageUpdatedDtoCopyWith<$Res> {
  _$CodexTokenUsageUpdatedDtoCopyWithImpl(this._self, this._then);

  final CodexTokenUsageUpdatedDto _self;
  final $Res Function(CodexTokenUsageUpdatedDto) _then;

/// Create a copy of CodexTokenUsageUpdatedDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? threadId = null,Object? turnId = null,Object? tokenUsage = null,}) {
  return _then(CodexTokenUsageUpdatedDto(
threadId: null == threadId ? _self.threadId : threadId // ignore: cast_nullable_to_non_nullable
as String,turnId: null == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String,tokenUsage: null == tokenUsage ? _self.tokenUsage : tokenUsage // ignore: cast_nullable_to_non_nullable
as CodexThreadTokenUsageDto,
  ));
}
/// Create a copy of CodexTokenUsageUpdatedDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexThreadTokenUsageDtoCopyWith<$Res> get tokenUsage {
  
  return $CodexThreadTokenUsageDtoCopyWith<$Res>(_self.tokenUsage, (value) {
    return _then(_self.copyWith(tokenUsage: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexTokenUsageUpdatedDto implements CodexTokenUsageUpdatedDto {
  const _CodexTokenUsageUpdatedDto({required this.threadId, required this.turnId, required this.tokenUsage});
  factory _CodexTokenUsageUpdatedDto.fromJson(Map<String, dynamic> json) => _$CodexTokenUsageUpdatedDtoFromJson(json);

@override final  String threadId;
@override final  String turnId;
@override final  CodexThreadTokenUsageDto tokenUsage;

/// Create a copy of CodexTokenUsageUpdatedDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexTokenUsageUpdatedDtoCopyWith<_CodexTokenUsageUpdatedDto> get copyWith => __$CodexTokenUsageUpdatedDtoCopyWithImpl<_CodexTokenUsageUpdatedDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexTokenUsageUpdatedDto&&(identical(other.threadId, threadId) || other.threadId == threadId)&&(identical(other.turnId, turnId) || other.turnId == turnId)&&(identical(other.tokenUsage, tokenUsage) || other.tokenUsage == tokenUsage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,threadId,turnId,tokenUsage);
}

@override
String toString() {
    return 'CodexTokenUsageUpdatedDto(threadId: $threadId, turnId: $turnId, tokenUsage: $tokenUsage)';
}


}

/// @nodoc
abstract mixin class _$CodexTokenUsageUpdatedDtoCopyWith<$Res> implements $CodexTokenUsageUpdatedDtoCopyWith<$Res> {
  factory _$CodexTokenUsageUpdatedDtoCopyWith(_CodexTokenUsageUpdatedDto value, $Res Function(_CodexTokenUsageUpdatedDto) _then) = __$CodexTokenUsageUpdatedDtoCopyWithImpl;
@override @useResult
$Res call({
 String threadId, String turnId, CodexThreadTokenUsageDto tokenUsage
});


@override $CodexThreadTokenUsageDtoCopyWith<$Res> get tokenUsage;

}
/// @nodoc
class __$CodexTokenUsageUpdatedDtoCopyWithImpl<$Res>
    implements _$CodexTokenUsageUpdatedDtoCopyWith<$Res> {
  __$CodexTokenUsageUpdatedDtoCopyWithImpl(this._self, this._then);

  final _CodexTokenUsageUpdatedDto _self;
  final $Res Function(_CodexTokenUsageUpdatedDto) _then;

/// Create a copy of CodexTokenUsageUpdatedDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? threadId = null,Object? turnId = null,Object? tokenUsage = null,}) {
  return _then(_CodexTokenUsageUpdatedDto(
threadId: null == threadId ? _self.threadId : threadId // ignore: cast_nullable_to_non_nullable
as String,turnId: null == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String,tokenUsage: null == tokenUsage ? _self.tokenUsage : tokenUsage // ignore: cast_nullable_to_non_nullable
as CodexThreadTokenUsageDto,
  ));
}

/// Create a copy of CodexTokenUsageUpdatedDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexThreadTokenUsageDtoCopyWith<$Res> get tokenUsage {
  
  return $CodexThreadTokenUsageDtoCopyWith<$Res>(_self.tokenUsage, (value) {
    return _then(_self.copyWith(tokenUsage: value));
  });
}
}


/// @nodoc
mixin _$CodexThreadTokenUsageDto {

/// Everything the thread spent, restored history included.
 CodexTokenUsageDto get total;/// The latest model call alone.
 CodexTokenUsageDto get last;
/// Create a copy of CodexThreadTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexThreadTokenUsageDtoCopyWith<CodexThreadTokenUsageDto> get copyWith => _$CodexThreadTokenUsageDtoCopyWithImpl<CodexThreadTokenUsageDto>(this as CodexThreadTokenUsageDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexThreadTokenUsageDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexThreadTokenUsageDto&&(identical(other.total, _this.total) || other.total == _this.total)&&(identical(other.last, _this.last) || other.last == _this.last));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexThreadTokenUsageDto;
  return Object.hash(runtimeType,_this.total,_this.last);
}

@override
String toString() {
  final _this = this as CodexThreadTokenUsageDto;
  return 'CodexThreadTokenUsageDto(total: ${_this.total}, last: ${_this.last})';
}


}

/// @nodoc
abstract mixin class $CodexThreadTokenUsageDtoCopyWith<$Res>  {
  factory $CodexThreadTokenUsageDtoCopyWith(CodexThreadTokenUsageDto value, $Res Function(CodexThreadTokenUsageDto) _then) = _$CodexThreadTokenUsageDtoCopyWithImpl;
@useResult
$Res call({
 CodexTokenUsageDto total, CodexTokenUsageDto last
});


$CodexTokenUsageDtoCopyWith<$Res> get total;$CodexTokenUsageDtoCopyWith<$Res> get last;

}
/// @nodoc
class _$CodexThreadTokenUsageDtoCopyWithImpl<$Res>
    implements $CodexThreadTokenUsageDtoCopyWith<$Res> {
  _$CodexThreadTokenUsageDtoCopyWithImpl(this._self, this._then);

  final CodexThreadTokenUsageDto _self;
  final $Res Function(CodexThreadTokenUsageDto) _then;

/// Create a copy of CodexThreadTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? total = null,Object? last = null,}) {
  return _then(CodexThreadTokenUsageDto(
total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as CodexTokenUsageDto,last: null == last ? _self.last : last // ignore: cast_nullable_to_non_nullable
as CodexTokenUsageDto,
  ));
}
/// Create a copy of CodexThreadTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexTokenUsageDtoCopyWith<$Res> get total {
  
  return $CodexTokenUsageDtoCopyWith<$Res>(_self.total, (value) {
    return _then(_self.copyWith(total: value));
  });
}/// Create a copy of CodexThreadTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexTokenUsageDtoCopyWith<$Res> get last {
  
  return $CodexTokenUsageDtoCopyWith<$Res>(_self.last, (value) {
    return _then(_self.copyWith(last: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexThreadTokenUsageDto implements CodexThreadTokenUsageDto {
  const _CodexThreadTokenUsageDto({required this.total, required this.last});
  factory _CodexThreadTokenUsageDto.fromJson(Map<String, dynamic> json) => _$CodexThreadTokenUsageDtoFromJson(json);

/// Everything the thread spent, restored history included.
@override final  CodexTokenUsageDto total;
/// The latest model call alone.
@override final  CodexTokenUsageDto last;

/// Create a copy of CodexThreadTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexThreadTokenUsageDtoCopyWith<_CodexThreadTokenUsageDto> get copyWith => __$CodexThreadTokenUsageDtoCopyWithImpl<_CodexThreadTokenUsageDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexThreadTokenUsageDto&&(identical(other.total, total) || other.total == total)&&(identical(other.last, last) || other.last == last));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,total,last);
}

@override
String toString() {
    return 'CodexThreadTokenUsageDto(total: $total, last: $last)';
}


}

/// @nodoc
abstract mixin class _$CodexThreadTokenUsageDtoCopyWith<$Res> implements $CodexThreadTokenUsageDtoCopyWith<$Res> {
  factory _$CodexThreadTokenUsageDtoCopyWith(_CodexThreadTokenUsageDto value, $Res Function(_CodexThreadTokenUsageDto) _then) = __$CodexThreadTokenUsageDtoCopyWithImpl;
@override @useResult
$Res call({
 CodexTokenUsageDto total, CodexTokenUsageDto last
});


@override $CodexTokenUsageDtoCopyWith<$Res> get total;@override $CodexTokenUsageDtoCopyWith<$Res> get last;

}
/// @nodoc
class __$CodexThreadTokenUsageDtoCopyWithImpl<$Res>
    implements _$CodexThreadTokenUsageDtoCopyWith<$Res> {
  __$CodexThreadTokenUsageDtoCopyWithImpl(this._self, this._then);

  final _CodexThreadTokenUsageDto _self;
  final $Res Function(_CodexThreadTokenUsageDto) _then;

/// Create a copy of CodexThreadTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? total = null,Object? last = null,}) {
  return _then(_CodexThreadTokenUsageDto(
total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as CodexTokenUsageDto,last: null == last ? _self.last : last // ignore: cast_nullable_to_non_nullable
as CodexTokenUsageDto,
  ));
}

/// Create a copy of CodexThreadTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexTokenUsageDtoCopyWith<$Res> get total {
  
  return $CodexTokenUsageDtoCopyWith<$Res>(_self.total, (value) {
    return _then(_self.copyWith(total: value));
  });
}/// Create a copy of CodexThreadTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexTokenUsageDtoCopyWith<$Res> get last {
  
  return $CodexTokenUsageDtoCopyWith<$Res>(_self.last, (value) {
    return _then(_self.copyWith(last: value));
  });
}
}


/// @nodoc
mixin _$CodexTokenUsageDto {

/// Includes both cache counts.
 int get inputTokens; int get cachedInputTokens;/// Null on Codex versions that don't report it.
 int? get cacheWriteInputTokens;/// Includes reasoning.
 int get outputTokens;
/// Create a copy of CodexTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexTokenUsageDtoCopyWith<CodexTokenUsageDto> get copyWith => _$CodexTokenUsageDtoCopyWithImpl<CodexTokenUsageDto>(this as CodexTokenUsageDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexTokenUsageDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexTokenUsageDto&&(identical(other.inputTokens, _this.inputTokens) || other.inputTokens == _this.inputTokens)&&(identical(other.cachedInputTokens, _this.cachedInputTokens) || other.cachedInputTokens == _this.cachedInputTokens)&&(identical(other.cacheWriteInputTokens, _this.cacheWriteInputTokens) || other.cacheWriteInputTokens == _this.cacheWriteInputTokens)&&(identical(other.outputTokens, _this.outputTokens) || other.outputTokens == _this.outputTokens));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexTokenUsageDto;
  return Object.hash(runtimeType,_this.inputTokens,_this.cachedInputTokens,_this.cacheWriteInputTokens,_this.outputTokens);
}

@override
String toString() {
  final _this = this as CodexTokenUsageDto;
  return 'CodexTokenUsageDto(inputTokens: ${_this.inputTokens}, cachedInputTokens: ${_this.cachedInputTokens}, cacheWriteInputTokens: ${_this.cacheWriteInputTokens}, outputTokens: ${_this.outputTokens})';
}


}

/// @nodoc
abstract mixin class $CodexTokenUsageDtoCopyWith<$Res>  {
  factory $CodexTokenUsageDtoCopyWith(CodexTokenUsageDto value, $Res Function(CodexTokenUsageDto) _then) = _$CodexTokenUsageDtoCopyWithImpl;
@useResult
$Res call({
 int inputTokens, int cachedInputTokens, int? cacheWriteInputTokens, int outputTokens
});




}
/// @nodoc
class _$CodexTokenUsageDtoCopyWithImpl<$Res>
    implements $CodexTokenUsageDtoCopyWith<$Res> {
  _$CodexTokenUsageDtoCopyWithImpl(this._self, this._then);

  final CodexTokenUsageDto _self;
  final $Res Function(CodexTokenUsageDto) _then;

/// Create a copy of CodexTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? inputTokens = null,Object? cachedInputTokens = null,Object? cacheWriteInputTokens = freezed,Object? outputTokens = null,}) {
  return _then(CodexTokenUsageDto(
inputTokens: null == inputTokens ? _self.inputTokens : inputTokens // ignore: cast_nullable_to_non_nullable
as int,cachedInputTokens: null == cachedInputTokens ? _self.cachedInputTokens : cachedInputTokens // ignore: cast_nullable_to_non_nullable
as int,cacheWriteInputTokens: freezed == cacheWriteInputTokens ? _self.cacheWriteInputTokens : cacheWriteInputTokens // ignore: cast_nullable_to_non_nullable
as int?,outputTokens: null == outputTokens ? _self.outputTokens : outputTokens // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexTokenUsageDto implements CodexTokenUsageDto {
  const _CodexTokenUsageDto({required this.inputTokens, required this.cachedInputTokens, required this.cacheWriteInputTokens, required this.outputTokens});
  factory _CodexTokenUsageDto.fromJson(Map<String, dynamic> json) => _$CodexTokenUsageDtoFromJson(json);

/// Includes both cache counts.
@override final  int inputTokens;
@override final  int cachedInputTokens;
/// Null on Codex versions that don't report it.
@override final  int? cacheWriteInputTokens;
/// Includes reasoning.
@override final  int outputTokens;

/// Create a copy of CodexTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexTokenUsageDtoCopyWith<_CodexTokenUsageDto> get copyWith => __$CodexTokenUsageDtoCopyWithImpl<_CodexTokenUsageDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexTokenUsageDto&&(identical(other.inputTokens, inputTokens) || other.inputTokens == inputTokens)&&(identical(other.cachedInputTokens, cachedInputTokens) || other.cachedInputTokens == cachedInputTokens)&&(identical(other.cacheWriteInputTokens, cacheWriteInputTokens) || other.cacheWriteInputTokens == cacheWriteInputTokens)&&(identical(other.outputTokens, outputTokens) || other.outputTokens == outputTokens));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,inputTokens,cachedInputTokens,cacheWriteInputTokens,outputTokens);
}

@override
String toString() {
    return 'CodexTokenUsageDto(inputTokens: $inputTokens, cachedInputTokens: $cachedInputTokens, cacheWriteInputTokens: $cacheWriteInputTokens, outputTokens: $outputTokens)';
}


}

/// @nodoc
abstract mixin class _$CodexTokenUsageDtoCopyWith<$Res> implements $CodexTokenUsageDtoCopyWith<$Res> {
  factory _$CodexTokenUsageDtoCopyWith(_CodexTokenUsageDto value, $Res Function(_CodexTokenUsageDto) _then) = __$CodexTokenUsageDtoCopyWithImpl;
@override @useResult
$Res call({
 int inputTokens, int cachedInputTokens, int? cacheWriteInputTokens, int outputTokens
});




}
/// @nodoc
class __$CodexTokenUsageDtoCopyWithImpl<$Res>
    implements _$CodexTokenUsageDtoCopyWith<$Res> {
  __$CodexTokenUsageDtoCopyWithImpl(this._self, this._then);

  final _CodexTokenUsageDto _self;
  final $Res Function(_CodexTokenUsageDto) _then;

/// Create a copy of CodexTokenUsageDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? inputTokens = null,Object? cachedInputTokens = null,Object? cacheWriteInputTokens = freezed,Object? outputTokens = null,}) {
  return _then(_CodexTokenUsageDto(
inputTokens: null == inputTokens ? _self.inputTokens : inputTokens // ignore: cast_nullable_to_non_nullable
as int,cachedInputTokens: null == cachedInputTokens ? _self.cachedInputTokens : cachedInputTokens // ignore: cast_nullable_to_non_nullable
as int,cacheWriteInputTokens: freezed == cacheWriteInputTokens ? _self.cacheWriteInputTokens : cacheWriteInputTokens // ignore: cast_nullable_to_non_nullable
as int?,outputTokens: null == outputTokens ? _self.outputTokens : outputTokens // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
