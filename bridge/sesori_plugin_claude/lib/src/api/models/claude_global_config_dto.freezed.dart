// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'claude_global_config_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ClaudeGlobalConfigDto {

 ClaudeOAuthAccountDto? get oauthAccount;
/// Create a copy of ClaudeGlobalConfigDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClaudeGlobalConfigDtoCopyWith<ClaudeGlobalConfigDto> get copyWith => _$ClaudeGlobalConfigDtoCopyWithImpl<ClaudeGlobalConfigDto>(this as ClaudeGlobalConfigDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClaudeGlobalConfigDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClaudeGlobalConfigDto&&(identical(other.oauthAccount, _this.oauthAccount) || other.oauthAccount == _this.oauthAccount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ClaudeGlobalConfigDto;
  return Object.hash(runtimeType,_this.oauthAccount);
}

@override
String toString() {
  final _this = this as ClaudeGlobalConfigDto;
  return 'ClaudeGlobalConfigDto(oauthAccount: ${_this.oauthAccount})';
}


}

/// @nodoc
abstract mixin class $ClaudeGlobalConfigDtoCopyWith<$Res>  {
  factory $ClaudeGlobalConfigDtoCopyWith(ClaudeGlobalConfigDto value, $Res Function(ClaudeGlobalConfigDto) _then) = _$ClaudeGlobalConfigDtoCopyWithImpl;
@useResult
$Res call({
 ClaudeOAuthAccountDto? oauthAccount
});


$ClaudeOAuthAccountDtoCopyWith<$Res>? get oauthAccount;

}
/// @nodoc
class _$ClaudeGlobalConfigDtoCopyWithImpl<$Res>
    implements $ClaudeGlobalConfigDtoCopyWith<$Res> {
  _$ClaudeGlobalConfigDtoCopyWithImpl(this._self, this._then);

  final ClaudeGlobalConfigDto _self;
  final $Res Function(ClaudeGlobalConfigDto) _then;

/// Create a copy of ClaudeGlobalConfigDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? oauthAccount = freezed,}) {
  return _then(ClaudeGlobalConfigDto(
oauthAccount: freezed == oauthAccount ? _self.oauthAccount : oauthAccount // ignore: cast_nullable_to_non_nullable
as ClaudeOAuthAccountDto?,
  ));
}
/// Create a copy of ClaudeGlobalConfigDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClaudeOAuthAccountDtoCopyWith<$Res>? get oauthAccount {
    if (_self.oauthAccount == null) {
    return null;
  }

  return $ClaudeOAuthAccountDtoCopyWith<$Res>(_self.oauthAccount!, (value) {
    return _then(_self.copyWith(oauthAccount: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _ClaudeGlobalConfigDto implements ClaudeGlobalConfigDto {
  const _ClaudeGlobalConfigDto({required this.oauthAccount});
  factory _ClaudeGlobalConfigDto.fromJson(Map<String, dynamic> json) => _$ClaudeGlobalConfigDtoFromJson(json);

@override final  ClaudeOAuthAccountDto? oauthAccount;

/// Create a copy of ClaudeGlobalConfigDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClaudeGlobalConfigDtoCopyWith<_ClaudeGlobalConfigDto> get copyWith => __$ClaudeGlobalConfigDtoCopyWithImpl<_ClaudeGlobalConfigDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClaudeGlobalConfigDto&&(identical(other.oauthAccount, oauthAccount) || other.oauthAccount == oauthAccount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,oauthAccount);
}

@override
String toString() {
    return 'ClaudeGlobalConfigDto(oauthAccount: $oauthAccount)';
}


}

/// @nodoc
abstract mixin class _$ClaudeGlobalConfigDtoCopyWith<$Res> implements $ClaudeGlobalConfigDtoCopyWith<$Res> {
  factory _$ClaudeGlobalConfigDtoCopyWith(_ClaudeGlobalConfigDto value, $Res Function(_ClaudeGlobalConfigDto) _then) = __$ClaudeGlobalConfigDtoCopyWithImpl;
@override @useResult
$Res call({
 ClaudeOAuthAccountDto? oauthAccount
});


@override $ClaudeOAuthAccountDtoCopyWith<$Res>? get oauthAccount;

}
/// @nodoc
class __$ClaudeGlobalConfigDtoCopyWithImpl<$Res>
    implements _$ClaudeGlobalConfigDtoCopyWith<$Res> {
  __$ClaudeGlobalConfigDtoCopyWithImpl(this._self, this._then);

  final _ClaudeGlobalConfigDto _self;
  final $Res Function(_ClaudeGlobalConfigDto) _then;

/// Create a copy of ClaudeGlobalConfigDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? oauthAccount = freezed,}) {
  return _then(_ClaudeGlobalConfigDto(
oauthAccount: freezed == oauthAccount ? _self.oauthAccount : oauthAccount // ignore: cast_nullable_to_non_nullable
as ClaudeOAuthAccountDto?,
  ));
}

/// Create a copy of ClaudeGlobalConfigDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClaudeOAuthAccountDtoCopyWith<$Res>? get oauthAccount {
    if (_self.oauthAccount == null) {
    return null;
  }

  return $ClaudeOAuthAccountDtoCopyWith<$Res>(_self.oauthAccount!, (value) {
    return _then(_self.copyWith(oauthAccount: value));
  });
}
}


/// @nodoc
mixin _$ClaudeOAuthAccountDto {

 String? get emailAddress;
/// Create a copy of ClaudeOAuthAccountDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClaudeOAuthAccountDtoCopyWith<ClaudeOAuthAccountDto> get copyWith => _$ClaudeOAuthAccountDtoCopyWithImpl<ClaudeOAuthAccountDto>(this as ClaudeOAuthAccountDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClaudeOAuthAccountDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClaudeOAuthAccountDto&&(identical(other.emailAddress, _this.emailAddress) || other.emailAddress == _this.emailAddress));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ClaudeOAuthAccountDto;
  return Object.hash(runtimeType,_this.emailAddress);
}

@override
String toString() {
  final _this = this as ClaudeOAuthAccountDto;
  return 'ClaudeOAuthAccountDto(emailAddress: ${_this.emailAddress})';
}


}

/// @nodoc
abstract mixin class $ClaudeOAuthAccountDtoCopyWith<$Res>  {
  factory $ClaudeOAuthAccountDtoCopyWith(ClaudeOAuthAccountDto value, $Res Function(ClaudeOAuthAccountDto) _then) = _$ClaudeOAuthAccountDtoCopyWithImpl;
@useResult
$Res call({
 String? emailAddress
});




}
/// @nodoc
class _$ClaudeOAuthAccountDtoCopyWithImpl<$Res>
    implements $ClaudeOAuthAccountDtoCopyWith<$Res> {
  _$ClaudeOAuthAccountDtoCopyWithImpl(this._self, this._then);

  final ClaudeOAuthAccountDto _self;
  final $Res Function(ClaudeOAuthAccountDto) _then;

/// Create a copy of ClaudeOAuthAccountDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? emailAddress = freezed,}) {
  return _then(ClaudeOAuthAccountDto(
emailAddress: freezed == emailAddress ? _self.emailAddress : emailAddress // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _ClaudeOAuthAccountDto implements ClaudeOAuthAccountDto {
  const _ClaudeOAuthAccountDto({required this.emailAddress});
  factory _ClaudeOAuthAccountDto.fromJson(Map<String, dynamic> json) => _$ClaudeOAuthAccountDtoFromJson(json);

@override final  String? emailAddress;

/// Create a copy of ClaudeOAuthAccountDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClaudeOAuthAccountDtoCopyWith<_ClaudeOAuthAccountDto> get copyWith => __$ClaudeOAuthAccountDtoCopyWithImpl<_ClaudeOAuthAccountDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClaudeOAuthAccountDto&&(identical(other.emailAddress, emailAddress) || other.emailAddress == emailAddress));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,emailAddress);
}

@override
String toString() {
    return 'ClaudeOAuthAccountDto(emailAddress: $emailAddress)';
}


}

/// @nodoc
abstract mixin class _$ClaudeOAuthAccountDtoCopyWith<$Res> implements $ClaudeOAuthAccountDtoCopyWith<$Res> {
  factory _$ClaudeOAuthAccountDtoCopyWith(_ClaudeOAuthAccountDto value, $Res Function(_ClaudeOAuthAccountDto) _then) = __$ClaudeOAuthAccountDtoCopyWithImpl;
@override @useResult
$Res call({
 String? emailAddress
});




}
/// @nodoc
class __$ClaudeOAuthAccountDtoCopyWithImpl<$Res>
    implements _$ClaudeOAuthAccountDtoCopyWith<$Res> {
  __$ClaudeOAuthAccountDtoCopyWithImpl(this._self, this._then);

  final _ClaudeOAuthAccountDto _self;
  final $Res Function(_ClaudeOAuthAccountDto) _then;

/// Create a copy of ClaudeOAuthAccountDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? emailAddress = freezed,}) {
  return _then(_ClaudeOAuthAccountDto(
emailAddress: freezed == emailAddress ? _self.emailAddress : emailAddress // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
