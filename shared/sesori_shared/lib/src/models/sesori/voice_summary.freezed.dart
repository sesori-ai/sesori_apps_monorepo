// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'voice_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$VoiceSummaryRequest {

 String get sessionId;
/// Create a copy of VoiceSummaryRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VoiceSummaryRequestCopyWith<VoiceSummaryRequest> get copyWith => _$VoiceSummaryRequestCopyWithImpl<VoiceSummaryRequest>(this as VoiceSummaryRequest, _$identity);

  /// Serializes this VoiceSummaryRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VoiceSummaryRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VoiceSummaryRequest&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VoiceSummaryRequest;
  return Object.hash(runtimeType,_this.sessionId);
}

@override
String toString() {
  final _this = this as VoiceSummaryRequest;
  return 'VoiceSummaryRequest(sessionId: ${_this.sessionId})';
}


}

/// @nodoc
abstract mixin class $VoiceSummaryRequestCopyWith<$Res>  {
  factory $VoiceSummaryRequestCopyWith(VoiceSummaryRequest value, $Res Function(VoiceSummaryRequest) _then) = _$VoiceSummaryRequestCopyWithImpl;
@useResult
$Res call({
 String sessionId
});




}
/// @nodoc
class _$VoiceSummaryRequestCopyWithImpl<$Res>
    implements $VoiceSummaryRequestCopyWith<$Res> {
  _$VoiceSummaryRequestCopyWithImpl(this._self, this._then);

  final VoiceSummaryRequest _self;
  final $Res Function(VoiceSummaryRequest) _then;

/// Create a copy of VoiceSummaryRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,}) {
  return _then(VoiceSummaryRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _VoiceSummaryRequest implements VoiceSummaryRequest {
  const _VoiceSummaryRequest({required this.sessionId});
  factory _VoiceSummaryRequest.fromJson(Map<String, dynamic> json) => _$VoiceSummaryRequestFromJson(json);

@override final  String sessionId;

/// Create a copy of VoiceSummaryRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VoiceSummaryRequestCopyWith<_VoiceSummaryRequest> get copyWith => __$VoiceSummaryRequestCopyWithImpl<_VoiceSummaryRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VoiceSummaryRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VoiceSummaryRequest&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId);
}

@override
String toString() {
    return 'VoiceSummaryRequest(sessionId: $sessionId)';
}


}

/// @nodoc
abstract mixin class _$VoiceSummaryRequestCopyWith<$Res> implements $VoiceSummaryRequestCopyWith<$Res> {
  factory _$VoiceSummaryRequestCopyWith(_VoiceSummaryRequest value, $Res Function(_VoiceSummaryRequest) _then) = __$VoiceSummaryRequestCopyWithImpl;
@override @useResult
$Res call({
 String sessionId
});




}
/// @nodoc
class __$VoiceSummaryRequestCopyWithImpl<$Res>
    implements _$VoiceSummaryRequestCopyWith<$Res> {
  __$VoiceSummaryRequestCopyWithImpl(this._self, this._then);

  final _VoiceSummaryRequest _self;
  final $Res Function(_VoiceSummaryRequest) _then;

/// Create a copy of VoiceSummaryRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,}) {
  return _then(_VoiceSummaryRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

VoiceSummaryResponse _$VoiceSummaryResponseFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'ready':
          return VoiceSummaryReady.fromJson(
            json
          );
                case 'unavailable':
          return VoiceSummaryUnavailable.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'type',
  'VoiceSummaryResponse',
  'Invalid union type "${json['type']}"!'
);
        }
      
}

/// @nodoc
mixin _$VoiceSummaryResponse {



  /// Serializes this VoiceSummaryResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is VoiceSummaryResponse);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'VoiceSummaryResponse()';
}


}

/// @nodoc
class $VoiceSummaryResponseCopyWith<$Res>  {
$VoiceSummaryResponseCopyWith(VoiceSummaryResponse _, $Res Function(VoiceSummaryResponse) __);
}



/// @nodoc
@JsonSerializable()

class VoiceSummaryReady implements VoiceSummaryResponse {
  const VoiceSummaryReady({required this.summary, required this.generationMs,  String? $type}): $type = $type ?? 'ready';
  factory VoiceSummaryReady.fromJson(Map<String, dynamic> json) => _$VoiceSummaryReadyFromJson(json);

 final  String summary;
 final  int generationMs;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of VoiceSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VoiceSummaryReadyCopyWith<VoiceSummaryReady> get copyWith => _$VoiceSummaryReadyCopyWithImpl<VoiceSummaryReady>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VoiceSummaryReadyToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is VoiceSummaryReady&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.generationMs, generationMs) || other.generationMs == generationMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,summary,generationMs);
}

@override
String toString() {
    return 'VoiceSummaryResponse.ready(summary: $summary, generationMs: $generationMs)';
}


}

/// @nodoc
abstract mixin class $VoiceSummaryReadyCopyWith<$Res> implements $VoiceSummaryResponseCopyWith<$Res> {
  factory $VoiceSummaryReadyCopyWith(VoiceSummaryReady value, $Res Function(VoiceSummaryReady) _then) = _$VoiceSummaryReadyCopyWithImpl;
@useResult
$Res call({
 String summary, int generationMs
});




}
/// @nodoc
class _$VoiceSummaryReadyCopyWithImpl<$Res>
    implements $VoiceSummaryReadyCopyWith<$Res> {
  _$VoiceSummaryReadyCopyWithImpl(this._self, this._then);

  final VoiceSummaryReady _self;
  final $Res Function(VoiceSummaryReady) _then;

/// Create a copy of VoiceSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? summary = null,Object? generationMs = null,}) {
  return _then(VoiceSummaryReady(
summary: null == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String,generationMs: null == generationMs ? _self.generationMs : generationMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class VoiceSummaryUnavailable implements VoiceSummaryResponse {
  const VoiceSummaryUnavailable({ String? $type}): $type = $type ?? 'unavailable';
  factory VoiceSummaryUnavailable.fromJson(Map<String, dynamic> json) => _$VoiceSummaryUnavailableFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$VoiceSummaryUnavailableToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is VoiceSummaryUnavailable);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'VoiceSummaryResponse.unavailable()';
}


}




// dart format on
