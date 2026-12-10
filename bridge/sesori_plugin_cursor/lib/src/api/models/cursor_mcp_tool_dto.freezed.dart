// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'cursor_mcp_tool_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CursorMcpToolInputDto {

 String? get providerIdentifier; String? get toolName;
/// Create a copy of CursorMcpToolInputDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CursorMcpToolInputDtoCopyWith<CursorMcpToolInputDto> get copyWith => _$CursorMcpToolInputDtoCopyWithImpl<CursorMcpToolInputDto>(this as CursorMcpToolInputDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CursorMcpToolInputDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CursorMcpToolInputDto&&(identical(other.providerIdentifier, _this.providerIdentifier) || other.providerIdentifier == _this.providerIdentifier)&&(identical(other.toolName, _this.toolName) || other.toolName == _this.toolName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CursorMcpToolInputDto;
  return Object.hash(runtimeType,_this.providerIdentifier,_this.toolName);
}

@override
String toString() {
  final _this = this as CursorMcpToolInputDto;
  return 'CursorMcpToolInputDto(providerIdentifier: ${_this.providerIdentifier}, toolName: ${_this.toolName})';
}


}

/// @nodoc
abstract mixin class $CursorMcpToolInputDtoCopyWith<$Res>  {
  factory $CursorMcpToolInputDtoCopyWith(CursorMcpToolInputDto value, $Res Function(CursorMcpToolInputDto) _then) = _$CursorMcpToolInputDtoCopyWithImpl;
@useResult
$Res call({
 String? providerIdentifier, String? toolName
});




}
/// @nodoc
class _$CursorMcpToolInputDtoCopyWithImpl<$Res>
    implements $CursorMcpToolInputDtoCopyWith<$Res> {
  _$CursorMcpToolInputDtoCopyWithImpl(this._self, this._then);

  final CursorMcpToolInputDto _self;
  final $Res Function(CursorMcpToolInputDto) _then;

/// Create a copy of CursorMcpToolInputDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? providerIdentifier = freezed,Object? toolName = freezed,}) {
  return _then(CursorMcpToolInputDto(
providerIdentifier: freezed == providerIdentifier ? _self.providerIdentifier : providerIdentifier // ignore: cast_nullable_to_non_nullable
as String?,toolName: freezed == toolName ? _self.toolName : toolName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CursorMcpToolInputDto implements CursorMcpToolInputDto {
  const _CursorMcpToolInputDto({required this.providerIdentifier, required this.toolName});
  factory _CursorMcpToolInputDto.fromJson(Map<String, dynamic> json) => _$CursorMcpToolInputDtoFromJson(json);

@override final  String? providerIdentifier;
@override final  String? toolName;

/// Create a copy of CursorMcpToolInputDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CursorMcpToolInputDtoCopyWith<_CursorMcpToolInputDto> get copyWith => __$CursorMcpToolInputDtoCopyWithImpl<_CursorMcpToolInputDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CursorMcpToolInputDto&&(identical(other.providerIdentifier, providerIdentifier) || other.providerIdentifier == providerIdentifier)&&(identical(other.toolName, toolName) || other.toolName == toolName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,providerIdentifier,toolName);
}

@override
String toString() {
    return 'CursorMcpToolInputDto(providerIdentifier: $providerIdentifier, toolName: $toolName)';
}


}

/// @nodoc
abstract mixin class _$CursorMcpToolInputDtoCopyWith<$Res> implements $CursorMcpToolInputDtoCopyWith<$Res> {
  factory _$CursorMcpToolInputDtoCopyWith(_CursorMcpToolInputDto value, $Res Function(_CursorMcpToolInputDto) _then) = __$CursorMcpToolInputDtoCopyWithImpl;
@override @useResult
$Res call({
 String? providerIdentifier, String? toolName
});




}
/// @nodoc
class __$CursorMcpToolInputDtoCopyWithImpl<$Res>
    implements _$CursorMcpToolInputDtoCopyWith<$Res> {
  __$CursorMcpToolInputDtoCopyWithImpl(this._self, this._then);

  final _CursorMcpToolInputDto _self;
  final $Res Function(_CursorMcpToolInputDto) _then;

/// Create a copy of CursorMcpToolInputDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? providerIdentifier = freezed,Object? toolName = freezed,}) {
  return _then(_CursorMcpToolInputDto(
providerIdentifier: freezed == providerIdentifier ? _self.providerIdentifier : providerIdentifier // ignore: cast_nullable_to_non_nullable
as String?,toolName: freezed == toolName ? _self.toolName : toolName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$CursorPermissionRequestDto {

 CursorPermissionToolCallDto? get toolCall;
/// Create a copy of CursorPermissionRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CursorPermissionRequestDtoCopyWith<CursorPermissionRequestDto> get copyWith => _$CursorPermissionRequestDtoCopyWithImpl<CursorPermissionRequestDto>(this as CursorPermissionRequestDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CursorPermissionRequestDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CursorPermissionRequestDto&&(identical(other.toolCall, _this.toolCall) || other.toolCall == _this.toolCall));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CursorPermissionRequestDto;
  return Object.hash(runtimeType,_this.toolCall);
}

@override
String toString() {
  final _this = this as CursorPermissionRequestDto;
  return 'CursorPermissionRequestDto(toolCall: ${_this.toolCall})';
}


}

/// @nodoc
abstract mixin class $CursorPermissionRequestDtoCopyWith<$Res>  {
  factory $CursorPermissionRequestDtoCopyWith(CursorPermissionRequestDto value, $Res Function(CursorPermissionRequestDto) _then) = _$CursorPermissionRequestDtoCopyWithImpl;
@useResult
$Res call({
 CursorPermissionToolCallDto? toolCall
});


$CursorPermissionToolCallDtoCopyWith<$Res>? get toolCall;

}
/// @nodoc
class _$CursorPermissionRequestDtoCopyWithImpl<$Res>
    implements $CursorPermissionRequestDtoCopyWith<$Res> {
  _$CursorPermissionRequestDtoCopyWithImpl(this._self, this._then);

  final CursorPermissionRequestDto _self;
  final $Res Function(CursorPermissionRequestDto) _then;

/// Create a copy of CursorPermissionRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? toolCall = freezed,}) {
  return _then(CursorPermissionRequestDto(
toolCall: freezed == toolCall ? _self.toolCall : toolCall // ignore: cast_nullable_to_non_nullable
as CursorPermissionToolCallDto?,
  ));
}
/// Create a copy of CursorPermissionRequestDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CursorPermissionToolCallDtoCopyWith<$Res>? get toolCall {
    if (_self.toolCall == null) {
    return null;
  }

  return $CursorPermissionToolCallDtoCopyWith<$Res>(_self.toolCall!, (value) {
    return _then(_self.copyWith(toolCall: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CursorPermissionRequestDto implements CursorPermissionRequestDto {
  const _CursorPermissionRequestDto({required this.toolCall});
  factory _CursorPermissionRequestDto.fromJson(Map<String, dynamic> json) => _$CursorPermissionRequestDtoFromJson(json);

@override final  CursorPermissionToolCallDto? toolCall;

/// Create a copy of CursorPermissionRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CursorPermissionRequestDtoCopyWith<_CursorPermissionRequestDto> get copyWith => __$CursorPermissionRequestDtoCopyWithImpl<_CursorPermissionRequestDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CursorPermissionRequestDto&&(identical(other.toolCall, toolCall) || other.toolCall == toolCall));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,toolCall);
}

@override
String toString() {
    return 'CursorPermissionRequestDto(toolCall: $toolCall)';
}


}

/// @nodoc
abstract mixin class _$CursorPermissionRequestDtoCopyWith<$Res> implements $CursorPermissionRequestDtoCopyWith<$Res> {
  factory _$CursorPermissionRequestDtoCopyWith(_CursorPermissionRequestDto value, $Res Function(_CursorPermissionRequestDto) _then) = __$CursorPermissionRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 CursorPermissionToolCallDto? toolCall
});


@override $CursorPermissionToolCallDtoCopyWith<$Res>? get toolCall;

}
/// @nodoc
class __$CursorPermissionRequestDtoCopyWithImpl<$Res>
    implements _$CursorPermissionRequestDtoCopyWith<$Res> {
  __$CursorPermissionRequestDtoCopyWithImpl(this._self, this._then);

  final _CursorPermissionRequestDto _self;
  final $Res Function(_CursorPermissionRequestDto) _then;

/// Create a copy of CursorPermissionRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? toolCall = freezed,}) {
  return _then(_CursorPermissionRequestDto(
toolCall: freezed == toolCall ? _self.toolCall : toolCall // ignore: cast_nullable_to_non_nullable
as CursorPermissionToolCallDto?,
  ));
}

/// Create a copy of CursorPermissionRequestDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CursorPermissionToolCallDtoCopyWith<$Res>? get toolCall {
    if (_self.toolCall == null) {
    return null;
  }

  return $CursorPermissionToolCallDtoCopyWith<$Res>(_self.toolCall!, (value) {
    return _then(_self.copyWith(toolCall: value));
  });
}
}


/// @nodoc
mixin _$CursorPermissionToolCallDto {

 String? get title;
/// Create a copy of CursorPermissionToolCallDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CursorPermissionToolCallDtoCopyWith<CursorPermissionToolCallDto> get copyWith => _$CursorPermissionToolCallDtoCopyWithImpl<CursorPermissionToolCallDto>(this as CursorPermissionToolCallDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CursorPermissionToolCallDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CursorPermissionToolCallDto&&(identical(other.title, _this.title) || other.title == _this.title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CursorPermissionToolCallDto;
  return Object.hash(runtimeType,_this.title);
}

@override
String toString() {
  final _this = this as CursorPermissionToolCallDto;
  return 'CursorPermissionToolCallDto(title: ${_this.title})';
}


}

/// @nodoc
abstract mixin class $CursorPermissionToolCallDtoCopyWith<$Res>  {
  factory $CursorPermissionToolCallDtoCopyWith(CursorPermissionToolCallDto value, $Res Function(CursorPermissionToolCallDto) _then) = _$CursorPermissionToolCallDtoCopyWithImpl;
@useResult
$Res call({
 String? title
});




}
/// @nodoc
class _$CursorPermissionToolCallDtoCopyWithImpl<$Res>
    implements $CursorPermissionToolCallDtoCopyWith<$Res> {
  _$CursorPermissionToolCallDtoCopyWithImpl(this._self, this._then);

  final CursorPermissionToolCallDto _self;
  final $Res Function(CursorPermissionToolCallDto) _then;

/// Create a copy of CursorPermissionToolCallDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = freezed,}) {
  return _then(CursorPermissionToolCallDto(
title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CursorPermissionToolCallDto implements CursorPermissionToolCallDto {
  const _CursorPermissionToolCallDto({required this.title});
  factory _CursorPermissionToolCallDto.fromJson(Map<String, dynamic> json) => _$CursorPermissionToolCallDtoFromJson(json);

@override final  String? title;

/// Create a copy of CursorPermissionToolCallDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CursorPermissionToolCallDtoCopyWith<_CursorPermissionToolCallDto> get copyWith => __$CursorPermissionToolCallDtoCopyWithImpl<_CursorPermissionToolCallDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CursorPermissionToolCallDto&&(identical(other.title, title) || other.title == title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,title);
}

@override
String toString() {
    return 'CursorPermissionToolCallDto(title: $title)';
}


}

/// @nodoc
abstract mixin class _$CursorPermissionToolCallDtoCopyWith<$Res> implements $CursorPermissionToolCallDtoCopyWith<$Res> {
  factory _$CursorPermissionToolCallDtoCopyWith(_CursorPermissionToolCallDto value, $Res Function(_CursorPermissionToolCallDto) _then) = __$CursorPermissionToolCallDtoCopyWithImpl;
@override @useResult
$Res call({
 String? title
});




}
/// @nodoc
class __$CursorPermissionToolCallDtoCopyWithImpl<$Res>
    implements _$CursorPermissionToolCallDtoCopyWith<$Res> {
  __$CursorPermissionToolCallDtoCopyWithImpl(this._self, this._then);

  final _CursorPermissionToolCallDto _self;
  final $Res Function(_CursorPermissionToolCallDto) _then;

/// Create a copy of CursorPermissionToolCallDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? title = freezed,}) {
  return _then(_CursorPermissionToolCallDto(
title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
