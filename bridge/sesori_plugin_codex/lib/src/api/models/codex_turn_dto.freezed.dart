// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'codex_turn_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CodexTurnStartResponseDto {

 CodexTurnDto? get turn;
/// Create a copy of CodexTurnStartResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexTurnStartResponseDtoCopyWith<CodexTurnStartResponseDto> get copyWith => _$CodexTurnStartResponseDtoCopyWithImpl<CodexTurnStartResponseDto>(this as CodexTurnStartResponseDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexTurnStartResponseDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexTurnStartResponseDto&&(identical(other.turn, _this.turn) || other.turn == _this.turn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexTurnStartResponseDto;
  return Object.hash(runtimeType,_this.turn);
}

@override
String toString() {
  final _this = this as CodexTurnStartResponseDto;
  return 'CodexTurnStartResponseDto(turn: ${_this.turn})';
}


}

/// @nodoc
abstract mixin class $CodexTurnStartResponseDtoCopyWith<$Res>  {
  factory $CodexTurnStartResponseDtoCopyWith(CodexTurnStartResponseDto value, $Res Function(CodexTurnStartResponseDto) _then) = _$CodexTurnStartResponseDtoCopyWithImpl;
@useResult
$Res call({
 CodexTurnDto? turn
});


$CodexTurnDtoCopyWith<$Res>? get turn;

}
/// @nodoc
class _$CodexTurnStartResponseDtoCopyWithImpl<$Res>
    implements $CodexTurnStartResponseDtoCopyWith<$Res> {
  _$CodexTurnStartResponseDtoCopyWithImpl(this._self, this._then);

  final CodexTurnStartResponseDto _self;
  final $Res Function(CodexTurnStartResponseDto) _then;

/// Create a copy of CodexTurnStartResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? turn = freezed,}) {
  return _then(CodexTurnStartResponseDto(
turn: freezed == turn ? _self.turn : turn // ignore: cast_nullable_to_non_nullable
as CodexTurnDto?,
  ));
}
/// Create a copy of CodexTurnStartResponseDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexTurnDtoCopyWith<$Res>? get turn {
    if (_self.turn == null) {
    return null;
  }

  return $CodexTurnDtoCopyWith<$Res>(_self.turn!, (value) {
    return _then(_self.copyWith(turn: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexTurnStartResponseDto implements CodexTurnStartResponseDto {
  const _CodexTurnStartResponseDto({required this.turn});
  factory _CodexTurnStartResponseDto.fromJson(Map<String, dynamic> json) => _$CodexTurnStartResponseDtoFromJson(json);

@override final  CodexTurnDto? turn;

/// Create a copy of CodexTurnStartResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexTurnStartResponseDtoCopyWith<_CodexTurnStartResponseDto> get copyWith => __$CodexTurnStartResponseDtoCopyWithImpl<_CodexTurnStartResponseDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexTurnStartResponseDto&&(identical(other.turn, turn) || other.turn == turn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,turn);
}

@override
String toString() {
    return 'CodexTurnStartResponseDto(turn: $turn)';
}


}

/// @nodoc
abstract mixin class _$CodexTurnStartResponseDtoCopyWith<$Res> implements $CodexTurnStartResponseDtoCopyWith<$Res> {
  factory _$CodexTurnStartResponseDtoCopyWith(_CodexTurnStartResponseDto value, $Res Function(_CodexTurnStartResponseDto) _then) = __$CodexTurnStartResponseDtoCopyWithImpl;
@override @useResult
$Res call({
 CodexTurnDto? turn
});


@override $CodexTurnDtoCopyWith<$Res>? get turn;

}
/// @nodoc
class __$CodexTurnStartResponseDtoCopyWithImpl<$Res>
    implements _$CodexTurnStartResponseDtoCopyWith<$Res> {
  __$CodexTurnStartResponseDtoCopyWithImpl(this._self, this._then);

  final _CodexTurnStartResponseDto _self;
  final $Res Function(_CodexTurnStartResponseDto) _then;

/// Create a copy of CodexTurnStartResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? turn = freezed,}) {
  return _then(_CodexTurnStartResponseDto(
turn: freezed == turn ? _self.turn : turn // ignore: cast_nullable_to_non_nullable
as CodexTurnDto?,
  ));
}

/// Create a copy of CodexTurnStartResponseDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexTurnDtoCopyWith<$Res>? get turn {
    if (_self.turn == null) {
    return null;
  }

  return $CodexTurnDtoCopyWith<$Res>(_self.turn!, (value) {
    return _then(_self.copyWith(turn: value));
  });
}
}


/// @nodoc
mixin _$CodexThreadTurnsPageDto {

 List<CodexTurnDto>? get data;
/// Create a copy of CodexThreadTurnsPageDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexThreadTurnsPageDtoCopyWith<CodexThreadTurnsPageDto> get copyWith => _$CodexThreadTurnsPageDtoCopyWithImpl<CodexThreadTurnsPageDto>(this as CodexThreadTurnsPageDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexThreadTurnsPageDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexThreadTurnsPageDto&&const DeepCollectionEquality().equals(other.data, _this.data));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexThreadTurnsPageDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.data));
}

@override
String toString() {
  final _this = this as CodexThreadTurnsPageDto;
  return 'CodexThreadTurnsPageDto(data: ${_this.data})';
}


}

/// @nodoc
abstract mixin class $CodexThreadTurnsPageDtoCopyWith<$Res>  {
  factory $CodexThreadTurnsPageDtoCopyWith(CodexThreadTurnsPageDto value, $Res Function(CodexThreadTurnsPageDto) _then) = _$CodexThreadTurnsPageDtoCopyWithImpl;
@useResult
$Res call({
 List<CodexTurnDto>? data
});




}
/// @nodoc
class _$CodexThreadTurnsPageDtoCopyWithImpl<$Res>
    implements $CodexThreadTurnsPageDtoCopyWith<$Res> {
  _$CodexThreadTurnsPageDtoCopyWithImpl(this._self, this._then);

  final CodexThreadTurnsPageDto _self;
  final $Res Function(CodexThreadTurnsPageDto) _then;

/// Create a copy of CodexThreadTurnsPageDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? data = freezed,}) {
  return _then(CodexThreadTurnsPageDto(
data: freezed == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as List<CodexTurnDto>?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexThreadTurnsPageDto implements CodexThreadTurnsPageDto {
  const _CodexThreadTurnsPageDto({required  List<CodexTurnDto>? data}): _data = data;
  factory _CodexThreadTurnsPageDto.fromJson(Map<String, dynamic> json) => _$CodexThreadTurnsPageDtoFromJson(json);

 final  List<CodexTurnDto>? _data;
@override List<CodexTurnDto>? get data {
  final value = _data;
  if (value == null) return null;
  if (_data is EqualUnmodifiableListView) return _data;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of CodexThreadTurnsPageDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexThreadTurnsPageDtoCopyWith<_CodexThreadTurnsPageDto> get copyWith => __$CodexThreadTurnsPageDtoCopyWithImpl<_CodexThreadTurnsPageDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexThreadTurnsPageDto&&const DeepCollectionEquality().equals(other.data, _data));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_data));
}

@override
String toString() {
    return 'CodexThreadTurnsPageDto(data: $data)';
}


}

/// @nodoc
abstract mixin class _$CodexThreadTurnsPageDtoCopyWith<$Res> implements $CodexThreadTurnsPageDtoCopyWith<$Res> {
  factory _$CodexThreadTurnsPageDtoCopyWith(_CodexThreadTurnsPageDto value, $Res Function(_CodexThreadTurnsPageDto) _then) = __$CodexThreadTurnsPageDtoCopyWithImpl;
@override @useResult
$Res call({
 List<CodexTurnDto>? data
});




}
/// @nodoc
class __$CodexThreadTurnsPageDtoCopyWithImpl<$Res>
    implements _$CodexThreadTurnsPageDtoCopyWith<$Res> {
  __$CodexThreadTurnsPageDtoCopyWithImpl(this._self, this._then);

  final _CodexThreadTurnsPageDto _self;
  final $Res Function(_CodexThreadTurnsPageDto) _then;

/// Create a copy of CodexThreadTurnsPageDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? data = freezed,}) {
  return _then(_CodexThreadTurnsPageDto(
data: freezed == data ? _self._data : data // ignore: cast_nullable_to_non_nullable
as List<CodexTurnDto>?,
  ));
}


}


/// @nodoc
mixin _$CodexTurnErrorDto {

@_CodexErrorKindConverter() CodexErrorKind? get codexErrorInfo;
/// Create a copy of CodexTurnErrorDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexTurnErrorDtoCopyWith<CodexTurnErrorDto> get copyWith => _$CodexTurnErrorDtoCopyWithImpl<CodexTurnErrorDto>(this as CodexTurnErrorDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexTurnErrorDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexTurnErrorDto&&(identical(other.codexErrorInfo, _this.codexErrorInfo) || other.codexErrorInfo == _this.codexErrorInfo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexTurnErrorDto;
  return Object.hash(runtimeType,_this.codexErrorInfo);
}

@override
String toString() {
  final _this = this as CodexTurnErrorDto;
  return 'CodexTurnErrorDto(codexErrorInfo: ${_this.codexErrorInfo})';
}


}

/// @nodoc
abstract mixin class $CodexTurnErrorDtoCopyWith<$Res>  {
  factory $CodexTurnErrorDtoCopyWith(CodexTurnErrorDto value, $Res Function(CodexTurnErrorDto) _then) = _$CodexTurnErrorDtoCopyWithImpl;
@useResult
$Res call({
@_CodexErrorKindConverter() CodexErrorKind? codexErrorInfo
});




}
/// @nodoc
class _$CodexTurnErrorDtoCopyWithImpl<$Res>
    implements $CodexTurnErrorDtoCopyWith<$Res> {
  _$CodexTurnErrorDtoCopyWithImpl(this._self, this._then);

  final CodexTurnErrorDto _self;
  final $Res Function(CodexTurnErrorDto) _then;

/// Create a copy of CodexTurnErrorDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? codexErrorInfo = freezed,}) {
  return _then(CodexTurnErrorDto(
codexErrorInfo: freezed == codexErrorInfo ? _self.codexErrorInfo : codexErrorInfo // ignore: cast_nullable_to_non_nullable
as CodexErrorKind?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexTurnErrorDto implements CodexTurnErrorDto {
  const _CodexTurnErrorDto({@_CodexErrorKindConverter() required this.codexErrorInfo});
  factory _CodexTurnErrorDto.fromJson(Map<String, dynamic> json) => _$CodexTurnErrorDtoFromJson(json);

@override@_CodexErrorKindConverter() final  CodexErrorKind? codexErrorInfo;

/// Create a copy of CodexTurnErrorDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexTurnErrorDtoCopyWith<_CodexTurnErrorDto> get copyWith => __$CodexTurnErrorDtoCopyWithImpl<_CodexTurnErrorDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexTurnErrorDto&&(identical(other.codexErrorInfo, codexErrorInfo) || other.codexErrorInfo == codexErrorInfo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,codexErrorInfo);
}

@override
String toString() {
    return 'CodexTurnErrorDto(codexErrorInfo: $codexErrorInfo)';
}


}

/// @nodoc
abstract mixin class _$CodexTurnErrorDtoCopyWith<$Res> implements $CodexTurnErrorDtoCopyWith<$Res> {
  factory _$CodexTurnErrorDtoCopyWith(_CodexTurnErrorDto value, $Res Function(_CodexTurnErrorDto) _then) = __$CodexTurnErrorDtoCopyWithImpl;
@override @useResult
$Res call({
@_CodexErrorKindConverter() CodexErrorKind? codexErrorInfo
});




}
/// @nodoc
class __$CodexTurnErrorDtoCopyWithImpl<$Res>
    implements _$CodexTurnErrorDtoCopyWith<$Res> {
  __$CodexTurnErrorDtoCopyWithImpl(this._self, this._then);

  final _CodexTurnErrorDto _self;
  final $Res Function(_CodexTurnErrorDto) _then;

/// Create a copy of CodexTurnErrorDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? codexErrorInfo = freezed,}) {
  return _then(_CodexTurnErrorDto(
codexErrorInfo: freezed == codexErrorInfo ? _self.codexErrorInfo : codexErrorInfo // ignore: cast_nullable_to_non_nullable
as CodexErrorKind?,
  ));
}


}


/// @nodoc
mixin _$CodexTurnDto {

 String? get id;@JsonKey(unknownEnumValue: CodexTurnStatus.unknown) CodexTurnStatus? get status;
/// Create a copy of CodexTurnDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexTurnDtoCopyWith<CodexTurnDto> get copyWith => _$CodexTurnDtoCopyWithImpl<CodexTurnDto>(this as CodexTurnDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexTurnDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexTurnDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.status, _this.status) || other.status == _this.status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexTurnDto;
  return Object.hash(runtimeType,_this.id,_this.status);
}

@override
String toString() {
  final _this = this as CodexTurnDto;
  return 'CodexTurnDto(id: ${_this.id}, status: ${_this.status})';
}


}

/// @nodoc
abstract mixin class $CodexTurnDtoCopyWith<$Res>  {
  factory $CodexTurnDtoCopyWith(CodexTurnDto value, $Res Function(CodexTurnDto) _then) = _$CodexTurnDtoCopyWithImpl;
@useResult
$Res call({
 String? id,@JsonKey(unknownEnumValue: CodexTurnStatus.unknown) CodexTurnStatus? status
});




}
/// @nodoc
class _$CodexTurnDtoCopyWithImpl<$Res>
    implements $CodexTurnDtoCopyWith<$Res> {
  _$CodexTurnDtoCopyWithImpl(this._self, this._then);

  final CodexTurnDto _self;
  final $Res Function(CodexTurnDto) _then;

/// Create a copy of CodexTurnDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? status = freezed,}) {
  return _then(CodexTurnDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CodexTurnStatus?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexTurnDto implements CodexTurnDto {
  const _CodexTurnDto({required this.id, @JsonKey(unknownEnumValue: CodexTurnStatus.unknown) required this.status});
  factory _CodexTurnDto.fromJson(Map<String, dynamic> json) => _$CodexTurnDtoFromJson(json);

@override final  String? id;
@override@JsonKey(unknownEnumValue: CodexTurnStatus.unknown) final  CodexTurnStatus? status;

/// Create a copy of CodexTurnDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexTurnDtoCopyWith<_CodexTurnDto> get copyWith => __$CodexTurnDtoCopyWithImpl<_CodexTurnDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexTurnDto&&(identical(other.id, id) || other.id == id)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,status);
}

@override
String toString() {
    return 'CodexTurnDto(id: $id, status: $status)';
}


}

/// @nodoc
abstract mixin class _$CodexTurnDtoCopyWith<$Res> implements $CodexTurnDtoCopyWith<$Res> {
  factory _$CodexTurnDtoCopyWith(_CodexTurnDto value, $Res Function(_CodexTurnDto) _then) = __$CodexTurnDtoCopyWithImpl;
@override @useResult
$Res call({
 String? id,@JsonKey(unknownEnumValue: CodexTurnStatus.unknown) CodexTurnStatus? status
});




}
/// @nodoc
class __$CodexTurnDtoCopyWithImpl<$Res>
    implements _$CodexTurnDtoCopyWith<$Res> {
  __$CodexTurnDtoCopyWithImpl(this._self, this._then);

  final _CodexTurnDto _self;
  final $Res Function(_CodexTurnDto) _then;

/// Create a copy of CodexTurnDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? status = freezed,}) {
  return _then(_CodexTurnDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CodexTurnStatus?,
  ));
}


}

// dart format on
