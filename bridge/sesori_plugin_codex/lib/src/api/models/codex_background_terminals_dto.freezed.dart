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

 List<CodexBackgroundTerminalDto> get data;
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
 List<CodexBackgroundTerminalDto> data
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
as List<CodexBackgroundTerminalDto>,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexBackgroundTerminalsDto implements CodexBackgroundTerminalsDto {
  const _CodexBackgroundTerminalsDto({required  List<CodexBackgroundTerminalDto> data}): _data = data;
  factory _CodexBackgroundTerminalsDto.fromJson(Map<String, dynamic> json) => _$CodexBackgroundTerminalsDtoFromJson(json);

 final  List<CodexBackgroundTerminalDto> _data;
@override List<CodexBackgroundTerminalDto> get data {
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
 List<CodexBackgroundTerminalDto> data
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
as List<CodexBackgroundTerminalDto>,
  ));
}


}


/// @nodoc
mixin _$CodexBackgroundTerminalDto {

 String get processId; String? get command;
/// Create a copy of CodexBackgroundTerminalDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexBackgroundTerminalDtoCopyWith<CodexBackgroundTerminalDto> get copyWith => _$CodexBackgroundTerminalDtoCopyWithImpl<CodexBackgroundTerminalDto>(this as CodexBackgroundTerminalDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexBackgroundTerminalDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexBackgroundTerminalDto&&(identical(other.processId, _this.processId) || other.processId == _this.processId)&&(identical(other.command, _this.command) || other.command == _this.command));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexBackgroundTerminalDto;
  return Object.hash(runtimeType,_this.processId,_this.command);
}

@override
String toString() {
  final _this = this as CodexBackgroundTerminalDto;
  return 'CodexBackgroundTerminalDto(processId: ${_this.processId}, command: ${_this.command})';
}


}

/// @nodoc
abstract mixin class $CodexBackgroundTerminalDtoCopyWith<$Res>  {
  factory $CodexBackgroundTerminalDtoCopyWith(CodexBackgroundTerminalDto value, $Res Function(CodexBackgroundTerminalDto) _then) = _$CodexBackgroundTerminalDtoCopyWithImpl;
@useResult
$Res call({
 String processId, String? command
});




}
/// @nodoc
class _$CodexBackgroundTerminalDtoCopyWithImpl<$Res>
    implements $CodexBackgroundTerminalDtoCopyWith<$Res> {
  _$CodexBackgroundTerminalDtoCopyWithImpl(this._self, this._then);

  final CodexBackgroundTerminalDto _self;
  final $Res Function(CodexBackgroundTerminalDto) _then;

/// Create a copy of CodexBackgroundTerminalDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? processId = null,Object? command = freezed,}) {
  return _then(CodexBackgroundTerminalDto(
processId: null == processId ? _self.processId : processId // ignore: cast_nullable_to_non_nullable
as String,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexBackgroundTerminalDto implements CodexBackgroundTerminalDto {
  const _CodexBackgroundTerminalDto({required this.processId, required this.command});
  factory _CodexBackgroundTerminalDto.fromJson(Map<String, dynamic> json) => _$CodexBackgroundTerminalDtoFromJson(json);

@override final  String processId;
@override final  String? command;

/// Create a copy of CodexBackgroundTerminalDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexBackgroundTerminalDtoCopyWith<_CodexBackgroundTerminalDto> get copyWith => __$CodexBackgroundTerminalDtoCopyWithImpl<_CodexBackgroundTerminalDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexBackgroundTerminalDto&&(identical(other.processId, processId) || other.processId == processId)&&(identical(other.command, command) || other.command == command));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,processId,command);
}

@override
String toString() {
    return 'CodexBackgroundTerminalDto(processId: $processId, command: $command)';
}


}

/// @nodoc
abstract mixin class _$CodexBackgroundTerminalDtoCopyWith<$Res> implements $CodexBackgroundTerminalDtoCopyWith<$Res> {
  factory _$CodexBackgroundTerminalDtoCopyWith(_CodexBackgroundTerminalDto value, $Res Function(_CodexBackgroundTerminalDto) _then) = __$CodexBackgroundTerminalDtoCopyWithImpl;
@override @useResult
$Res call({
 String processId, String? command
});




}
/// @nodoc
class __$CodexBackgroundTerminalDtoCopyWithImpl<$Res>
    implements _$CodexBackgroundTerminalDtoCopyWith<$Res> {
  __$CodexBackgroundTerminalDtoCopyWithImpl(this._self, this._then);

  final _CodexBackgroundTerminalDto _self;
  final $Res Function(_CodexBackgroundTerminalDto) _then;

/// Create a copy of CodexBackgroundTerminalDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? processId = null,Object? command = freezed,}) {
  return _then(_CodexBackgroundTerminalDto(
processId: null == processId ? _self.processId : processId // ignore: cast_nullable_to_non_nullable
as String,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
