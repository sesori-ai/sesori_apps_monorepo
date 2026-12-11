// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'omp_user_mcp_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OmpUserMcpConfigDto {

 Map<String, Object?>? get mcpServers;
/// Create a copy of OmpUserMcpConfigDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmpUserMcpConfigDtoCopyWith<OmpUserMcpConfigDto> get copyWith => _$OmpUserMcpConfigDtoCopyWithImpl<OmpUserMcpConfigDto>(this as OmpUserMcpConfigDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OmpUserMcpConfigDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmpUserMcpConfigDto&&const DeepCollectionEquality().equals(other.mcpServers, _this.mcpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmpUserMcpConfigDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.mcpServers));
}

@override
String toString() {
  final _this = this as OmpUserMcpConfigDto;
  return 'OmpUserMcpConfigDto(mcpServers: ${_this.mcpServers})';
}


}

/// @nodoc
abstract mixin class $OmpUserMcpConfigDtoCopyWith<$Res>  {
  factory $OmpUserMcpConfigDtoCopyWith(OmpUserMcpConfigDto value, $Res Function(OmpUserMcpConfigDto) _then) = _$OmpUserMcpConfigDtoCopyWithImpl;
@useResult
$Res call({
 Map<String, Object?>? mcpServers
});




}
/// @nodoc
class _$OmpUserMcpConfigDtoCopyWithImpl<$Res>
    implements $OmpUserMcpConfigDtoCopyWith<$Res> {
  _$OmpUserMcpConfigDtoCopyWithImpl(this._self, this._then);

  final OmpUserMcpConfigDto _self;
  final $Res Function(OmpUserMcpConfigDto) _then;

/// Create a copy of OmpUserMcpConfigDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mcpServers = freezed,}) {
  return _then(OmpUserMcpConfigDto(
mcpServers: freezed == mcpServers ? _self.mcpServers : mcpServers // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _OmpUserMcpConfigDto implements OmpUserMcpConfigDto {
  const _OmpUserMcpConfigDto({required  Map<String, Object?>? mcpServers}): _mcpServers = mcpServers;
  factory _OmpUserMcpConfigDto.fromJson(Map<String, dynamic> json) => _$OmpUserMcpConfigDtoFromJson(json);

 final  Map<String, Object?>? _mcpServers;
@override Map<String, Object?>? get mcpServers {
  final value = _mcpServers;
  if (value == null) return null;
  if (_mcpServers is EqualUnmodifiableMapView) return _mcpServers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


/// Create a copy of OmpUserMcpConfigDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmpUserMcpConfigDtoCopyWith<_OmpUserMcpConfigDto> get copyWith => __$OmpUserMcpConfigDtoCopyWithImpl<_OmpUserMcpConfigDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmpUserMcpConfigDto&&const DeepCollectionEquality().equals(other.mcpServers, _mcpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_mcpServers));
}

@override
String toString() {
    return 'OmpUserMcpConfigDto(mcpServers: $mcpServers)';
}


}

/// @nodoc
abstract mixin class _$OmpUserMcpConfigDtoCopyWith<$Res> implements $OmpUserMcpConfigDtoCopyWith<$Res> {
  factory _$OmpUserMcpConfigDtoCopyWith(_OmpUserMcpConfigDto value, $Res Function(_OmpUserMcpConfigDto) _then) = __$OmpUserMcpConfigDtoCopyWithImpl;
@override @useResult
$Res call({
 Map<String, Object?>? mcpServers
});




}
/// @nodoc
class __$OmpUserMcpConfigDtoCopyWithImpl<$Res>
    implements _$OmpUserMcpConfigDtoCopyWith<$Res> {
  __$OmpUserMcpConfigDtoCopyWithImpl(this._self, this._then);

  final _OmpUserMcpConfigDto _self;
  final $Res Function(_OmpUserMcpConfigDto) _then;

/// Create a copy of OmpUserMcpConfigDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mcpServers = freezed,}) {
  return _then(_OmpUserMcpConfigDto(
mcpServers: freezed == mcpServers ? _self._mcpServers : mcpServers // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,
  ));
}


}


/// @nodoc
mixin _$OmpUserSettingsDto {

 OmpUserMcpSettingsDto? get mcp;
/// Create a copy of OmpUserSettingsDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmpUserSettingsDtoCopyWith<OmpUserSettingsDto> get copyWith => _$OmpUserSettingsDtoCopyWithImpl<OmpUserSettingsDto>(this as OmpUserSettingsDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OmpUserSettingsDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmpUserSettingsDto&&(identical(other.mcp, _this.mcp) || other.mcp == _this.mcp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmpUserSettingsDto;
  return Object.hash(runtimeType,_this.mcp);
}

@override
String toString() {
  final _this = this as OmpUserSettingsDto;
  return 'OmpUserSettingsDto(mcp: ${_this.mcp})';
}


}

/// @nodoc
abstract mixin class $OmpUserSettingsDtoCopyWith<$Res>  {
  factory $OmpUserSettingsDtoCopyWith(OmpUserSettingsDto value, $Res Function(OmpUserSettingsDto) _then) = _$OmpUserSettingsDtoCopyWithImpl;
@useResult
$Res call({
 OmpUserMcpSettingsDto? mcp
});


$OmpUserMcpSettingsDtoCopyWith<$Res>? get mcp;

}
/// @nodoc
class _$OmpUserSettingsDtoCopyWithImpl<$Res>
    implements $OmpUserSettingsDtoCopyWith<$Res> {
  _$OmpUserSettingsDtoCopyWithImpl(this._self, this._then);

  final OmpUserSettingsDto _self;
  final $Res Function(OmpUserSettingsDto) _then;

/// Create a copy of OmpUserSettingsDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mcp = freezed,}) {
  return _then(OmpUserSettingsDto(
mcp: freezed == mcp ? _self.mcp : mcp // ignore: cast_nullable_to_non_nullable
as OmpUserMcpSettingsDto?,
  ));
}
/// Create a copy of OmpUserSettingsDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OmpUserMcpSettingsDtoCopyWith<$Res>? get mcp {
    if (_self.mcp == null) {
    return null;
  }

  return $OmpUserMcpSettingsDtoCopyWith<$Res>(_self.mcp!, (value) {
    return _then(_self.copyWith(mcp: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _OmpUserSettingsDto implements OmpUserSettingsDto {
  const _OmpUserSettingsDto({required this.mcp});
  factory _OmpUserSettingsDto.fromJson(Map<String, dynamic> json) => _$OmpUserSettingsDtoFromJson(json);

@override final  OmpUserMcpSettingsDto? mcp;

/// Create a copy of OmpUserSettingsDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmpUserSettingsDtoCopyWith<_OmpUserSettingsDto> get copyWith => __$OmpUserSettingsDtoCopyWithImpl<_OmpUserSettingsDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmpUserSettingsDto&&(identical(other.mcp, mcp) || other.mcp == mcp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,mcp);
}

@override
String toString() {
    return 'OmpUserSettingsDto(mcp: $mcp)';
}


}

/// @nodoc
abstract mixin class _$OmpUserSettingsDtoCopyWith<$Res> implements $OmpUserSettingsDtoCopyWith<$Res> {
  factory _$OmpUserSettingsDtoCopyWith(_OmpUserSettingsDto value, $Res Function(_OmpUserSettingsDto) _then) = __$OmpUserSettingsDtoCopyWithImpl;
@override @useResult
$Res call({
 OmpUserMcpSettingsDto? mcp
});


@override $OmpUserMcpSettingsDtoCopyWith<$Res>? get mcp;

}
/// @nodoc
class __$OmpUserSettingsDtoCopyWithImpl<$Res>
    implements _$OmpUserSettingsDtoCopyWith<$Res> {
  __$OmpUserSettingsDtoCopyWithImpl(this._self, this._then);

  final _OmpUserSettingsDto _self;
  final $Res Function(_OmpUserSettingsDto) _then;

/// Create a copy of OmpUserSettingsDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mcp = freezed,}) {
  return _then(_OmpUserSettingsDto(
mcp: freezed == mcp ? _self.mcp : mcp // ignore: cast_nullable_to_non_nullable
as OmpUserMcpSettingsDto?,
  ));
}

/// Create a copy of OmpUserSettingsDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OmpUserMcpSettingsDtoCopyWith<$Res>? get mcp {
    if (_self.mcp == null) {
    return null;
  }

  return $OmpUserMcpSettingsDtoCopyWith<$Res>(_self.mcp!, (value) {
    return _then(_self.copyWith(mcp: value));
  });
}
}


/// @nodoc
mixin _$OmpUserMcpSettingsDto {

 List<String>? get acpServers;
/// Create a copy of OmpUserMcpSettingsDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmpUserMcpSettingsDtoCopyWith<OmpUserMcpSettingsDto> get copyWith => _$OmpUserMcpSettingsDtoCopyWithImpl<OmpUserMcpSettingsDto>(this as OmpUserMcpSettingsDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OmpUserMcpSettingsDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmpUserMcpSettingsDto&&const DeepCollectionEquality().equals(other.acpServers, _this.acpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmpUserMcpSettingsDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.acpServers));
}

@override
String toString() {
  final _this = this as OmpUserMcpSettingsDto;
  return 'OmpUserMcpSettingsDto(acpServers: ${_this.acpServers})';
}


}

/// @nodoc
abstract mixin class $OmpUserMcpSettingsDtoCopyWith<$Res>  {
  factory $OmpUserMcpSettingsDtoCopyWith(OmpUserMcpSettingsDto value, $Res Function(OmpUserMcpSettingsDto) _then) = _$OmpUserMcpSettingsDtoCopyWithImpl;
@useResult
$Res call({
 List<String>? acpServers
});




}
/// @nodoc
class _$OmpUserMcpSettingsDtoCopyWithImpl<$Res>
    implements $OmpUserMcpSettingsDtoCopyWith<$Res> {
  _$OmpUserMcpSettingsDtoCopyWithImpl(this._self, this._then);

  final OmpUserMcpSettingsDto _self;
  final $Res Function(OmpUserMcpSettingsDto) _then;

/// Create a copy of OmpUserMcpSettingsDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? acpServers = freezed,}) {
  return _then(OmpUserMcpSettingsDto(
acpServers: freezed == acpServers ? _self.acpServers : acpServers // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _OmpUserMcpSettingsDto implements OmpUserMcpSettingsDto {
  const _OmpUserMcpSettingsDto({required  List<String>? acpServers}): _acpServers = acpServers;
  factory _OmpUserMcpSettingsDto.fromJson(Map<String, dynamic> json) => _$OmpUserMcpSettingsDtoFromJson(json);

 final  List<String>? _acpServers;
@override List<String>? get acpServers {
  final value = _acpServers;
  if (value == null) return null;
  if (_acpServers is EqualUnmodifiableListView) return _acpServers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of OmpUserMcpSettingsDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmpUserMcpSettingsDtoCopyWith<_OmpUserMcpSettingsDto> get copyWith => __$OmpUserMcpSettingsDtoCopyWithImpl<_OmpUserMcpSettingsDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmpUserMcpSettingsDto&&const DeepCollectionEquality().equals(other.acpServers, _acpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_acpServers));
}

@override
String toString() {
    return 'OmpUserMcpSettingsDto(acpServers: $acpServers)';
}


}

/// @nodoc
abstract mixin class _$OmpUserMcpSettingsDtoCopyWith<$Res> implements $OmpUserMcpSettingsDtoCopyWith<$Res> {
  factory _$OmpUserMcpSettingsDtoCopyWith(_OmpUserMcpSettingsDto value, $Res Function(_OmpUserMcpSettingsDto) _then) = __$OmpUserMcpSettingsDtoCopyWithImpl;
@override @useResult
$Res call({
 List<String>? acpServers
});




}
/// @nodoc
class __$OmpUserMcpSettingsDtoCopyWithImpl<$Res>
    implements _$OmpUserMcpSettingsDtoCopyWith<$Res> {
  __$OmpUserMcpSettingsDtoCopyWithImpl(this._self, this._then);

  final _OmpUserMcpSettingsDto _self;
  final $Res Function(_OmpUserMcpSettingsDto) _then;

/// Create a copy of OmpUserMcpSettingsDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? acpServers = freezed,}) {
  return _then(_OmpUserMcpSettingsDto(
acpServers: freezed == acpServers ? _self._acpServers : acpServers // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}


}

/// @nodoc
mixin _$OmpConfigOverlay {

 OmpMcpOverlaySettings get mcp;
/// Create a copy of OmpConfigOverlay
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmpConfigOverlayCopyWith<OmpConfigOverlay> get copyWith => _$OmpConfigOverlayCopyWithImpl<OmpConfigOverlay>(this as OmpConfigOverlay, _$identity);

  /// Serializes this OmpConfigOverlay to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OmpConfigOverlay;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmpConfigOverlay&&(identical(other.mcp, _this.mcp) || other.mcp == _this.mcp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmpConfigOverlay;
  return Object.hash(runtimeType,_this.mcp);
}

@override
String toString() {
  final _this = this as OmpConfigOverlay;
  return 'OmpConfigOverlay(mcp: ${_this.mcp})';
}


}

/// @nodoc
abstract mixin class $OmpConfigOverlayCopyWith<$Res>  {
  factory $OmpConfigOverlayCopyWith(OmpConfigOverlay value, $Res Function(OmpConfigOverlay) _then) = _$OmpConfigOverlayCopyWithImpl;
@useResult
$Res call({
 OmpMcpOverlaySettings mcp
});


$OmpMcpOverlaySettingsCopyWith<$Res> get mcp;

}
/// @nodoc
class _$OmpConfigOverlayCopyWithImpl<$Res>
    implements $OmpConfigOverlayCopyWith<$Res> {
  _$OmpConfigOverlayCopyWithImpl(this._self, this._then);

  final OmpConfigOverlay _self;
  final $Res Function(OmpConfigOverlay) _then;

/// Create a copy of OmpConfigOverlay
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mcp = null,}) {
  return _then(OmpConfigOverlay(
mcp: null == mcp ? _self.mcp : mcp // ignore: cast_nullable_to_non_nullable
as OmpMcpOverlaySettings,
  ));
}
/// Create a copy of OmpConfigOverlay
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OmpMcpOverlaySettingsCopyWith<$Res> get mcp {
  
  return $OmpMcpOverlaySettingsCopyWith<$Res>(_self.mcp, (value) {
    return _then(_self.copyWith(mcp: value));
  });
}
}



/// @nodoc
@JsonSerializable(createFactory: false)

class _OmpConfigOverlay implements OmpConfigOverlay {
  const _OmpConfigOverlay({required this.mcp});
  

@override final  OmpMcpOverlaySettings mcp;

/// Create a copy of OmpConfigOverlay
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmpConfigOverlayCopyWith<_OmpConfigOverlay> get copyWith => __$OmpConfigOverlayCopyWithImpl<_OmpConfigOverlay>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OmpConfigOverlayToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmpConfigOverlay&&(identical(other.mcp, mcp) || other.mcp == mcp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,mcp);
}

@override
String toString() {
    return 'OmpConfigOverlay(mcp: $mcp)';
}


}

/// @nodoc
abstract mixin class _$OmpConfigOverlayCopyWith<$Res> implements $OmpConfigOverlayCopyWith<$Res> {
  factory _$OmpConfigOverlayCopyWith(_OmpConfigOverlay value, $Res Function(_OmpConfigOverlay) _then) = __$OmpConfigOverlayCopyWithImpl;
@override @useResult
$Res call({
 OmpMcpOverlaySettings mcp
});


@override $OmpMcpOverlaySettingsCopyWith<$Res> get mcp;

}
/// @nodoc
class __$OmpConfigOverlayCopyWithImpl<$Res>
    implements _$OmpConfigOverlayCopyWith<$Res> {
  __$OmpConfigOverlayCopyWithImpl(this._self, this._then);

  final _OmpConfigOverlay _self;
  final $Res Function(_OmpConfigOverlay) _then;

/// Create a copy of OmpConfigOverlay
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mcp = null,}) {
  return _then(_OmpConfigOverlay(
mcp: null == mcp ? _self.mcp : mcp // ignore: cast_nullable_to_non_nullable
as OmpMcpOverlaySettings,
  ));
}

/// Create a copy of OmpConfigOverlay
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OmpMcpOverlaySettingsCopyWith<$Res> get mcp {
  
  return $OmpMcpOverlaySettingsCopyWith<$Res>(_self.mcp, (value) {
    return _then(_self.copyWith(mcp: value));
  });
}
}

/// @nodoc
mixin _$OmpMcpOverlaySettings {

 List<String> get acpServers;
/// Create a copy of OmpMcpOverlaySettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OmpMcpOverlaySettingsCopyWith<OmpMcpOverlaySettings> get copyWith => _$OmpMcpOverlaySettingsCopyWithImpl<OmpMcpOverlaySettings>(this as OmpMcpOverlaySettings, _$identity);

  /// Serializes this OmpMcpOverlaySettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OmpMcpOverlaySettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OmpMcpOverlaySettings&&const DeepCollectionEquality().equals(other.acpServers, _this.acpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OmpMcpOverlaySettings;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.acpServers));
}

@override
String toString() {
  final _this = this as OmpMcpOverlaySettings;
  return 'OmpMcpOverlaySettings(acpServers: ${_this.acpServers})';
}


}

/// @nodoc
abstract mixin class $OmpMcpOverlaySettingsCopyWith<$Res>  {
  factory $OmpMcpOverlaySettingsCopyWith(OmpMcpOverlaySettings value, $Res Function(OmpMcpOverlaySettings) _then) = _$OmpMcpOverlaySettingsCopyWithImpl;
@useResult
$Res call({
 List<String> acpServers
});




}
/// @nodoc
class _$OmpMcpOverlaySettingsCopyWithImpl<$Res>
    implements $OmpMcpOverlaySettingsCopyWith<$Res> {
  _$OmpMcpOverlaySettingsCopyWithImpl(this._self, this._then);

  final OmpMcpOverlaySettings _self;
  final $Res Function(OmpMcpOverlaySettings) _then;

/// Create a copy of OmpMcpOverlaySettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? acpServers = null,}) {
  return _then(OmpMcpOverlaySettings(
acpServers: null == acpServers ? _self.acpServers : acpServers // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}



/// @nodoc
@JsonSerializable(createFactory: false)

class _OmpMcpOverlaySettings implements OmpMcpOverlaySettings {
  const _OmpMcpOverlaySettings({required  List<String> acpServers}): _acpServers = acpServers;
  

 final  List<String> _acpServers;
@override List<String> get acpServers {
  if (_acpServers is EqualUnmodifiableListView) return _acpServers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_acpServers);
}


/// Create a copy of OmpMcpOverlaySettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OmpMcpOverlaySettingsCopyWith<_OmpMcpOverlaySettings> get copyWith => __$OmpMcpOverlaySettingsCopyWithImpl<_OmpMcpOverlaySettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OmpMcpOverlaySettingsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OmpMcpOverlaySettings&&const DeepCollectionEquality().equals(other.acpServers, _acpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_acpServers));
}

@override
String toString() {
    return 'OmpMcpOverlaySettings(acpServers: $acpServers)';
}


}

/// @nodoc
abstract mixin class _$OmpMcpOverlaySettingsCopyWith<$Res> implements $OmpMcpOverlaySettingsCopyWith<$Res> {
  factory _$OmpMcpOverlaySettingsCopyWith(_OmpMcpOverlaySettings value, $Res Function(_OmpMcpOverlaySettings) _then) = __$OmpMcpOverlaySettingsCopyWithImpl;
@override @useResult
$Res call({
 List<String> acpServers
});




}
/// @nodoc
class __$OmpMcpOverlaySettingsCopyWithImpl<$Res>
    implements _$OmpMcpOverlaySettingsCopyWith<$Res> {
  __$OmpMcpOverlaySettingsCopyWithImpl(this._self, this._then);

  final _OmpMcpOverlaySettings _self;
  final $Res Function(_OmpMcpOverlaySettings) _then;

/// Create a copy of OmpMcpOverlaySettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? acpServers = null,}) {
  return _then(_OmpMcpOverlaySettings(
acpServers: null == acpServers ? _self._acpServers : acpServers // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
