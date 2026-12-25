// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'record_harness_turn_usage_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RecordHarnessTurnUsageRequest {

 int get schemaVersion; ProductAnalyticsPlatform get platform; String get appVersion; String get name; int get occurredAtMicros; HarnessTurnUsageParams get params;
/// Create a copy of RecordHarnessTurnUsageRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecordHarnessTurnUsageRequestCopyWith<RecordHarnessTurnUsageRequest> get copyWith => _$RecordHarnessTurnUsageRequestCopyWithImpl<RecordHarnessTurnUsageRequest>(this as RecordHarnessTurnUsageRequest, _$identity);

  /// Serializes this RecordHarnessTurnUsageRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RecordHarnessTurnUsageRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecordHarnessTurnUsageRequest&&(identical(other.schemaVersion, _this.schemaVersion) || other.schemaVersion == _this.schemaVersion)&&(identical(other.platform, _this.platform) || other.platform == _this.platform)&&(identical(other.appVersion, _this.appVersion) || other.appVersion == _this.appVersion)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.occurredAtMicros, _this.occurredAtMicros) || other.occurredAtMicros == _this.occurredAtMicros)&&(identical(other.params, _this.params) || other.params == _this.params));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RecordHarnessTurnUsageRequest;
  return Object.hash(runtimeType,_this.schemaVersion,_this.platform,_this.appVersion,_this.name,_this.occurredAtMicros,_this.params);
}

@override
String toString() {
  final _this = this as RecordHarnessTurnUsageRequest;
  return 'RecordHarnessTurnUsageRequest(schemaVersion: ${_this.schemaVersion}, platform: ${_this.platform}, appVersion: ${_this.appVersion}, name: ${_this.name}, occurredAtMicros: ${_this.occurredAtMicros}, params: ${_this.params})';
}


}

/// @nodoc
abstract mixin class $RecordHarnessTurnUsageRequestCopyWith<$Res>  {
  factory $RecordHarnessTurnUsageRequestCopyWith(RecordHarnessTurnUsageRequest value, $Res Function(RecordHarnessTurnUsageRequest) _then) = _$RecordHarnessTurnUsageRequestCopyWithImpl;
@useResult
$Res call({
 int schemaVersion, ProductAnalyticsPlatform platform, String appVersion, String name, int occurredAtMicros, HarnessTurnUsageParams params
});


$HarnessTurnUsageParamsCopyWith<$Res> get params;

}
/// @nodoc
class _$RecordHarnessTurnUsageRequestCopyWithImpl<$Res>
    implements $RecordHarnessTurnUsageRequestCopyWith<$Res> {
  _$RecordHarnessTurnUsageRequestCopyWithImpl(this._self, this._then);

  final RecordHarnessTurnUsageRequest _self;
  final $Res Function(RecordHarnessTurnUsageRequest) _then;

/// Create a copy of RecordHarnessTurnUsageRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? schemaVersion = null,Object? platform = null,Object? appVersion = null,Object? name = null,Object? occurredAtMicros = null,Object? params = null,}) {
  return _then(RecordHarnessTurnUsageRequest(
schemaVersion: null == schemaVersion ? _self.schemaVersion : schemaVersion // ignore: cast_nullable_to_non_nullable
as int,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as ProductAnalyticsPlatform,appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,occurredAtMicros: null == occurredAtMicros ? _self.occurredAtMicros : occurredAtMicros // ignore: cast_nullable_to_non_nullable
as int,params: null == params ? _self.params : params // ignore: cast_nullable_to_non_nullable
as HarnessTurnUsageParams,
  ));
}
/// Create a copy of RecordHarnessTurnUsageRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HarnessTurnUsageParamsCopyWith<$Res> get params {
  
  return $HarnessTurnUsageParamsCopyWith<$Res>(_self.params, (value) {
    return _then(_self.copyWith(params: value));
  });
}
}



/// @nodoc
@JsonSerializable(createFactory: false)

class _RecordHarnessTurnUsageRequest implements RecordHarnessTurnUsageRequest {
  const _RecordHarnessTurnUsageRequest({this.schemaVersion = 1, required this.platform, required this.appVersion, this.name = "harness_turn_usage", required this.occurredAtMicros, required this.params});
  

@override@JsonKey() final  int schemaVersion;
@override final  ProductAnalyticsPlatform platform;
@override final  String appVersion;
@override@JsonKey() final  String name;
@override final  int occurredAtMicros;
@override final  HarnessTurnUsageParams params;

/// Create a copy of RecordHarnessTurnUsageRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecordHarnessTurnUsageRequestCopyWith<_RecordHarnessTurnUsageRequest> get copyWith => __$RecordHarnessTurnUsageRequestCopyWithImpl<_RecordHarnessTurnUsageRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RecordHarnessTurnUsageRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecordHarnessTurnUsageRequest&&(identical(other.schemaVersion, schemaVersion) || other.schemaVersion == schemaVersion)&&(identical(other.platform, platform) || other.platform == platform)&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion)&&(identical(other.name, name) || other.name == name)&&(identical(other.occurredAtMicros, occurredAtMicros) || other.occurredAtMicros == occurredAtMicros)&&(identical(other.params, params) || other.params == params));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,schemaVersion,platform,appVersion,name,occurredAtMicros,params);
}

@override
String toString() {
    return 'RecordHarnessTurnUsageRequest(schemaVersion: $schemaVersion, platform: $platform, appVersion: $appVersion, name: $name, occurredAtMicros: $occurredAtMicros, params: $params)';
}


}

/// @nodoc
abstract mixin class _$RecordHarnessTurnUsageRequestCopyWith<$Res> implements $RecordHarnessTurnUsageRequestCopyWith<$Res> {
  factory _$RecordHarnessTurnUsageRequestCopyWith(_RecordHarnessTurnUsageRequest value, $Res Function(_RecordHarnessTurnUsageRequest) _then) = __$RecordHarnessTurnUsageRequestCopyWithImpl;
@override @useResult
$Res call({
 int schemaVersion, ProductAnalyticsPlatform platform, String appVersion, String name, int occurredAtMicros, HarnessTurnUsageParams params
});


@override $HarnessTurnUsageParamsCopyWith<$Res> get params;

}
/// @nodoc
class __$RecordHarnessTurnUsageRequestCopyWithImpl<$Res>
    implements _$RecordHarnessTurnUsageRequestCopyWith<$Res> {
  __$RecordHarnessTurnUsageRequestCopyWithImpl(this._self, this._then);

  final _RecordHarnessTurnUsageRequest _self;
  final $Res Function(_RecordHarnessTurnUsageRequest) _then;

/// Create a copy of RecordHarnessTurnUsageRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? schemaVersion = null,Object? platform = null,Object? appVersion = null,Object? name = null,Object? occurredAtMicros = null,Object? params = null,}) {
  return _then(_RecordHarnessTurnUsageRequest(
schemaVersion: null == schemaVersion ? _self.schemaVersion : schemaVersion // ignore: cast_nullable_to_non_nullable
as int,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as ProductAnalyticsPlatform,appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,occurredAtMicros: null == occurredAtMicros ? _self.occurredAtMicros : occurredAtMicros // ignore: cast_nullable_to_non_nullable
as int,params: null == params ? _self.params : params // ignore: cast_nullable_to_non_nullable
as HarnessTurnUsageParams,
  ));
}

/// Create a copy of RecordHarnessTurnUsageRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HarnessTurnUsageParamsCopyWith<$Res> get params {
  
  return $HarnessTurnUsageParamsCopyWith<$Res>(_self.params, (value) {
    return _then(_self.copyWith(params: value));
  });
}
}

/// @nodoc
mixin _$HarnessTurnUsageParams {

 ProductAnalyticsHarness get harness;@JsonKey(name: "input_tokens") String get inputTokens;@JsonKey(name: "cache_read_tokens", includeIfNull: false) String? get cacheReadTokens;@JsonKey(name: "cache_write_tokens", includeIfNull: false) String? get cacheWriteTokens;@JsonKey(name: "output_tokens") String get outputTokens;
/// Create a copy of HarnessTurnUsageParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HarnessTurnUsageParamsCopyWith<HarnessTurnUsageParams> get copyWith => _$HarnessTurnUsageParamsCopyWithImpl<HarnessTurnUsageParams>(this as HarnessTurnUsageParams, _$identity);

  /// Serializes this HarnessTurnUsageParams to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HarnessTurnUsageParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HarnessTurnUsageParams&&(identical(other.harness, _this.harness) || other.harness == _this.harness)&&(identical(other.inputTokens, _this.inputTokens) || other.inputTokens == _this.inputTokens)&&(identical(other.cacheReadTokens, _this.cacheReadTokens) || other.cacheReadTokens == _this.cacheReadTokens)&&(identical(other.cacheWriteTokens, _this.cacheWriteTokens) || other.cacheWriteTokens == _this.cacheWriteTokens)&&(identical(other.outputTokens, _this.outputTokens) || other.outputTokens == _this.outputTokens));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HarnessTurnUsageParams;
  return Object.hash(runtimeType,_this.harness,_this.inputTokens,_this.cacheReadTokens,_this.cacheWriteTokens,_this.outputTokens);
}

@override
String toString() {
  final _this = this as HarnessTurnUsageParams;
  return 'HarnessTurnUsageParams(harness: ${_this.harness}, inputTokens: ${_this.inputTokens}, cacheReadTokens: ${_this.cacheReadTokens}, cacheWriteTokens: ${_this.cacheWriteTokens}, outputTokens: ${_this.outputTokens})';
}


}

/// @nodoc
abstract mixin class $HarnessTurnUsageParamsCopyWith<$Res>  {
  factory $HarnessTurnUsageParamsCopyWith(HarnessTurnUsageParams value, $Res Function(HarnessTurnUsageParams) _then) = _$HarnessTurnUsageParamsCopyWithImpl;
@useResult
$Res call({
 ProductAnalyticsHarness harness,@JsonKey(name: "input_tokens") String inputTokens,@JsonKey(name: "cache_read_tokens", includeIfNull: false) String? cacheReadTokens,@JsonKey(name: "cache_write_tokens", includeIfNull: false) String? cacheWriteTokens,@JsonKey(name: "output_tokens") String outputTokens
});




}
/// @nodoc
class _$HarnessTurnUsageParamsCopyWithImpl<$Res>
    implements $HarnessTurnUsageParamsCopyWith<$Res> {
  _$HarnessTurnUsageParamsCopyWithImpl(this._self, this._then);

  final HarnessTurnUsageParams _self;
  final $Res Function(HarnessTurnUsageParams) _then;

/// Create a copy of HarnessTurnUsageParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? harness = null,Object? inputTokens = null,Object? cacheReadTokens = freezed,Object? cacheWriteTokens = freezed,Object? outputTokens = null,}) {
  return _then(HarnessTurnUsageParams(
harness: null == harness ? _self.harness : harness // ignore: cast_nullable_to_non_nullable
as ProductAnalyticsHarness,inputTokens: null == inputTokens ? _self.inputTokens : inputTokens // ignore: cast_nullable_to_non_nullable
as String,cacheReadTokens: freezed == cacheReadTokens ? _self.cacheReadTokens : cacheReadTokens // ignore: cast_nullable_to_non_nullable
as String?,cacheWriteTokens: freezed == cacheWriteTokens ? _self.cacheWriteTokens : cacheWriteTokens // ignore: cast_nullable_to_non_nullable
as String?,outputTokens: null == outputTokens ? _self.outputTokens : outputTokens // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createFactory: false)

class _HarnessTurnUsageParams implements HarnessTurnUsageParams {
  const _HarnessTurnUsageParams({required this.harness, @JsonKey(name: "input_tokens") required this.inputTokens, @JsonKey(name: "cache_read_tokens", includeIfNull: false) required this.cacheReadTokens, @JsonKey(name: "cache_write_tokens", includeIfNull: false) required this.cacheWriteTokens, @JsonKey(name: "output_tokens") required this.outputTokens});
  

@override final  ProductAnalyticsHarness harness;
@override@JsonKey(name: "input_tokens") final  String inputTokens;
@override@JsonKey(name: "cache_read_tokens", includeIfNull: false) final  String? cacheReadTokens;
@override@JsonKey(name: "cache_write_tokens", includeIfNull: false) final  String? cacheWriteTokens;
@override@JsonKey(name: "output_tokens") final  String outputTokens;

/// Create a copy of HarnessTurnUsageParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HarnessTurnUsageParamsCopyWith<_HarnessTurnUsageParams> get copyWith => __$HarnessTurnUsageParamsCopyWithImpl<_HarnessTurnUsageParams>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HarnessTurnUsageParamsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HarnessTurnUsageParams&&(identical(other.harness, harness) || other.harness == harness)&&(identical(other.inputTokens, inputTokens) || other.inputTokens == inputTokens)&&(identical(other.cacheReadTokens, cacheReadTokens) || other.cacheReadTokens == cacheReadTokens)&&(identical(other.cacheWriteTokens, cacheWriteTokens) || other.cacheWriteTokens == cacheWriteTokens)&&(identical(other.outputTokens, outputTokens) || other.outputTokens == outputTokens));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,harness,inputTokens,cacheReadTokens,cacheWriteTokens,outputTokens);
}

@override
String toString() {
    return 'HarnessTurnUsageParams(harness: $harness, inputTokens: $inputTokens, cacheReadTokens: $cacheReadTokens, cacheWriteTokens: $cacheWriteTokens, outputTokens: $outputTokens)';
}


}

/// @nodoc
abstract mixin class _$HarnessTurnUsageParamsCopyWith<$Res> implements $HarnessTurnUsageParamsCopyWith<$Res> {
  factory _$HarnessTurnUsageParamsCopyWith(_HarnessTurnUsageParams value, $Res Function(_HarnessTurnUsageParams) _then) = __$HarnessTurnUsageParamsCopyWithImpl;
@override @useResult
$Res call({
 ProductAnalyticsHarness harness,@JsonKey(name: "input_tokens") String inputTokens,@JsonKey(name: "cache_read_tokens", includeIfNull: false) String? cacheReadTokens,@JsonKey(name: "cache_write_tokens", includeIfNull: false) String? cacheWriteTokens,@JsonKey(name: "output_tokens") String outputTokens
});




}
/// @nodoc
class __$HarnessTurnUsageParamsCopyWithImpl<$Res>
    implements _$HarnessTurnUsageParamsCopyWith<$Res> {
  __$HarnessTurnUsageParamsCopyWithImpl(this._self, this._then);

  final _HarnessTurnUsageParams _self;
  final $Res Function(_HarnessTurnUsageParams) _then;

/// Create a copy of HarnessTurnUsageParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? harness = null,Object? inputTokens = null,Object? cacheReadTokens = freezed,Object? cacheWriteTokens = freezed,Object? outputTokens = null,}) {
  return _then(_HarnessTurnUsageParams(
harness: null == harness ? _self.harness : harness // ignore: cast_nullable_to_non_nullable
as ProductAnalyticsHarness,inputTokens: null == inputTokens ? _self.inputTokens : inputTokens // ignore: cast_nullable_to_non_nullable
as String,cacheReadTokens: freezed == cacheReadTokens ? _self.cacheReadTokens : cacheReadTokens // ignore: cast_nullable_to_non_nullable
as String?,cacheWriteTokens: freezed == cacheWriteTokens ? _self.cacheWriteTokens : cacheWriteTokens // ignore: cast_nullable_to_non_nullable
as String?,outputTokens: null == outputTokens ? _self.outputTokens : outputTokens // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
