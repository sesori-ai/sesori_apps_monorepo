// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'hermes_profile_config_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$HermesProfileConfigDto {

@JsonKey(name: "mcp_servers") Map<String, HermesMcpServerConfigDto>? get mcpServers; HermesPluginsConfigDto? get plugins;
/// Create a copy of HermesProfileConfigDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesProfileConfigDtoCopyWith<HermesProfileConfigDto> get copyWith => _$HermesProfileConfigDtoCopyWithImpl<HermesProfileConfigDto>(this as HermesProfileConfigDto, _$identity);

  /// Serializes this HermesProfileConfigDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesProfileConfigDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesProfileConfigDto&&const DeepCollectionEquality().equals(other.mcpServers, _this.mcpServers)&&(identical(other.plugins, _this.plugins) || other.plugins == _this.plugins));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesProfileConfigDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.mcpServers),_this.plugins);
}

@override
String toString() {
  final _this = this as HermesProfileConfigDto;
  return 'HermesProfileConfigDto(mcpServers: ${_this.mcpServers}, plugins: ${_this.plugins})';
}


}

/// @nodoc
abstract mixin class $HermesProfileConfigDtoCopyWith<$Res>  {
  factory $HermesProfileConfigDtoCopyWith(HermesProfileConfigDto value, $Res Function(HermesProfileConfigDto) _then) = _$HermesProfileConfigDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "mcp_servers") Map<String, HermesMcpServerConfigDto>? mcpServers, HermesPluginsConfigDto? plugins
});


$HermesPluginsConfigDtoCopyWith<$Res>? get plugins;

}
/// @nodoc
class _$HermesProfileConfigDtoCopyWithImpl<$Res>
    implements $HermesProfileConfigDtoCopyWith<$Res> {
  _$HermesProfileConfigDtoCopyWithImpl(this._self, this._then);

  final HermesProfileConfigDto _self;
  final $Res Function(HermesProfileConfigDto) _then;

/// Create a copy of HermesProfileConfigDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mcpServers = freezed,Object? plugins = freezed,}) {
  return _then(HermesProfileConfigDto(
mcpServers: freezed == mcpServers ? _self.mcpServers : mcpServers // ignore: cast_nullable_to_non_nullable
as Map<String, HermesMcpServerConfigDto>?,plugins: freezed == plugins ? _self.plugins : plugins // ignore: cast_nullable_to_non_nullable
as HermesPluginsConfigDto?,
  ));
}
/// Create a copy of HermesProfileConfigDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesPluginsConfigDtoCopyWith<$Res>? get plugins {
    if (_self.plugins == null) {
    return null;
  }

  return $HermesPluginsConfigDtoCopyWith<$Res>(_self.plugins!, (value) {
    return _then(_self.copyWith(plugins: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _HermesProfileConfigDto implements HermesProfileConfigDto {
  const _HermesProfileConfigDto({@JsonKey(name: "mcp_servers") required  Map<String, HermesMcpServerConfigDto>? mcpServers, required this.plugins}): _mcpServers = mcpServers;
  factory _HermesProfileConfigDto.fromJson(Map<String, dynamic> json) => _$HermesProfileConfigDtoFromJson(json);

 final  Map<String, HermesMcpServerConfigDto>? _mcpServers;
@override@JsonKey(name: "mcp_servers") Map<String, HermesMcpServerConfigDto>? get mcpServers {
  final value = _mcpServers;
  if (value == null) return null;
  if (_mcpServers is EqualUnmodifiableMapView) return _mcpServers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

@override final  HermesPluginsConfigDto? plugins;

/// Create a copy of HermesProfileConfigDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesProfileConfigDtoCopyWith<_HermesProfileConfigDto> get copyWith => __$HermesProfileConfigDtoCopyWithImpl<_HermesProfileConfigDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesProfileConfigDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesProfileConfigDto&&const DeepCollectionEquality().equals(other.mcpServers, _mcpServers)&&(identical(other.plugins, plugins) || other.plugins == plugins));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_mcpServers),plugins);
}

@override
String toString() {
    return 'HermesProfileConfigDto(mcpServers: $mcpServers, plugins: $plugins)';
}


}

/// @nodoc
abstract mixin class _$HermesProfileConfigDtoCopyWith<$Res> implements $HermesProfileConfigDtoCopyWith<$Res> {
  factory _$HermesProfileConfigDtoCopyWith(_HermesProfileConfigDto value, $Res Function(_HermesProfileConfigDto) _then) = __$HermesProfileConfigDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "mcp_servers") Map<String, HermesMcpServerConfigDto>? mcpServers, HermesPluginsConfigDto? plugins
});


@override $HermesPluginsConfigDtoCopyWith<$Res>? get plugins;

}
/// @nodoc
class __$HermesProfileConfigDtoCopyWithImpl<$Res>
    implements _$HermesProfileConfigDtoCopyWith<$Res> {
  __$HermesProfileConfigDtoCopyWithImpl(this._self, this._then);

  final _HermesProfileConfigDto _self;
  final $Res Function(_HermesProfileConfigDto) _then;

/// Create a copy of HermesProfileConfigDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mcpServers = freezed,Object? plugins = freezed,}) {
  return _then(_HermesProfileConfigDto(
mcpServers: freezed == mcpServers ? _self._mcpServers : mcpServers // ignore: cast_nullable_to_non_nullable
as Map<String, HermesMcpServerConfigDto>?,plugins: freezed == plugins ? _self.plugins : plugins // ignore: cast_nullable_to_non_nullable
as HermesPluginsConfigDto?,
  ));
}

/// Create a copy of HermesProfileConfigDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesPluginsConfigDtoCopyWith<$Res>? get plugins {
    if (_self.plugins == null) {
    return null;
  }

  return $HermesPluginsConfigDtoCopyWith<$Res>(_self.plugins!, (value) {
    return _then(_self.copyWith(plugins: value));
  });
}
}


/// @nodoc
mixin _$HermesMcpServerConfigDto {

 Object? get enabled; Object? get disabled;
/// Create a copy of HermesMcpServerConfigDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesMcpServerConfigDtoCopyWith<HermesMcpServerConfigDto> get copyWith => _$HermesMcpServerConfigDtoCopyWithImpl<HermesMcpServerConfigDto>(this as HermesMcpServerConfigDto, _$identity);

  /// Serializes this HermesMcpServerConfigDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesMcpServerConfigDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesMcpServerConfigDto&&const DeepCollectionEquality().equals(other.enabled, _this.enabled)&&const DeepCollectionEquality().equals(other.disabled, _this.disabled));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesMcpServerConfigDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.enabled),const DeepCollectionEquality().hash(_this.disabled));
}

@override
String toString() {
  final _this = this as HermesMcpServerConfigDto;
  return 'HermesMcpServerConfigDto(enabled: ${_this.enabled}, disabled: ${_this.disabled})';
}


}

/// @nodoc
abstract mixin class $HermesMcpServerConfigDtoCopyWith<$Res>  {
  factory $HermesMcpServerConfigDtoCopyWith(HermesMcpServerConfigDto value, $Res Function(HermesMcpServerConfigDto) _then) = _$HermesMcpServerConfigDtoCopyWithImpl;
@useResult
$Res call({
 Object? enabled, Object? disabled
});




}
/// @nodoc
class _$HermesMcpServerConfigDtoCopyWithImpl<$Res>
    implements $HermesMcpServerConfigDtoCopyWith<$Res> {
  _$HermesMcpServerConfigDtoCopyWithImpl(this._self, this._then);

  final HermesMcpServerConfigDto _self;
  final $Res Function(HermesMcpServerConfigDto) _then;

/// Create a copy of HermesMcpServerConfigDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enabled = freezed,Object? disabled = freezed,}) {
  return _then(HermesMcpServerConfigDto(
enabled: freezed == enabled ? _self.enabled : enabled ,disabled: freezed == disabled ? _self.disabled : disabled ,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesMcpServerConfigDto implements HermesMcpServerConfigDto {
  const _HermesMcpServerConfigDto({required this.enabled, required this.disabled});
  factory _HermesMcpServerConfigDto.fromJson(Map<String, dynamic> json) => _$HermesMcpServerConfigDtoFromJson(json);

@override final  Object? enabled;
@override final  Object? disabled;

/// Create a copy of HermesMcpServerConfigDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesMcpServerConfigDtoCopyWith<_HermesMcpServerConfigDto> get copyWith => __$HermesMcpServerConfigDtoCopyWithImpl<_HermesMcpServerConfigDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesMcpServerConfigDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesMcpServerConfigDto&&const DeepCollectionEquality().equals(other.enabled, enabled)&&const DeepCollectionEquality().equals(other.disabled, disabled));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(enabled),const DeepCollectionEquality().hash(disabled));
}

@override
String toString() {
    return 'HermesMcpServerConfigDto(enabled: $enabled, disabled: $disabled)';
}


}

/// @nodoc
abstract mixin class _$HermesMcpServerConfigDtoCopyWith<$Res> implements $HermesMcpServerConfigDtoCopyWith<$Res> {
  factory _$HermesMcpServerConfigDtoCopyWith(_HermesMcpServerConfigDto value, $Res Function(_HermesMcpServerConfigDto) _then) = __$HermesMcpServerConfigDtoCopyWithImpl;
@override @useResult
$Res call({
 Object? enabled, Object? disabled
});




}
/// @nodoc
class __$HermesMcpServerConfigDtoCopyWithImpl<$Res>
    implements _$HermesMcpServerConfigDtoCopyWith<$Res> {
  __$HermesMcpServerConfigDtoCopyWithImpl(this._self, this._then);

  final _HermesMcpServerConfigDto _self;
  final $Res Function(_HermesMcpServerConfigDto) _then;

/// Create a copy of HermesMcpServerConfigDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? enabled = freezed,Object? disabled = freezed,}) {
  return _then(_HermesMcpServerConfigDto(
enabled: freezed == enabled ? _self.enabled : enabled ,disabled: freezed == disabled ? _self.disabled : disabled ,
  ));
}


}


/// @nodoc
mixin _$HermesPluginsConfigDto {

 List<Object?>? get enabled; List<Object?>? get disabled;
/// Create a copy of HermesPluginsConfigDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesPluginsConfigDtoCopyWith<HermesPluginsConfigDto> get copyWith => _$HermesPluginsConfigDtoCopyWithImpl<HermesPluginsConfigDto>(this as HermesPluginsConfigDto, _$identity);

  /// Serializes this HermesPluginsConfigDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesPluginsConfigDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesPluginsConfigDto&&const DeepCollectionEquality().equals(other.enabled, _this.enabled)&&const DeepCollectionEquality().equals(other.disabled, _this.disabled));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesPluginsConfigDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.enabled),const DeepCollectionEquality().hash(_this.disabled));
}

@override
String toString() {
  final _this = this as HermesPluginsConfigDto;
  return 'HermesPluginsConfigDto(enabled: ${_this.enabled}, disabled: ${_this.disabled})';
}


}

/// @nodoc
abstract mixin class $HermesPluginsConfigDtoCopyWith<$Res>  {
  factory $HermesPluginsConfigDtoCopyWith(HermesPluginsConfigDto value, $Res Function(HermesPluginsConfigDto) _then) = _$HermesPluginsConfigDtoCopyWithImpl;
@useResult
$Res call({
 List<Object?>? enabled, List<Object?>? disabled
});




}
/// @nodoc
class _$HermesPluginsConfigDtoCopyWithImpl<$Res>
    implements $HermesPluginsConfigDtoCopyWith<$Res> {
  _$HermesPluginsConfigDtoCopyWithImpl(this._self, this._then);

  final HermesPluginsConfigDto _self;
  final $Res Function(HermesPluginsConfigDto) _then;

/// Create a copy of HermesPluginsConfigDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enabled = freezed,Object? disabled = freezed,}) {
  return _then(HermesPluginsConfigDto(
enabled: freezed == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as List<Object?>?,disabled: freezed == disabled ? _self.disabled : disabled // ignore: cast_nullable_to_non_nullable
as List<Object?>?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesPluginsConfigDto implements HermesPluginsConfigDto {
  const _HermesPluginsConfigDto({required  List<Object?>? enabled, required  List<Object?>? disabled}): _enabled = enabled,_disabled = disabled;
  factory _HermesPluginsConfigDto.fromJson(Map<String, dynamic> json) => _$HermesPluginsConfigDtoFromJson(json);

 final  List<Object?>? _enabled;
@override List<Object?>? get enabled {
  final value = _enabled;
  if (value == null) return null;
  if (_enabled is EqualUnmodifiableListView) return _enabled;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<Object?>? _disabled;
@override List<Object?>? get disabled {
  final value = _disabled;
  if (value == null) return null;
  if (_disabled is EqualUnmodifiableListView) return _disabled;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of HermesPluginsConfigDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesPluginsConfigDtoCopyWith<_HermesPluginsConfigDto> get copyWith => __$HermesPluginsConfigDtoCopyWithImpl<_HermesPluginsConfigDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesPluginsConfigDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesPluginsConfigDto&&const DeepCollectionEquality().equals(other.enabled, _enabled)&&const DeepCollectionEquality().equals(other.disabled, _disabled));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_enabled),const DeepCollectionEquality().hash(_disabled));
}

@override
String toString() {
    return 'HermesPluginsConfigDto(enabled: $enabled, disabled: $disabled)';
}


}

/// @nodoc
abstract mixin class _$HermesPluginsConfigDtoCopyWith<$Res> implements $HermesPluginsConfigDtoCopyWith<$Res> {
  factory _$HermesPluginsConfigDtoCopyWith(_HermesPluginsConfigDto value, $Res Function(_HermesPluginsConfigDto) _then) = __$HermesPluginsConfigDtoCopyWithImpl;
@override @useResult
$Res call({
 List<Object?>? enabled, List<Object?>? disabled
});




}
/// @nodoc
class __$HermesPluginsConfigDtoCopyWithImpl<$Res>
    implements _$HermesPluginsConfigDtoCopyWith<$Res> {
  __$HermesPluginsConfigDtoCopyWithImpl(this._self, this._then);

  final _HermesPluginsConfigDto _self;
  final $Res Function(_HermesPluginsConfigDto) _then;

/// Create a copy of HermesPluginsConfigDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? enabled = freezed,Object? disabled = freezed,}) {
  return _then(_HermesPluginsConfigDto(
enabled: freezed == enabled ? _self._enabled : enabled // ignore: cast_nullable_to_non_nullable
as List<Object?>?,disabled: freezed == disabled ? _self._disabled : disabled // ignore: cast_nullable_to_non_nullable
as List<Object?>?,
  ));
}


}


/// @nodoc
mixin _$HermesAgentPluginManifestDto {

 String get name;
/// Create a copy of HermesAgentPluginManifestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesAgentPluginManifestDtoCopyWith<HermesAgentPluginManifestDto> get copyWith => _$HermesAgentPluginManifestDtoCopyWithImpl<HermesAgentPluginManifestDto>(this as HermesAgentPluginManifestDto, _$identity);

  /// Serializes this HermesAgentPluginManifestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesAgentPluginManifestDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesAgentPluginManifestDto&&(identical(other.name, _this.name) || other.name == _this.name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesAgentPluginManifestDto;
  return Object.hash(runtimeType,_this.name);
}

@override
String toString() {
  final _this = this as HermesAgentPluginManifestDto;
  return 'HermesAgentPluginManifestDto(name: ${_this.name})';
}


}

/// @nodoc
abstract mixin class $HermesAgentPluginManifestDtoCopyWith<$Res>  {
  factory $HermesAgentPluginManifestDtoCopyWith(HermesAgentPluginManifestDto value, $Res Function(HermesAgentPluginManifestDto) _then) = _$HermesAgentPluginManifestDtoCopyWithImpl;
@useResult
$Res call({
 String name
});




}
/// @nodoc
class _$HermesAgentPluginManifestDtoCopyWithImpl<$Res>
    implements $HermesAgentPluginManifestDtoCopyWith<$Res> {
  _$HermesAgentPluginManifestDtoCopyWithImpl(this._self, this._then);

  final HermesAgentPluginManifestDto _self;
  final $Res Function(HermesAgentPluginManifestDto) _then;

/// Create a copy of HermesAgentPluginManifestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,}) {
  return _then(HermesAgentPluginManifestDto(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesAgentPluginManifestDto implements HermesAgentPluginManifestDto {
  const _HermesAgentPluginManifestDto({required this.name});
  factory _HermesAgentPluginManifestDto.fromJson(Map<String, dynamic> json) => _$HermesAgentPluginManifestDtoFromJson(json);

@override final  String name;

/// Create a copy of HermesAgentPluginManifestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesAgentPluginManifestDtoCopyWith<_HermesAgentPluginManifestDto> get copyWith => __$HermesAgentPluginManifestDtoCopyWithImpl<_HermesAgentPluginManifestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesAgentPluginManifestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesAgentPluginManifestDto&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name);
}

@override
String toString() {
    return 'HermesAgentPluginManifestDto(name: $name)';
}


}

/// @nodoc
abstract mixin class _$HermesAgentPluginManifestDtoCopyWith<$Res> implements $HermesAgentPluginManifestDtoCopyWith<$Res> {
  factory _$HermesAgentPluginManifestDtoCopyWith(_HermesAgentPluginManifestDto value, $Res Function(_HermesAgentPluginManifestDto) _then) = __$HermesAgentPluginManifestDtoCopyWithImpl;
@override @useResult
$Res call({
 String name
});




}
/// @nodoc
class __$HermesAgentPluginManifestDtoCopyWithImpl<$Res>
    implements _$HermesAgentPluginManifestDtoCopyWith<$Res> {
  __$HermesAgentPluginManifestDtoCopyWithImpl(this._self, this._then);

  final _HermesAgentPluginManifestDto _self;
  final $Res Function(_HermesAgentPluginManifestDto) _then;

/// Create a copy of HermesAgentPluginManifestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,}) {
  return _then(_HermesAgentPluginManifestDto(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$HermesAgentPluginMcpDto {

 Map<String, Object?> get mcpServers;
/// Create a copy of HermesAgentPluginMcpDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesAgentPluginMcpDtoCopyWith<HermesAgentPluginMcpDto> get copyWith => _$HermesAgentPluginMcpDtoCopyWithImpl<HermesAgentPluginMcpDto>(this as HermesAgentPluginMcpDto, _$identity);

  /// Serializes this HermesAgentPluginMcpDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesAgentPluginMcpDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesAgentPluginMcpDto&&const DeepCollectionEquality().equals(other.mcpServers, _this.mcpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesAgentPluginMcpDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.mcpServers));
}

@override
String toString() {
  final _this = this as HermesAgentPluginMcpDto;
  return 'HermesAgentPluginMcpDto(mcpServers: ${_this.mcpServers})';
}


}

/// @nodoc
abstract mixin class $HermesAgentPluginMcpDtoCopyWith<$Res>  {
  factory $HermesAgentPluginMcpDtoCopyWith(HermesAgentPluginMcpDto value, $Res Function(HermesAgentPluginMcpDto) _then) = _$HermesAgentPluginMcpDtoCopyWithImpl;
@useResult
$Res call({
 Map<String, Object?> mcpServers
});




}
/// @nodoc
class _$HermesAgentPluginMcpDtoCopyWithImpl<$Res>
    implements $HermesAgentPluginMcpDtoCopyWith<$Res> {
  _$HermesAgentPluginMcpDtoCopyWithImpl(this._self, this._then);

  final HermesAgentPluginMcpDto _self;
  final $Res Function(HermesAgentPluginMcpDto) _then;

/// Create a copy of HermesAgentPluginMcpDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mcpServers = null,}) {
  return _then(HermesAgentPluginMcpDto(
mcpServers: null == mcpServers ? _self.mcpServers : mcpServers // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesAgentPluginMcpDto implements HermesAgentPluginMcpDto {
  const _HermesAgentPluginMcpDto({required  Map<String, Object?> mcpServers}): _mcpServers = mcpServers;
  factory _HermesAgentPluginMcpDto.fromJson(Map<String, dynamic> json) => _$HermesAgentPluginMcpDtoFromJson(json);

 final  Map<String, Object?> _mcpServers;
@override Map<String, Object?> get mcpServers {
  if (_mcpServers is EqualUnmodifiableMapView) return _mcpServers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_mcpServers);
}


/// Create a copy of HermesAgentPluginMcpDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesAgentPluginMcpDtoCopyWith<_HermesAgentPluginMcpDto> get copyWith => __$HermesAgentPluginMcpDtoCopyWithImpl<_HermesAgentPluginMcpDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesAgentPluginMcpDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesAgentPluginMcpDto&&const DeepCollectionEquality().equals(other.mcpServers, _mcpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_mcpServers));
}

@override
String toString() {
    return 'HermesAgentPluginMcpDto(mcpServers: $mcpServers)';
}


}

/// @nodoc
abstract mixin class _$HermesAgentPluginMcpDtoCopyWith<$Res> implements $HermesAgentPluginMcpDtoCopyWith<$Res> {
  factory _$HermesAgentPluginMcpDtoCopyWith(_HermesAgentPluginMcpDto value, $Res Function(_HermesAgentPluginMcpDto) _then) = __$HermesAgentPluginMcpDtoCopyWithImpl;
@override @useResult
$Res call({
 Map<String, Object?> mcpServers
});




}
/// @nodoc
class __$HermesAgentPluginMcpDtoCopyWithImpl<$Res>
    implements _$HermesAgentPluginMcpDtoCopyWith<$Res> {
  __$HermesAgentPluginMcpDtoCopyWithImpl(this._self, this._then);

  final _HermesAgentPluginMcpDto _self;
  final $Res Function(_HermesAgentPluginMcpDto) _then;

/// Create a copy of HermesAgentPluginMcpDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mcpServers = null,}) {
  return _then(_HermesAgentPluginMcpDto(
mcpServers: null == mcpServers ? _self._mcpServers : mcpServers // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}


}

// dart format on
