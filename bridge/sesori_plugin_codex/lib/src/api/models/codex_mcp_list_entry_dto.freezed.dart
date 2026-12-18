// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'codex_mcp_list_entry_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CodexMcpListEntryDto {

 String get name;
/// Create a copy of CodexMcpListEntryDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexMcpListEntryDtoCopyWith<CodexMcpListEntryDto> get copyWith => _$CodexMcpListEntryDtoCopyWithImpl<CodexMcpListEntryDto>(this as CodexMcpListEntryDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexMcpListEntryDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexMcpListEntryDto&&(identical(other.name, _this.name) || other.name == _this.name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexMcpListEntryDto;
  return Object.hash(runtimeType,_this.name);
}

@override
String toString() {
  final _this = this as CodexMcpListEntryDto;
  return 'CodexMcpListEntryDto(name: ${_this.name})';
}


}

/// @nodoc
abstract mixin class $CodexMcpListEntryDtoCopyWith<$Res>  {
  factory $CodexMcpListEntryDtoCopyWith(CodexMcpListEntryDto value, $Res Function(CodexMcpListEntryDto) _then) = _$CodexMcpListEntryDtoCopyWithImpl;
@useResult
$Res call({
 String name
});




}
/// @nodoc
class _$CodexMcpListEntryDtoCopyWithImpl<$Res>
    implements $CodexMcpListEntryDtoCopyWith<$Res> {
  _$CodexMcpListEntryDtoCopyWithImpl(this._self, this._then);

  final CodexMcpListEntryDto _self;
  final $Res Function(CodexMcpListEntryDto) _then;

/// Create a copy of CodexMcpListEntryDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,}) {
  return _then(CodexMcpListEntryDto(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexMcpListEntryDto implements CodexMcpListEntryDto {
  const _CodexMcpListEntryDto({required this.name});
  factory _CodexMcpListEntryDto.fromJson(Map<String, dynamic> json) => _$CodexMcpListEntryDtoFromJson(json);

@override final  String name;

/// Create a copy of CodexMcpListEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexMcpListEntryDtoCopyWith<_CodexMcpListEntryDto> get copyWith => __$CodexMcpListEntryDtoCopyWithImpl<_CodexMcpListEntryDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexMcpListEntryDto&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name);
}

@override
String toString() {
    return 'CodexMcpListEntryDto(name: $name)';
}


}

/// @nodoc
abstract mixin class _$CodexMcpListEntryDtoCopyWith<$Res> implements $CodexMcpListEntryDtoCopyWith<$Res> {
  factory _$CodexMcpListEntryDtoCopyWith(_CodexMcpListEntryDto value, $Res Function(_CodexMcpListEntryDto) _then) = __$CodexMcpListEntryDtoCopyWithImpl;
@override @useResult
$Res call({
 String name
});




}
/// @nodoc
class __$CodexMcpListEntryDtoCopyWithImpl<$Res>
    implements _$CodexMcpListEntryDtoCopyWith<$Res> {
  __$CodexMcpListEntryDtoCopyWithImpl(this._self, this._then);

  final _CodexMcpListEntryDto _self;
  final $Res Function(_CodexMcpListEntryDto) _then;

/// Create a copy of CodexMcpListEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,}) {
  return _then(_CodexMcpListEntryDto(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
