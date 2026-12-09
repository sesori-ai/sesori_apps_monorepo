// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'codex_background_terminals_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CodexBackgroundTerminalsDto {

 List<Object?> get data;
/// Create a copy of CodexBackgroundTerminalsDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexBackgroundTerminalsDtoCopyWith<CodexBackgroundTerminalsDto> get copyWith => _$CodexBackgroundTerminalsDtoCopyWithImpl<CodexBackgroundTerminalsDto>(this as CodexBackgroundTerminalsDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexBackgroundTerminalsDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexBackgroundTerminalsDto&&const DeepCollectionEquality().equals(other.data, _this.data));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexBackgroundTerminalsDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.data));
}

@override
String toString() {
  final _this = this as CodexBackgroundTerminalsDto;
  return 'CodexBackgroundTerminalsDto(data: ${_this.data})';
}


}

/// @nodoc
abstract mixin class $CodexBackgroundTerminalsDtoCopyWith<$Res>  {
  factory $CodexBackgroundTerminalsDtoCopyWith(CodexBackgroundTerminalsDto value, $Res Function(CodexBackgroundTerminalsDto) _then) = _$CodexBackgroundTerminalsDtoCopyWithImpl;
@useResult
$Res call({
 List<Object?> data
});




}
/// @nodoc
class _$CodexBackgroundTerminalsDtoCopyWithImpl<$Res>
    implements $CodexBackgroundTerminalsDtoCopyWith<$Res> {
  _$CodexBackgroundTerminalsDtoCopyWithImpl(this._self, this._then);

  final CodexBackgroundTerminalsDto _self;
  final $Res Function(CodexBackgroundTerminalsDto) _then;

/// Create a copy of CodexBackgroundTerminalsDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? data = null,}) {
  return _then(CodexBackgroundTerminalsDto(
data: null == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as List<Object?>,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexBackgroundTerminalsDto implements CodexBackgroundTerminalsDto {
  const _CodexBackgroundTerminalsDto({required  List<Object?> data}): _data = data;
  factory _CodexBackgroundTerminalsDto.fromJson(Map<String, dynamic> json) => _$CodexBackgroundTerminalsDtoFromJson(json);

 final  List<Object?> _data;
@override List<Object?> get data {
  if (_data is EqualUnmodifiableListView) return _data;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_data);
}


/// Create a copy of CodexBackgroundTerminalsDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexBackgroundTerminalsDtoCopyWith<_CodexBackgroundTerminalsDto> get copyWith => __$CodexBackgroundTerminalsDtoCopyWithImpl<_CodexBackgroundTerminalsDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexBackgroundTerminalsDto&&const DeepCollectionEquality().equals(other.data, _data));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_data));
}

@override
String toString() {
    return 'CodexBackgroundTerminalsDto(data: $data)';
}


}

/// @nodoc
abstract mixin class _$CodexBackgroundTerminalsDtoCopyWith<$Res> implements $CodexBackgroundTerminalsDtoCopyWith<$Res> {
  factory _$CodexBackgroundTerminalsDtoCopyWith(_CodexBackgroundTerminalsDto value, $Res Function(_CodexBackgroundTerminalsDto) _then) = __$CodexBackgroundTerminalsDtoCopyWithImpl;
@override @useResult
$Res call({
 List<Object?> data
});




}
/// @nodoc
class __$CodexBackgroundTerminalsDtoCopyWithImpl<$Res>
    implements _$CodexBackgroundTerminalsDtoCopyWith<$Res> {
  __$CodexBackgroundTerminalsDtoCopyWithImpl(this._self, this._then);

  final _CodexBackgroundTerminalsDto _self;
  final $Res Function(_CodexBackgroundTerminalsDto) _then;

/// Create a copy of CodexBackgroundTerminalsDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? data = null,}) {
  return _then(_CodexBackgroundTerminalsDto(
data: null == data ? _self._data : data // ignore: cast_nullable_to_non_nullable
as List<Object?>,
  ));
}


}

// dart format on
