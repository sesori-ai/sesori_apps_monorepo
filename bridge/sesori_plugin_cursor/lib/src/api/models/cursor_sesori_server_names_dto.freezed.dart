// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'cursor_sesori_server_names_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CursorSesoriServerNamesDto {

 Map<String, String> get names;
/// Create a copy of CursorSesoriServerNamesDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CursorSesoriServerNamesDtoCopyWith<CursorSesoriServerNamesDto> get copyWith => _$CursorSesoriServerNamesDtoCopyWithImpl<CursorSesoriServerNamesDto>(this as CursorSesoriServerNamesDto, _$identity);

  /// Serializes this CursorSesoriServerNamesDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CursorSesoriServerNamesDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CursorSesoriServerNamesDto&&const DeepCollectionEquality().equals(other.names, _this.names));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CursorSesoriServerNamesDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.names));
}



}

/// @nodoc
abstract mixin class $CursorSesoriServerNamesDtoCopyWith<$Res>  {
  factory $CursorSesoriServerNamesDtoCopyWith(CursorSesoriServerNamesDto value, $Res Function(CursorSesoriServerNamesDto) _then) = _$CursorSesoriServerNamesDtoCopyWithImpl;
@useResult
$Res call({
 Map<String, String> names
});




}
/// @nodoc
class _$CursorSesoriServerNamesDtoCopyWithImpl<$Res>
    implements $CursorSesoriServerNamesDtoCopyWith<$Res> {
  _$CursorSesoriServerNamesDtoCopyWithImpl(this._self, this._then);

  final CursorSesoriServerNamesDto _self;
  final $Res Function(CursorSesoriServerNamesDto) _then;

/// Create a copy of CursorSesoriServerNamesDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? names = null,}) {
  return _then(CursorSesoriServerNamesDto(
names: null == names ? _self.names : names // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _CursorSesoriServerNamesDto implements CursorSesoriServerNamesDto {
  const _CursorSesoriServerNamesDto({required  Map<String, String> names}): _names = names;
  factory _CursorSesoriServerNamesDto.fromJson(Map<String, dynamic> json) => _$CursorSesoriServerNamesDtoFromJson(json);

 final  Map<String, String> _names;
@override Map<String, String> get names {
  if (_names is EqualUnmodifiableMapView) return _names;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_names);
}


/// Create a copy of CursorSesoriServerNamesDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CursorSesoriServerNamesDtoCopyWith<_CursorSesoriServerNamesDto> get copyWith => __$CursorSesoriServerNamesDtoCopyWithImpl<_CursorSesoriServerNamesDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CursorSesoriServerNamesDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CursorSesoriServerNamesDto&&const DeepCollectionEquality().equals(other.names, _names));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_names));
}



}

/// @nodoc
abstract mixin class _$CursorSesoriServerNamesDtoCopyWith<$Res> implements $CursorSesoriServerNamesDtoCopyWith<$Res> {
  factory _$CursorSesoriServerNamesDtoCopyWith(_CursorSesoriServerNamesDto value, $Res Function(_CursorSesoriServerNamesDto) _then) = __$CursorSesoriServerNamesDtoCopyWithImpl;
@override @useResult
$Res call({
 Map<String, String> names
});




}
/// @nodoc
class __$CursorSesoriServerNamesDtoCopyWithImpl<$Res>
    implements _$CursorSesoriServerNamesDtoCopyWith<$Res> {
  __$CursorSesoriServerNamesDtoCopyWithImpl(this._self, this._then);

  final _CursorSesoriServerNamesDto _self;
  final $Res Function(_CursorSesoriServerNamesDto) _then;

/// Create a copy of CursorSesoriServerNamesDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? names = null,}) {
  return _then(_CursorSesoriServerNamesDto(
names: null == names ? _self._names : names // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}


}

// dart format on
