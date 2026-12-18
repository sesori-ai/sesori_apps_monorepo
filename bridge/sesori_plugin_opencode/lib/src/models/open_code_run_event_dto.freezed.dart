// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'open_code_run_event_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OpenCodeRunEventDto {

@JsonKey(unknownEnumValue: OpenCodeRunEventType.unknown) OpenCodeRunEventType? get type; OpenCodeRunPartDto? get part;
/// Create a copy of OpenCodeRunEventDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpenCodeRunEventDtoCopyWith<OpenCodeRunEventDto> get copyWith => _$OpenCodeRunEventDtoCopyWithImpl<OpenCodeRunEventDto>(this as OpenCodeRunEventDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OpenCodeRunEventDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpenCodeRunEventDto&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.part, _this.part) || other.part == _this.part));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OpenCodeRunEventDto;
  return Object.hash(runtimeType,_this.type,_this.part);
}



}

/// @nodoc
abstract mixin class $OpenCodeRunEventDtoCopyWith<$Res>  {
  factory $OpenCodeRunEventDtoCopyWith(OpenCodeRunEventDto value, $Res Function(OpenCodeRunEventDto) _then) = _$OpenCodeRunEventDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: OpenCodeRunEventType.unknown) OpenCodeRunEventType? type, OpenCodeRunPartDto? part
});


$OpenCodeRunPartDtoCopyWith<$Res>? get part;

}
/// @nodoc
class _$OpenCodeRunEventDtoCopyWithImpl<$Res>
    implements $OpenCodeRunEventDtoCopyWith<$Res> {
  _$OpenCodeRunEventDtoCopyWithImpl(this._self, this._then);

  final OpenCodeRunEventDto _self;
  final $Res Function(OpenCodeRunEventDto) _then;

/// Create a copy of OpenCodeRunEventDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = freezed,Object? part = freezed,}) {
  return _then(OpenCodeRunEventDto(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as OpenCodeRunEventType?,part: freezed == part ? _self.part : part // ignore: cast_nullable_to_non_nullable
as OpenCodeRunPartDto?,
  ));
}
/// Create a copy of OpenCodeRunEventDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OpenCodeRunPartDtoCopyWith<$Res>? get part {
    if (_self.part == null) {
    return null;
  }

  return $OpenCodeRunPartDtoCopyWith<$Res>(_self.part!, (value) {
    return _then(_self.copyWith(part: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _OpenCodeRunEventDto implements OpenCodeRunEventDto {
  const _OpenCodeRunEventDto({@JsonKey(unknownEnumValue: OpenCodeRunEventType.unknown) required this.type, required this.part});
  factory _OpenCodeRunEventDto.fromJson(Map<String, dynamic> json) => _$OpenCodeRunEventDtoFromJson(json);

@override@JsonKey(unknownEnumValue: OpenCodeRunEventType.unknown) final  OpenCodeRunEventType? type;
@override final  OpenCodeRunPartDto? part;

/// Create a copy of OpenCodeRunEventDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpenCodeRunEventDtoCopyWith<_OpenCodeRunEventDto> get copyWith => __$OpenCodeRunEventDtoCopyWithImpl<_OpenCodeRunEventDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpenCodeRunEventDto&&(identical(other.type, type) || other.type == type)&&(identical(other.part, part) || other.part == part));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type,part);
}



}

/// @nodoc
abstract mixin class _$OpenCodeRunEventDtoCopyWith<$Res> implements $OpenCodeRunEventDtoCopyWith<$Res> {
  factory _$OpenCodeRunEventDtoCopyWith(_OpenCodeRunEventDto value, $Res Function(_OpenCodeRunEventDto) _then) = __$OpenCodeRunEventDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: OpenCodeRunEventType.unknown) OpenCodeRunEventType? type, OpenCodeRunPartDto? part
});


@override $OpenCodeRunPartDtoCopyWith<$Res>? get part;

}
/// @nodoc
class __$OpenCodeRunEventDtoCopyWithImpl<$Res>
    implements _$OpenCodeRunEventDtoCopyWith<$Res> {
  __$OpenCodeRunEventDtoCopyWithImpl(this._self, this._then);

  final _OpenCodeRunEventDto _self;
  final $Res Function(_OpenCodeRunEventDto) _then;

/// Create a copy of OpenCodeRunEventDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = freezed,Object? part = freezed,}) {
  return _then(_OpenCodeRunEventDto(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as OpenCodeRunEventType?,part: freezed == part ? _self.part : part // ignore: cast_nullable_to_non_nullable
as OpenCodeRunPartDto?,
  ));
}

/// Create a copy of OpenCodeRunEventDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OpenCodeRunPartDtoCopyWith<$Res>? get part {
    if (_self.part == null) {
    return null;
  }

  return $OpenCodeRunPartDtoCopyWith<$Res>(_self.part!, (value) {
    return _then(_self.copyWith(part: value));
  });
}
}


/// @nodoc
mixin _$OpenCodeRunPartDto {

 String? get text;
/// Create a copy of OpenCodeRunPartDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpenCodeRunPartDtoCopyWith<OpenCodeRunPartDto> get copyWith => _$OpenCodeRunPartDtoCopyWithImpl<OpenCodeRunPartDto>(this as OpenCodeRunPartDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OpenCodeRunPartDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpenCodeRunPartDto&&(identical(other.text, _this.text) || other.text == _this.text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OpenCodeRunPartDto;
  return Object.hash(runtimeType,_this.text);
}



}

/// @nodoc
abstract mixin class $OpenCodeRunPartDtoCopyWith<$Res>  {
  factory $OpenCodeRunPartDtoCopyWith(OpenCodeRunPartDto value, $Res Function(OpenCodeRunPartDto) _then) = _$OpenCodeRunPartDtoCopyWithImpl;
@useResult
$Res call({
 String? text
});




}
/// @nodoc
class _$OpenCodeRunPartDtoCopyWithImpl<$Res>
    implements $OpenCodeRunPartDtoCopyWith<$Res> {
  _$OpenCodeRunPartDtoCopyWithImpl(this._self, this._then);

  final OpenCodeRunPartDto _self;
  final $Res Function(OpenCodeRunPartDto) _then;

/// Create a copy of OpenCodeRunPartDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? text = freezed,}) {
  return _then(OpenCodeRunPartDto(
text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _OpenCodeRunPartDto implements OpenCodeRunPartDto {
  const _OpenCodeRunPartDto({required this.text});
  factory _OpenCodeRunPartDto.fromJson(Map<String, dynamic> json) => _$OpenCodeRunPartDtoFromJson(json);

@override final  String? text;

/// Create a copy of OpenCodeRunPartDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpenCodeRunPartDtoCopyWith<_OpenCodeRunPartDto> get copyWith => __$OpenCodeRunPartDtoCopyWithImpl<_OpenCodeRunPartDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpenCodeRunPartDto&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,text);
}



}

/// @nodoc
abstract mixin class _$OpenCodeRunPartDtoCopyWith<$Res> implements $OpenCodeRunPartDtoCopyWith<$Res> {
  factory _$OpenCodeRunPartDtoCopyWith(_OpenCodeRunPartDto value, $Res Function(_OpenCodeRunPartDto) _then) = __$OpenCodeRunPartDtoCopyWithImpl;
@override @useResult
$Res call({
 String? text
});




}
/// @nodoc
class __$OpenCodeRunPartDtoCopyWithImpl<$Res>
    implements _$OpenCodeRunPartDtoCopyWith<$Res> {
  __$OpenCodeRunPartDtoCopyWithImpl(this._self, this._then);

  final _OpenCodeRunPartDto _self;
  final $Res Function(_OpenCodeRunPartDto) _then;

/// Create a copy of OpenCodeRunPartDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? text = freezed,}) {
  return _then(_OpenCodeRunPartDto(
text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
