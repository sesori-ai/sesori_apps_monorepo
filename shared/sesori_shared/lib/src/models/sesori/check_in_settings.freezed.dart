// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'check_in_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CheckInSettings {

/// How long Sesori waits between check-ins, and the shortest time between
/// two wake-ups of one agent.
@strictIntJsonConverter int get cadenceMinutes;/// When no check-in or agent wake-up runs, in the bridge computer's
/// local time; null when they may run at any hour.
 CheckInQuietHours? get quietHours;/// How many check-ins and agent wake-ups may run in one local day, across
/// every profile on the computer. Zero turns them all off.
@strictIntJsonConverter int get dailyCheckInCap;/// Whether Sesori and its agents send "Continue." by themselves once a
/// model's usage limit resets. Other sessions keep their own switch.
 bool get autoContinueAfterQuota;
/// Create a copy of CheckInSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CheckInSettingsCopyWith<CheckInSettings> get copyWith => _$CheckInSettingsCopyWithImpl<CheckInSettings>(this as CheckInSettings, _$identity);

  /// Serializes this CheckInSettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CheckInSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CheckInSettings&&(identical(other.cadenceMinutes, _this.cadenceMinutes) || other.cadenceMinutes == _this.cadenceMinutes)&&(identical(other.quietHours, _this.quietHours) || other.quietHours == _this.quietHours)&&(identical(other.dailyCheckInCap, _this.dailyCheckInCap) || other.dailyCheckInCap == _this.dailyCheckInCap)&&(identical(other.autoContinueAfterQuota, _this.autoContinueAfterQuota) || other.autoContinueAfterQuota == _this.autoContinueAfterQuota));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CheckInSettings;
  return Object.hash(runtimeType,_this.cadenceMinutes,_this.quietHours,_this.dailyCheckInCap,_this.autoContinueAfterQuota);
}

@override
String toString() {
  final _this = this as CheckInSettings;
  return 'CheckInSettings(cadenceMinutes: ${_this.cadenceMinutes}, quietHours: ${_this.quietHours}, dailyCheckInCap: ${_this.dailyCheckInCap}, autoContinueAfterQuota: ${_this.autoContinueAfterQuota})';
}


}

/// @nodoc
abstract mixin class $CheckInSettingsCopyWith<$Res>  {
  factory $CheckInSettingsCopyWith(CheckInSettings value, $Res Function(CheckInSettings) _then) = _$CheckInSettingsCopyWithImpl;
@useResult
$Res call({
@strictIntJsonConverter int cadenceMinutes, CheckInQuietHours? quietHours,@strictIntJsonConverter int dailyCheckInCap, bool autoContinueAfterQuota
});


$CheckInQuietHoursCopyWith<$Res>? get quietHours;

}
/// @nodoc
class _$CheckInSettingsCopyWithImpl<$Res>
    implements $CheckInSettingsCopyWith<$Res> {
  _$CheckInSettingsCopyWithImpl(this._self, this._then);

  final CheckInSettings _self;
  final $Res Function(CheckInSettings) _then;

/// Create a copy of CheckInSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? cadenceMinutes = null,Object? quietHours = freezed,Object? dailyCheckInCap = null,Object? autoContinueAfterQuota = null,}) {
  return _then(CheckInSettings(
cadenceMinutes: null == cadenceMinutes ? _self.cadenceMinutes : cadenceMinutes // ignore: cast_nullable_to_non_nullable
as int,quietHours: freezed == quietHours ? _self.quietHours : quietHours // ignore: cast_nullable_to_non_nullable
as CheckInQuietHours?,dailyCheckInCap: null == dailyCheckInCap ? _self.dailyCheckInCap : dailyCheckInCap // ignore: cast_nullable_to_non_nullable
as int,autoContinueAfterQuota: null == autoContinueAfterQuota ? _self.autoContinueAfterQuota : autoContinueAfterQuota // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of CheckInSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CheckInQuietHoursCopyWith<$Res>? get quietHours {
    if (_self.quietHours == null) {
    return null;
  }

  return $CheckInQuietHoursCopyWith<$Res>(_self.quietHours!, (value) {
    return _then(_self.copyWith(quietHours: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _CheckInSettings extends CheckInSettings {
  const _CheckInSettings({@strictIntJsonConverter required this.cadenceMinutes, required this.quietHours, @strictIntJsonConverter required this.dailyCheckInCap, this.autoContinueAfterQuota = true}): super._();
  factory _CheckInSettings.fromJson(Map<String, dynamic> json) => _$CheckInSettingsFromJson(json);

/// How long Sesori waits between check-ins, and the shortest time between
/// two wake-ups of one agent.
@override@strictIntJsonConverter final  int cadenceMinutes;
/// When no check-in or agent wake-up runs, in the bridge computer's
/// local time; null when they may run at any hour.
@override final  CheckInQuietHours? quietHours;
/// How many check-ins and agent wake-ups may run in one local day, across
/// every profile on the computer. Zero turns them all off.
@override@strictIntJsonConverter final  int dailyCheckInCap;
/// Whether Sesori and its agents send "Continue." by themselves once a
/// model's usage limit resets. Other sessions keep their own switch.
@override@JsonKey() final  bool autoContinueAfterQuota;

/// Create a copy of CheckInSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CheckInSettingsCopyWith<_CheckInSettings> get copyWith => __$CheckInSettingsCopyWithImpl<_CheckInSettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CheckInSettingsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CheckInSettings&&(identical(other.cadenceMinutes, cadenceMinutes) || other.cadenceMinutes == cadenceMinutes)&&(identical(other.quietHours, quietHours) || other.quietHours == quietHours)&&(identical(other.dailyCheckInCap, dailyCheckInCap) || other.dailyCheckInCap == dailyCheckInCap)&&(identical(other.autoContinueAfterQuota, autoContinueAfterQuota) || other.autoContinueAfterQuota == autoContinueAfterQuota));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,cadenceMinutes,quietHours,dailyCheckInCap,autoContinueAfterQuota);
}

@override
String toString() {
    return 'CheckInSettings(cadenceMinutes: $cadenceMinutes, quietHours: $quietHours, dailyCheckInCap: $dailyCheckInCap, autoContinueAfterQuota: $autoContinueAfterQuota)';
}


}

/// @nodoc
abstract mixin class _$CheckInSettingsCopyWith<$Res> implements $CheckInSettingsCopyWith<$Res> {
  factory _$CheckInSettingsCopyWith(_CheckInSettings value, $Res Function(_CheckInSettings) _then) = __$CheckInSettingsCopyWithImpl;
@override @useResult
$Res call({
@strictIntJsonConverter int cadenceMinutes, CheckInQuietHours? quietHours,@strictIntJsonConverter int dailyCheckInCap, bool autoContinueAfterQuota
});


@override $CheckInQuietHoursCopyWith<$Res>? get quietHours;

}
/// @nodoc
class __$CheckInSettingsCopyWithImpl<$Res>
    implements _$CheckInSettingsCopyWith<$Res> {
  __$CheckInSettingsCopyWithImpl(this._self, this._then);

  final _CheckInSettings _self;
  final $Res Function(_CheckInSettings) _then;

/// Create a copy of CheckInSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? cadenceMinutes = null,Object? quietHours = freezed,Object? dailyCheckInCap = null,Object? autoContinueAfterQuota = null,}) {
  return _then(_CheckInSettings(
cadenceMinutes: null == cadenceMinutes ? _self.cadenceMinutes : cadenceMinutes // ignore: cast_nullable_to_non_nullable
as int,quietHours: freezed == quietHours ? _self.quietHours : quietHours // ignore: cast_nullable_to_non_nullable
as CheckInQuietHours?,dailyCheckInCap: null == dailyCheckInCap ? _self.dailyCheckInCap : dailyCheckInCap // ignore: cast_nullable_to_non_nullable
as int,autoContinueAfterQuota: null == autoContinueAfterQuota ? _self.autoContinueAfterQuota : autoContinueAfterQuota // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of CheckInSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CheckInQuietHoursCopyWith<$Res>? get quietHours {
    if (_self.quietHours == null) {
    return null;
  }

  return $CheckInQuietHoursCopyWith<$Res>(_self.quietHours!, (value) {
    return _then(_self.copyWith(quietHours: value));
  });
}
}


/// @nodoc
mixin _$CheckInQuietHours {

@strictIntJsonConverter int get startMinute;@strictIntJsonConverter int get endMinute;
/// Create a copy of CheckInQuietHours
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CheckInQuietHoursCopyWith<CheckInQuietHours> get copyWith => _$CheckInQuietHoursCopyWithImpl<CheckInQuietHours>(this as CheckInQuietHours, _$identity);

  /// Serializes this CheckInQuietHours to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CheckInQuietHours;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CheckInQuietHours&&(identical(other.startMinute, _this.startMinute) || other.startMinute == _this.startMinute)&&(identical(other.endMinute, _this.endMinute) || other.endMinute == _this.endMinute));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CheckInQuietHours;
  return Object.hash(runtimeType,_this.startMinute,_this.endMinute);
}

@override
String toString() {
  final _this = this as CheckInQuietHours;
  return 'CheckInQuietHours(startMinute: ${_this.startMinute}, endMinute: ${_this.endMinute})';
}


}

/// @nodoc
abstract mixin class $CheckInQuietHoursCopyWith<$Res>  {
  factory $CheckInQuietHoursCopyWith(CheckInQuietHours value, $Res Function(CheckInQuietHours) _then) = _$CheckInQuietHoursCopyWithImpl;
@useResult
$Res call({
@strictIntJsonConverter int startMinute,@strictIntJsonConverter int endMinute
});




}
/// @nodoc
class _$CheckInQuietHoursCopyWithImpl<$Res>
    implements $CheckInQuietHoursCopyWith<$Res> {
  _$CheckInQuietHoursCopyWithImpl(this._self, this._then);

  final CheckInQuietHours _self;
  final $Res Function(CheckInQuietHours) _then;

/// Create a copy of CheckInQuietHours
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? startMinute = null,Object? endMinute = null,}) {
  return _then(CheckInQuietHours(
startMinute: null == startMinute ? _self.startMinute : startMinute // ignore: cast_nullable_to_non_nullable
as int,endMinute: null == endMinute ? _self.endMinute : endMinute // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _CheckInQuietHours extends CheckInQuietHours {
  const _CheckInQuietHours({@strictIntJsonConverter required this.startMinute, @strictIntJsonConverter required this.endMinute}): super._();
  factory _CheckInQuietHours.fromJson(Map<String, dynamic> json) => _$CheckInQuietHoursFromJson(json);

@override@strictIntJsonConverter final  int startMinute;
@override@strictIntJsonConverter final  int endMinute;

/// Create a copy of CheckInQuietHours
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CheckInQuietHoursCopyWith<_CheckInQuietHours> get copyWith => __$CheckInQuietHoursCopyWithImpl<_CheckInQuietHours>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CheckInQuietHoursToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CheckInQuietHours&&(identical(other.startMinute, startMinute) || other.startMinute == startMinute)&&(identical(other.endMinute, endMinute) || other.endMinute == endMinute));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,startMinute,endMinute);
}

@override
String toString() {
    return 'CheckInQuietHours(startMinute: $startMinute, endMinute: $endMinute)';
}


}

/// @nodoc
abstract mixin class _$CheckInQuietHoursCopyWith<$Res> implements $CheckInQuietHoursCopyWith<$Res> {
  factory _$CheckInQuietHoursCopyWith(_CheckInQuietHours value, $Res Function(_CheckInQuietHours) _then) = __$CheckInQuietHoursCopyWithImpl;
@override @useResult
$Res call({
@strictIntJsonConverter int startMinute,@strictIntJsonConverter int endMinute
});




}
/// @nodoc
class __$CheckInQuietHoursCopyWithImpl<$Res>
    implements _$CheckInQuietHoursCopyWith<$Res> {
  __$CheckInQuietHoursCopyWithImpl(this._self, this._then);

  final _CheckInQuietHours _self;
  final $Res Function(_CheckInQuietHours) _then;

/// Create a copy of CheckInQuietHours
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? startMinute = null,Object? endMinute = null,}) {
  return _then(_CheckInQuietHours(
startMinute: null == startMinute ? _self.startMinute : startMinute // ignore: cast_nullable_to_non_nullable
as int,endMinute: null == endMinute ? _self.endMinute : endMinute // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
