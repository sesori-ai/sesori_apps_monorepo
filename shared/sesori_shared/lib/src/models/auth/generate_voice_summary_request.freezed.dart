// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'generate_voice_summary_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GenerateVoiceSummaryRequest {

/// The conversation as Markdown, newest part kept when it is clipped.
 String get transcript;
/// Create a copy of GenerateVoiceSummaryRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GenerateVoiceSummaryRequestCopyWith<GenerateVoiceSummaryRequest> get copyWith => _$GenerateVoiceSummaryRequestCopyWithImpl<GenerateVoiceSummaryRequest>(this as GenerateVoiceSummaryRequest, _$identity);

  /// Serializes this GenerateVoiceSummaryRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GenerateVoiceSummaryRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GenerateVoiceSummaryRequest&&(identical(other.transcript, _this.transcript) || other.transcript == _this.transcript));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GenerateVoiceSummaryRequest;
  return Object.hash(runtimeType,_this.transcript);
}

@override
String toString() {
  final _this = this as GenerateVoiceSummaryRequest;
  return 'GenerateVoiceSummaryRequest(transcript: ${_this.transcript})';
}


}

/// @nodoc
abstract mixin class $GenerateVoiceSummaryRequestCopyWith<$Res>  {
  factory $GenerateVoiceSummaryRequestCopyWith(GenerateVoiceSummaryRequest value, $Res Function(GenerateVoiceSummaryRequest) _then) = _$GenerateVoiceSummaryRequestCopyWithImpl;
@useResult
$Res call({
 String transcript
});




}
/// @nodoc
class _$GenerateVoiceSummaryRequestCopyWithImpl<$Res>
    implements $GenerateVoiceSummaryRequestCopyWith<$Res> {
  _$GenerateVoiceSummaryRequestCopyWithImpl(this._self, this._then);

  final GenerateVoiceSummaryRequest _self;
  final $Res Function(GenerateVoiceSummaryRequest) _then;

/// Create a copy of GenerateVoiceSummaryRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? transcript = null,}) {
  return _then(GenerateVoiceSummaryRequest(
transcript: null == transcript ? _self.transcript : transcript // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _GenerateVoiceSummaryRequest implements GenerateVoiceSummaryRequest {
  const _GenerateVoiceSummaryRequest({required this.transcript});
  factory _GenerateVoiceSummaryRequest.fromJson(Map<String, dynamic> json) => _$GenerateVoiceSummaryRequestFromJson(json);

/// The conversation as Markdown, newest part kept when it is clipped.
@override final  String transcript;

/// Create a copy of GenerateVoiceSummaryRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GenerateVoiceSummaryRequestCopyWith<_GenerateVoiceSummaryRequest> get copyWith => __$GenerateVoiceSummaryRequestCopyWithImpl<_GenerateVoiceSummaryRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GenerateVoiceSummaryRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GenerateVoiceSummaryRequest&&(identical(other.transcript, transcript) || other.transcript == transcript));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,transcript);
}

@override
String toString() {
    return 'GenerateVoiceSummaryRequest(transcript: $transcript)';
}


}

/// @nodoc
abstract mixin class _$GenerateVoiceSummaryRequestCopyWith<$Res> implements $GenerateVoiceSummaryRequestCopyWith<$Res> {
  factory _$GenerateVoiceSummaryRequestCopyWith(_GenerateVoiceSummaryRequest value, $Res Function(_GenerateVoiceSummaryRequest) _then) = __$GenerateVoiceSummaryRequestCopyWithImpl;
@override @useResult
$Res call({
 String transcript
});




}
/// @nodoc
class __$GenerateVoiceSummaryRequestCopyWithImpl<$Res>
    implements _$GenerateVoiceSummaryRequestCopyWith<$Res> {
  __$GenerateVoiceSummaryRequestCopyWithImpl(this._self, this._then);

  final _GenerateVoiceSummaryRequest _self;
  final $Res Function(_GenerateVoiceSummaryRequest) _then;

/// Create a copy of GenerateVoiceSummaryRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? transcript = null,}) {
  return _then(_GenerateVoiceSummaryRequest(
transcript: null == transcript ? _self.transcript : transcript // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
