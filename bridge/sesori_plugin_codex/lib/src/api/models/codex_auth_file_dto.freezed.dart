// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'codex_auth_file_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CodexAuthFileDto {

 CodexAuthFileTokensDto? get tokens;
/// Create a copy of CodexAuthFileDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexAuthFileDtoCopyWith<CodexAuthFileDto> get copyWith => _$CodexAuthFileDtoCopyWithImpl<CodexAuthFileDto>(this as CodexAuthFileDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexAuthFileDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexAuthFileDto&&(identical(other.tokens, _this.tokens) || other.tokens == _this.tokens));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexAuthFileDto;
  return Object.hash(runtimeType,_this.tokens);
}



}

/// @nodoc
abstract mixin class $CodexAuthFileDtoCopyWith<$Res>  {
  factory $CodexAuthFileDtoCopyWith(CodexAuthFileDto value, $Res Function(CodexAuthFileDto) _then) = _$CodexAuthFileDtoCopyWithImpl;
@useResult
$Res call({
 CodexAuthFileTokensDto? tokens
});


$CodexAuthFileTokensDtoCopyWith<$Res>? get tokens;

}
/// @nodoc
class _$CodexAuthFileDtoCopyWithImpl<$Res>
    implements $CodexAuthFileDtoCopyWith<$Res> {
  _$CodexAuthFileDtoCopyWithImpl(this._self, this._then);

  final CodexAuthFileDto _self;
  final $Res Function(CodexAuthFileDto) _then;

/// Create a copy of CodexAuthFileDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tokens = freezed,}) {
  return _then(CodexAuthFileDto(
tokens: freezed == tokens ? _self.tokens : tokens // ignore: cast_nullable_to_non_nullable
as CodexAuthFileTokensDto?,
  ));
}
/// Create a copy of CodexAuthFileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexAuthFileTokensDtoCopyWith<$Res>? get tokens {
    if (_self.tokens == null) {
    return null;
  }

  return $CodexAuthFileTokensDtoCopyWith<$Res>(_self.tokens!, (value) {
    return _then(_self.copyWith(tokens: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexAuthFileDto implements CodexAuthFileDto {
  const _CodexAuthFileDto({required this.tokens});
  factory _CodexAuthFileDto.fromJson(Map<String, dynamic> json) => _$CodexAuthFileDtoFromJson(json);

@override final  CodexAuthFileTokensDto? tokens;

/// Create a copy of CodexAuthFileDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexAuthFileDtoCopyWith<_CodexAuthFileDto> get copyWith => __$CodexAuthFileDtoCopyWithImpl<_CodexAuthFileDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexAuthFileDto&&(identical(other.tokens, tokens) || other.tokens == tokens));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,tokens);
}



}

/// @nodoc
abstract mixin class _$CodexAuthFileDtoCopyWith<$Res> implements $CodexAuthFileDtoCopyWith<$Res> {
  factory _$CodexAuthFileDtoCopyWith(_CodexAuthFileDto value, $Res Function(_CodexAuthFileDto) _then) = __$CodexAuthFileDtoCopyWithImpl;
@override @useResult
$Res call({
 CodexAuthFileTokensDto? tokens
});


@override $CodexAuthFileTokensDtoCopyWith<$Res>? get tokens;

}
/// @nodoc
class __$CodexAuthFileDtoCopyWithImpl<$Res>
    implements _$CodexAuthFileDtoCopyWith<$Res> {
  __$CodexAuthFileDtoCopyWithImpl(this._self, this._then);

  final _CodexAuthFileDto _self;
  final $Res Function(_CodexAuthFileDto) _then;

/// Create a copy of CodexAuthFileDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? tokens = freezed,}) {
  return _then(_CodexAuthFileDto(
tokens: freezed == tokens ? _self.tokens : tokens // ignore: cast_nullable_to_non_nullable
as CodexAuthFileTokensDto?,
  ));
}

/// Create a copy of CodexAuthFileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexAuthFileTokensDtoCopyWith<$Res>? get tokens {
    if (_self.tokens == null) {
    return null;
  }

  return $CodexAuthFileTokensDtoCopyWith<$Res>(_self.tokens!, (value) {
    return _then(_self.copyWith(tokens: value));
  });
}
}


/// @nodoc
mixin _$CodexAuthFileTokensDto {

@JsonKey(name: "id_token") String? get idToken;
/// Create a copy of CodexAuthFileTokensDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexAuthFileTokensDtoCopyWith<CodexAuthFileTokensDto> get copyWith => _$CodexAuthFileTokensDtoCopyWithImpl<CodexAuthFileTokensDto>(this as CodexAuthFileTokensDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexAuthFileTokensDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexAuthFileTokensDto&&(identical(other.idToken, _this.idToken) || other.idToken == _this.idToken));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexAuthFileTokensDto;
  return Object.hash(runtimeType,_this.idToken);
}



}

/// @nodoc
abstract mixin class $CodexAuthFileTokensDtoCopyWith<$Res>  {
  factory $CodexAuthFileTokensDtoCopyWith(CodexAuthFileTokensDto value, $Res Function(CodexAuthFileTokensDto) _then) = _$CodexAuthFileTokensDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "id_token") String? idToken
});




}
/// @nodoc
class _$CodexAuthFileTokensDtoCopyWithImpl<$Res>
    implements $CodexAuthFileTokensDtoCopyWith<$Res> {
  _$CodexAuthFileTokensDtoCopyWithImpl(this._self, this._then);

  final CodexAuthFileTokensDto _self;
  final $Res Function(CodexAuthFileTokensDto) _then;

/// Create a copy of CodexAuthFileTokensDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? idToken = freezed,}) {
  return _then(CodexAuthFileTokensDto(
idToken: freezed == idToken ? _self.idToken : idToken // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexAuthFileTokensDto implements CodexAuthFileTokensDto {
  const _CodexAuthFileTokensDto({@JsonKey(name: "id_token") required this.idToken});
  factory _CodexAuthFileTokensDto.fromJson(Map<String, dynamic> json) => _$CodexAuthFileTokensDtoFromJson(json);

@override@JsonKey(name: "id_token") final  String? idToken;

/// Create a copy of CodexAuthFileTokensDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexAuthFileTokensDtoCopyWith<_CodexAuthFileTokensDto> get copyWith => __$CodexAuthFileTokensDtoCopyWithImpl<_CodexAuthFileTokensDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexAuthFileTokensDto&&(identical(other.idToken, idToken) || other.idToken == idToken));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,idToken);
}



}

/// @nodoc
abstract mixin class _$CodexAuthFileTokensDtoCopyWith<$Res> implements $CodexAuthFileTokensDtoCopyWith<$Res> {
  factory _$CodexAuthFileTokensDtoCopyWith(_CodexAuthFileTokensDto value, $Res Function(_CodexAuthFileTokensDto) _then) = __$CodexAuthFileTokensDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "id_token") String? idToken
});




}
/// @nodoc
class __$CodexAuthFileTokensDtoCopyWithImpl<$Res>
    implements _$CodexAuthFileTokensDtoCopyWith<$Res> {
  __$CodexAuthFileTokensDtoCopyWithImpl(this._self, this._then);

  final _CodexAuthFileTokensDto _self;
  final $Res Function(_CodexAuthFileTokensDto) _then;

/// Create a copy of CodexAuthFileTokensDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? idToken = freezed,}) {
  return _then(_CodexAuthFileTokensDto(
idToken: freezed == idToken ? _self.idToken : idToken // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$CodexIdTokenClaimsDto {

 String? get email;
/// Create a copy of CodexIdTokenClaimsDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexIdTokenClaimsDtoCopyWith<CodexIdTokenClaimsDto> get copyWith => _$CodexIdTokenClaimsDtoCopyWithImpl<CodexIdTokenClaimsDto>(this as CodexIdTokenClaimsDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexIdTokenClaimsDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexIdTokenClaimsDto&&(identical(other.email, _this.email) || other.email == _this.email));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexIdTokenClaimsDto;
  return Object.hash(runtimeType,_this.email);
}

@override
String toString() {
  final _this = this as CodexIdTokenClaimsDto;
  return 'CodexIdTokenClaimsDto(email: ${_this.email})';
}


}

/// @nodoc
abstract mixin class $CodexIdTokenClaimsDtoCopyWith<$Res>  {
  factory $CodexIdTokenClaimsDtoCopyWith(CodexIdTokenClaimsDto value, $Res Function(CodexIdTokenClaimsDto) _then) = _$CodexIdTokenClaimsDtoCopyWithImpl;
@useResult
$Res call({
 String? email
});




}
/// @nodoc
class _$CodexIdTokenClaimsDtoCopyWithImpl<$Res>
    implements $CodexIdTokenClaimsDtoCopyWith<$Res> {
  _$CodexIdTokenClaimsDtoCopyWithImpl(this._self, this._then);

  final CodexIdTokenClaimsDto _self;
  final $Res Function(CodexIdTokenClaimsDto) _then;

/// Create a copy of CodexIdTokenClaimsDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? email = freezed,}) {
  return _then(CodexIdTokenClaimsDto(
email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexIdTokenClaimsDto implements CodexIdTokenClaimsDto {
  const _CodexIdTokenClaimsDto({required this.email});
  factory _CodexIdTokenClaimsDto.fromJson(Map<String, dynamic> json) => _$CodexIdTokenClaimsDtoFromJson(json);

@override final  String? email;

/// Create a copy of CodexIdTokenClaimsDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexIdTokenClaimsDtoCopyWith<_CodexIdTokenClaimsDto> get copyWith => __$CodexIdTokenClaimsDtoCopyWithImpl<_CodexIdTokenClaimsDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexIdTokenClaimsDto&&(identical(other.email, email) || other.email == email));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,email);
}

@override
String toString() {
    return 'CodexIdTokenClaimsDto(email: $email)';
}


}

/// @nodoc
abstract mixin class _$CodexIdTokenClaimsDtoCopyWith<$Res> implements $CodexIdTokenClaimsDtoCopyWith<$Res> {
  factory _$CodexIdTokenClaimsDtoCopyWith(_CodexIdTokenClaimsDto value, $Res Function(_CodexIdTokenClaimsDto) _then) = __$CodexIdTokenClaimsDtoCopyWithImpl;
@override @useResult
$Res call({
 String? email
});




}
/// @nodoc
class __$CodexIdTokenClaimsDtoCopyWithImpl<$Res>
    implements _$CodexIdTokenClaimsDtoCopyWith<$Res> {
  __$CodexIdTokenClaimsDtoCopyWithImpl(this._self, this._then);

  final _CodexIdTokenClaimsDto _self;
  final $Res Function(_CodexIdTokenClaimsDto) _then;

/// Create a copy of CodexIdTokenClaimsDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? email = freezed,}) {
  return _then(_CodexIdTokenClaimsDto(
email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
