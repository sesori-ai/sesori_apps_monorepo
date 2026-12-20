// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'generate_voice_summary_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GenerateVoiceSummaryResponse {

 String get summary;/// How long the model took to write [summary], in milliseconds.
 int get generationMs;
/// Create a copy of GenerateVoiceSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GenerateVoiceSummaryResponseCopyWith<GenerateVoiceSummaryResponse> get copyWith => _$GenerateVoiceSummaryResponseCopyWithImpl<GenerateVoiceSummaryResponse>(this as GenerateVoiceSummaryResponse, _$identity);

  /// Serializes this GenerateVoiceSummaryResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GenerateVoiceSummaryResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GenerateVoiceSummaryResponse&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.generationMs, _this.generationMs) || other.generationMs == _this.generationMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GenerateVoiceSummaryResponse;
  return Object.hash(runtimeType,_this.summary,_this.generationMs);
}

@override
String toString() {
  final _this = this as GenerateVoiceSummaryResponse;
  return 'GenerateVoiceSummaryResponse(summary: ${_this.summary}, generationMs: ${_this.generationMs})';
}


}

/// @nodoc
abstract mixin class $GenerateVoiceSummaryResponseCopyWith<$Res>  {
  factory $GenerateVoiceSummaryResponseCopyWith(GenerateVoiceSummaryResponse value, $Res Function(GenerateVoiceSummaryResponse) _then) = _$GenerateVoiceSummaryResponseCopyWithImpl;
@useResult
$Res call({
 String summary, int generationMs
});




}
/// @nodoc
class _$GenerateVoiceSummaryResponseCopyWithImpl<$Res>
    implements $GenerateVoiceSummaryResponseCopyWith<$Res> {
  _$GenerateVoiceSummaryResponseCopyWithImpl(this._self, this._then);

  final GenerateVoiceSummaryResponse _self;
  final $Res Function(GenerateVoiceSummaryResponse) _then;

/// Create a copy of GenerateVoiceSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? summary = null,Object? generationMs = null,}) {
  return _then(GenerateVoiceSummaryResponse(
summary: null == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String,generationMs: null == generationMs ? _self.generationMs : generationMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _GenerateVoiceSummaryResponse implements GenerateVoiceSummaryResponse {
  const _GenerateVoiceSummaryResponse({required this.summary, required this.generationMs});
  factory _GenerateVoiceSummaryResponse.fromJson(Map<String, dynamic> json) => _$GenerateVoiceSummaryResponseFromJson(json);

@override final  String summary;
/// How long the model took to write [summary], in milliseconds.
@override final  int generationMs;

/// Create a copy of GenerateVoiceSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GenerateVoiceSummaryResponseCopyWith<_GenerateVoiceSummaryResponse> get copyWith => __$GenerateVoiceSummaryResponseCopyWithImpl<_GenerateVoiceSummaryResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GenerateVoiceSummaryResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GenerateVoiceSummaryResponse&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.generationMs, generationMs) || other.generationMs == generationMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,summary,generationMs);
}

@override
String toString() {
    return 'GenerateVoiceSummaryResponse(summary: $summary, generationMs: $generationMs)';
}


}

/// @nodoc
abstract mixin class _$GenerateVoiceSummaryResponseCopyWith<$Res> implements $GenerateVoiceSummaryResponseCopyWith<$Res> {
  factory _$GenerateVoiceSummaryResponseCopyWith(_GenerateVoiceSummaryResponse value, $Res Function(_GenerateVoiceSummaryResponse) _then) = __$GenerateVoiceSummaryResponseCopyWithImpl;
@override @useResult
$Res call({
 String summary, int generationMs
});




}
/// @nodoc
class __$GenerateVoiceSummaryResponseCopyWithImpl<$Res>
    implements _$GenerateVoiceSummaryResponseCopyWith<$Res> {
  __$GenerateVoiceSummaryResponseCopyWithImpl(this._self, this._then);

  final _GenerateVoiceSummaryResponse _self;
  final $Res Function(_GenerateVoiceSummaryResponse) _then;

/// Create a copy of GenerateVoiceSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? summary = null,Object? generationMs = null,}) {
  return _then(_GenerateVoiceSummaryResponse(
summary: null == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String,generationMs: null == generationMs ? _self.generationMs : generationMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
