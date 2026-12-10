// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'omp_retry_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OmpRetryStartDto {

 String get sessionId; int get attempt; int get delayMs; String? get errorMessage;
/// Create a copy of OmpRetryStartDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmpRetryStartDtoCopyWith<OmpRetryStartDto> get copyWith => _$OmpRetryStartDtoCopyWithImpl<OmpRetryStartDto>(this as OmpRetryStartDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OmpRetryStartDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmpRetryStartDto&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.attempt, _this.attempt) || other.attempt == _this.attempt)&&(identical(other.delayMs, _this.delayMs) || other.delayMs == _this.delayMs)&&(identical(other.errorMessage, _this.errorMessage) || other.errorMessage == _this.errorMessage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmpRetryStartDto;
  return Object.hash(runtimeType,_this.sessionId,_this.attempt,_this.delayMs,_this.errorMessage);
}

@override
String toString() {
  final _this = this as OmpRetryStartDto;
  return 'OmpRetryStartDto(sessionId: ${_this.sessionId}, attempt: ${_this.attempt}, delayMs: ${_this.delayMs}, errorMessage: ${_this.errorMessage})';
}


}

/// @nodoc
abstract mixin class $OmpRetryStartDtoCopyWith<$Res>  {
  factory $OmpRetryStartDtoCopyWith(OmpRetryStartDto value, $Res Function(OmpRetryStartDto) _then) = _$OmpRetryStartDtoCopyWithImpl;
@useResult
$Res call({
 String sessionId, int attempt, int delayMs, String? errorMessage
});




}
/// @nodoc
class _$OmpRetryStartDtoCopyWithImpl<$Res>
    implements $OmpRetryStartDtoCopyWith<$Res> {
  _$OmpRetryStartDtoCopyWithImpl(this._self, this._then);

  final OmpRetryStartDto _self;
  final $Res Function(OmpRetryStartDto) _then;

/// Create a copy of OmpRetryStartDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? attempt = null,Object? delayMs = null,Object? errorMessage = freezed,}) {
  return _then(OmpRetryStartDto(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,attempt: null == attempt ? _self.attempt : attempt // ignore: cast_nullable_to_non_nullable
as int,delayMs: null == delayMs ? _self.delayMs : delayMs // ignore: cast_nullable_to_non_nullable
as int,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _OmpRetryStartDto implements OmpRetryStartDto {
  const _OmpRetryStartDto({required this.sessionId, required this.attempt, required this.delayMs, required this.errorMessage});
  factory _OmpRetryStartDto.fromJson(Map<String, dynamic> json) => _$OmpRetryStartDtoFromJson(json);

@override final  String sessionId;
@override final  int attempt;
@override final  int delayMs;
@override final  String? errorMessage;

/// Create a copy of OmpRetryStartDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmpRetryStartDtoCopyWith<_OmpRetryStartDto> get copyWith => __$OmpRetryStartDtoCopyWithImpl<_OmpRetryStartDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmpRetryStartDto&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.attempt, attempt) || other.attempt == attempt)&&(identical(other.delayMs, delayMs) || other.delayMs == delayMs)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,attempt,delayMs,errorMessage);
}

@override
String toString() {
    return 'OmpRetryStartDto(sessionId: $sessionId, attempt: $attempt, delayMs: $delayMs, errorMessage: $errorMessage)';
}


}

/// @nodoc
abstract mixin class _$OmpRetryStartDtoCopyWith<$Res> implements $OmpRetryStartDtoCopyWith<$Res> {
  factory _$OmpRetryStartDtoCopyWith(_OmpRetryStartDto value, $Res Function(_OmpRetryStartDto) _then) = __$OmpRetryStartDtoCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, int attempt, int delayMs, String? errorMessage
});




}
/// @nodoc
class __$OmpRetryStartDtoCopyWithImpl<$Res>
    implements _$OmpRetryStartDtoCopyWith<$Res> {
  __$OmpRetryStartDtoCopyWithImpl(this._self, this._then);

  final _OmpRetryStartDto _self;
  final $Res Function(_OmpRetryStartDto) _then;

/// Create a copy of OmpRetryStartDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? attempt = null,Object? delayMs = null,Object? errorMessage = freezed,}) {
  return _then(_OmpRetryStartDto(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,attempt: null == attempt ? _self.attempt : attempt // ignore: cast_nullable_to_non_nullable
as int,delayMs: null == delayMs ? _self.delayMs : delayMs // ignore: cast_nullable_to_non_nullable
as int,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$OmpRetryEndDto {

 String get sessionId; bool get success; String? get finalError;
/// Create a copy of OmpRetryEndDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmpRetryEndDtoCopyWith<OmpRetryEndDto> get copyWith => _$OmpRetryEndDtoCopyWithImpl<OmpRetryEndDto>(this as OmpRetryEndDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OmpRetryEndDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmpRetryEndDto&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.success, _this.success) || other.success == _this.success)&&(identical(other.finalError, _this.finalError) || other.finalError == _this.finalError));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmpRetryEndDto;
  return Object.hash(runtimeType,_this.sessionId,_this.success,_this.finalError);
}

@override
String toString() {
  final _this = this as OmpRetryEndDto;
  return 'OmpRetryEndDto(sessionId: ${_this.sessionId}, success: ${_this.success}, finalError: ${_this.finalError})';
}


}

/// @nodoc
abstract mixin class $OmpRetryEndDtoCopyWith<$Res>  {
  factory $OmpRetryEndDtoCopyWith(OmpRetryEndDto value, $Res Function(OmpRetryEndDto) _then) = _$OmpRetryEndDtoCopyWithImpl;
@useResult
$Res call({
 String sessionId, bool success, String? finalError
});




}
/// @nodoc
class _$OmpRetryEndDtoCopyWithImpl<$Res>
    implements $OmpRetryEndDtoCopyWith<$Res> {
  _$OmpRetryEndDtoCopyWithImpl(this._self, this._then);

  final OmpRetryEndDto _self;
  final $Res Function(OmpRetryEndDto) _then;

/// Create a copy of OmpRetryEndDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? success = null,Object? finalError = freezed,}) {
  return _then(OmpRetryEndDto(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,success: null == success ? _self.success : success // ignore: cast_nullable_to_non_nullable
as bool,finalError: freezed == finalError ? _self.finalError : finalError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _OmpRetryEndDto implements OmpRetryEndDto {
  const _OmpRetryEndDto({required this.sessionId, required this.success, required this.finalError});
  factory _OmpRetryEndDto.fromJson(Map<String, dynamic> json) => _$OmpRetryEndDtoFromJson(json);

@override final  String sessionId;
@override final  bool success;
@override final  String? finalError;

/// Create a copy of OmpRetryEndDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmpRetryEndDtoCopyWith<_OmpRetryEndDto> get copyWith => __$OmpRetryEndDtoCopyWithImpl<_OmpRetryEndDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmpRetryEndDto&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.success, success) || other.success == success)&&(identical(other.finalError, finalError) || other.finalError == finalError));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,success,finalError);
}

@override
String toString() {
    return 'OmpRetryEndDto(sessionId: $sessionId, success: $success, finalError: $finalError)';
}


}

/// @nodoc
abstract mixin class _$OmpRetryEndDtoCopyWith<$Res> implements $OmpRetryEndDtoCopyWith<$Res> {
  factory _$OmpRetryEndDtoCopyWith(_OmpRetryEndDto value, $Res Function(_OmpRetryEndDto) _then) = __$OmpRetryEndDtoCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, bool success, String? finalError
});




}
/// @nodoc
class __$OmpRetryEndDtoCopyWithImpl<$Res>
    implements _$OmpRetryEndDtoCopyWith<$Res> {
  __$OmpRetryEndDtoCopyWithImpl(this._self, this._then);

  final _OmpRetryEndDto _self;
  final $Res Function(_OmpRetryEndDto) _then;

/// Create a copy of OmpRetryEndDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? success = null,Object? finalError = freezed,}) {
  return _then(_OmpRetryEndDto(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,success: null == success ? _self.success : success // ignore: cast_nullable_to_non_nullable
as bool,finalError: freezed == finalError ? _self.finalError : finalError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
