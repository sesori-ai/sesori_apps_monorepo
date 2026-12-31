// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account_deletion.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AccountDeletionBrowserResponse {

 String get authUrl;/// Seconds.
 int get expiresIn;
/// Create a copy of AccountDeletionBrowserResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountDeletionBrowserResponseCopyWith<AccountDeletionBrowserResponse> get copyWith => _$AccountDeletionBrowserResponseCopyWithImpl<AccountDeletionBrowserResponse>(this as AccountDeletionBrowserResponse, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AccountDeletionBrowserResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeletionBrowserResponse&&(identical(other.authUrl, _this.authUrl) || other.authUrl == _this.authUrl)&&(identical(other.expiresIn, _this.expiresIn) || other.expiresIn == _this.expiresIn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AccountDeletionBrowserResponse;
  return Object.hash(runtimeType,_this.authUrl,_this.expiresIn);
}

@override
String toString() {
  final _this = this as AccountDeletionBrowserResponse;
  return 'AccountDeletionBrowserResponse(authUrl: ${_this.authUrl}, expiresIn: ${_this.expiresIn})';
}


}

/// @nodoc
abstract mixin class $AccountDeletionBrowserResponseCopyWith<$Res>  {
  factory $AccountDeletionBrowserResponseCopyWith(AccountDeletionBrowserResponse value, $Res Function(AccountDeletionBrowserResponse) _then) = _$AccountDeletionBrowserResponseCopyWithImpl;
@useResult
$Res call({
 String authUrl, int expiresIn
});




}
/// @nodoc
class _$AccountDeletionBrowserResponseCopyWithImpl<$Res>
    implements $AccountDeletionBrowserResponseCopyWith<$Res> {
  _$AccountDeletionBrowserResponseCopyWithImpl(this._self, this._then);

  final AccountDeletionBrowserResponse _self;
  final $Res Function(AccountDeletionBrowserResponse) _then;

/// Create a copy of AccountDeletionBrowserResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? authUrl = null,Object? expiresIn = null,}) {
  return _then(AccountDeletionBrowserResponse(
authUrl: null == authUrl ? _self.authUrl : authUrl // ignore: cast_nullable_to_non_nullable
as String,expiresIn: null == expiresIn ? _self.expiresIn : expiresIn // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _AccountDeletionBrowserResponse implements AccountDeletionBrowserResponse {
  const _AccountDeletionBrowserResponse({required this.authUrl, required this.expiresIn});
  factory _AccountDeletionBrowserResponse.fromJson(Map<String, dynamic> json) => _$AccountDeletionBrowserResponseFromJson(json);

@override final  String authUrl;
/// Seconds.
@override final  int expiresIn;

/// Create a copy of AccountDeletionBrowserResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountDeletionBrowserResponseCopyWith<_AccountDeletionBrowserResponse> get copyWith => __$AccountDeletionBrowserResponseCopyWithImpl<_AccountDeletionBrowserResponse>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountDeletionBrowserResponse&&(identical(other.authUrl, authUrl) || other.authUrl == authUrl)&&(identical(other.expiresIn, expiresIn) || other.expiresIn == expiresIn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,authUrl,expiresIn);
}

@override
String toString() {
    return 'AccountDeletionBrowserResponse(authUrl: $authUrl, expiresIn: $expiresIn)';
}


}

/// @nodoc
abstract mixin class _$AccountDeletionBrowserResponseCopyWith<$Res> implements $AccountDeletionBrowserResponseCopyWith<$Res> {
  factory _$AccountDeletionBrowserResponseCopyWith(_AccountDeletionBrowserResponse value, $Res Function(_AccountDeletionBrowserResponse) _then) = __$AccountDeletionBrowserResponseCopyWithImpl;
@override @useResult
$Res call({
 String authUrl, int expiresIn
});




}
/// @nodoc
class __$AccountDeletionBrowserResponseCopyWithImpl<$Res>
    implements _$AccountDeletionBrowserResponseCopyWith<$Res> {
  __$AccountDeletionBrowserResponseCopyWithImpl(this._self, this._then);

  final _AccountDeletionBrowserResponse _self;
  final $Res Function(_AccountDeletionBrowserResponse) _then;

/// Create a copy of AccountDeletionBrowserResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? authUrl = null,Object? expiresIn = null,}) {
  return _then(_AccountDeletionBrowserResponse(
authUrl: null == authUrl ? _self.authUrl : authUrl // ignore: cast_nullable_to_non_nullable
as String,expiresIn: null == expiresIn ? _self.expiresIn : expiresIn // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

AccountDeletionBrowserStatus _$AccountDeletionBrowserStatusFromJson(
  Map<String, dynamic> json
) {
        switch (json['status']) {
                  case 'pending':
          return AccountDeletionBrowserPending.fromJson(
            json
          );
                case 'complete':
          return AccountDeletionBrowserComplete.fromJson(
            json
          );
                case 'different_account':
          return AccountDeletionBrowserDifferentAccount.fromJson(
            json
          );
                case 'denied':
          return AccountDeletionBrowserDenied.fromJson(
            json
          );
                case 'expired':
          return AccountDeletionBrowserExpired.fromJson(
            json
          );
                case 'error':
          return AccountDeletionBrowserError.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'status',
  'AccountDeletionBrowserStatus',
  'Invalid union type "${json['status']}"!'
);
        }
      
}

/// @nodoc
mixin _$AccountDeletionBrowserStatus {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeletionBrowserStatus);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AccountDeletionBrowserStatus()';
}


}

/// @nodoc
class $AccountDeletionBrowserStatusCopyWith<$Res>  {
$AccountDeletionBrowserStatusCopyWith(AccountDeletionBrowserStatus _, $Res Function(AccountDeletionBrowserStatus) __);
}



/// @nodoc
@JsonSerializable(createToJson: false)

class AccountDeletionBrowserPending implements AccountDeletionBrowserStatus {
  const AccountDeletionBrowserPending({ String? $type}): $type = $type ?? 'pending';
  factory AccountDeletionBrowserPending.fromJson(Map<String, dynamic> json) => _$AccountDeletionBrowserPendingFromJson(json);



@JsonKey(name: 'status')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeletionBrowserPending);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AccountDeletionBrowserStatus.pending()';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class AccountDeletionBrowserComplete implements AccountDeletionBrowserStatus {
  const AccountDeletionBrowserComplete({required this.deletionPass,  String? $type}): $type = $type ?? 'complete';
  factory AccountDeletionBrowserComplete.fromJson(Map<String, dynamic> json) => _$AccountDeletionBrowserCompleteFromJson(json);

 final  String deletionPass;

@JsonKey(name: 'status')
final String $type;


/// Create a copy of AccountDeletionBrowserStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountDeletionBrowserCompleteCopyWith<AccountDeletionBrowserComplete> get copyWith => _$AccountDeletionBrowserCompleteCopyWithImpl<AccountDeletionBrowserComplete>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeletionBrowserComplete&&(identical(other.deletionPass, deletionPass) || other.deletionPass == deletionPass));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,deletionPass);
}

@override
String toString() {
    return 'AccountDeletionBrowserStatus.complete(deletionPass: $deletionPass)';
}


}

/// @nodoc
abstract mixin class $AccountDeletionBrowserCompleteCopyWith<$Res> implements $AccountDeletionBrowserStatusCopyWith<$Res> {
  factory $AccountDeletionBrowserCompleteCopyWith(AccountDeletionBrowserComplete value, $Res Function(AccountDeletionBrowserComplete) _then) = _$AccountDeletionBrowserCompleteCopyWithImpl;
@useResult
$Res call({
 String deletionPass
});




}
/// @nodoc
class _$AccountDeletionBrowserCompleteCopyWithImpl<$Res>
    implements $AccountDeletionBrowserCompleteCopyWith<$Res> {
  _$AccountDeletionBrowserCompleteCopyWithImpl(this._self, this._then);

  final AccountDeletionBrowserComplete _self;
  final $Res Function(AccountDeletionBrowserComplete) _then;

/// Create a copy of AccountDeletionBrowserStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? deletionPass = null,}) {
  return _then(AccountDeletionBrowserComplete(
deletionPass: null == deletionPass ? _self.deletionPass : deletionPass // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class AccountDeletionBrowserDifferentAccount implements AccountDeletionBrowserStatus {
  const AccountDeletionBrowserDifferentAccount({ String? $type}): $type = $type ?? 'different_account';
  factory AccountDeletionBrowserDifferentAccount.fromJson(Map<String, dynamic> json) => _$AccountDeletionBrowserDifferentAccountFromJson(json);



@JsonKey(name: 'status')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeletionBrowserDifferentAccount);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AccountDeletionBrowserStatus.differentAccount()';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class AccountDeletionBrowserDenied implements AccountDeletionBrowserStatus {
  const AccountDeletionBrowserDenied({ String? $type}): $type = $type ?? 'denied';
  factory AccountDeletionBrowserDenied.fromJson(Map<String, dynamic> json) => _$AccountDeletionBrowserDeniedFromJson(json);



@JsonKey(name: 'status')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeletionBrowserDenied);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AccountDeletionBrowserStatus.denied()';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class AccountDeletionBrowserExpired implements AccountDeletionBrowserStatus {
  const AccountDeletionBrowserExpired({ String? $type}): $type = $type ?? 'expired';
  factory AccountDeletionBrowserExpired.fromJson(Map<String, dynamic> json) => _$AccountDeletionBrowserExpiredFromJson(json);



@JsonKey(name: 'status')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeletionBrowserExpired);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AccountDeletionBrowserStatus.expired()';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class AccountDeletionBrowserError implements AccountDeletionBrowserStatus {
  const AccountDeletionBrowserError({ String? $type}): $type = $type ?? 'error';
  factory AccountDeletionBrowserError.fromJson(Map<String, dynamic> json) => _$AccountDeletionBrowserErrorFromJson(json);



@JsonKey(name: 'status')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeletionBrowserError);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AccountDeletionBrowserStatus.error()';
}


}




/// @nodoc
mixin _$AccountDeletionAppleRequest {

 String get idToken; String get nonce;/// Lets the server remove Sesori's access at Apple. The sheet may give none.
@JsonKey(includeIfNull: false) String? get authorizationCode;
/// Create a copy of AccountDeletionAppleRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountDeletionAppleRequestCopyWith<AccountDeletionAppleRequest> get copyWith => _$AccountDeletionAppleRequestCopyWithImpl<AccountDeletionAppleRequest>(this as AccountDeletionAppleRequest, _$identity);

  /// Serializes this AccountDeletionAppleRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AccountDeletionAppleRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeletionAppleRequest&&(identical(other.idToken, _this.idToken) || other.idToken == _this.idToken)&&(identical(other.nonce, _this.nonce) || other.nonce == _this.nonce)&&(identical(other.authorizationCode, _this.authorizationCode) || other.authorizationCode == _this.authorizationCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AccountDeletionAppleRequest;
  return Object.hash(runtimeType,_this.idToken,_this.nonce,_this.authorizationCode);
}

@override
String toString() {
  final _this = this as AccountDeletionAppleRequest;
  return 'AccountDeletionAppleRequest(idToken: ${_this.idToken}, nonce: ${_this.nonce}, authorizationCode: ${_this.authorizationCode})';
}


}

/// @nodoc
abstract mixin class $AccountDeletionAppleRequestCopyWith<$Res>  {
  factory $AccountDeletionAppleRequestCopyWith(AccountDeletionAppleRequest value, $Res Function(AccountDeletionAppleRequest) _then) = _$AccountDeletionAppleRequestCopyWithImpl;
@useResult
$Res call({
 String idToken, String nonce,@JsonKey(includeIfNull: false) String? authorizationCode
});




}
/// @nodoc
class _$AccountDeletionAppleRequestCopyWithImpl<$Res>
    implements $AccountDeletionAppleRequestCopyWith<$Res> {
  _$AccountDeletionAppleRequestCopyWithImpl(this._self, this._then);

  final AccountDeletionAppleRequest _self;
  final $Res Function(AccountDeletionAppleRequest) _then;

/// Create a copy of AccountDeletionAppleRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? idToken = null,Object? nonce = null,Object? authorizationCode = freezed,}) {
  return _then(AccountDeletionAppleRequest(
idToken: null == idToken ? _self.idToken : idToken // ignore: cast_nullable_to_non_nullable
as String,nonce: null == nonce ? _self.nonce : nonce // ignore: cast_nullable_to_non_nullable
as String,authorizationCode: freezed == authorizationCode ? _self.authorizationCode : authorizationCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createFactory: false)

class _AccountDeletionAppleRequest implements AccountDeletionAppleRequest {
  const _AccountDeletionAppleRequest({required this.idToken, required this.nonce, @JsonKey(includeIfNull: false) required this.authorizationCode});
  

@override final  String idToken;
@override final  String nonce;
/// Lets the server remove Sesori's access at Apple. The sheet may give none.
@override@JsonKey(includeIfNull: false) final  String? authorizationCode;

/// Create a copy of AccountDeletionAppleRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountDeletionAppleRequestCopyWith<_AccountDeletionAppleRequest> get copyWith => __$AccountDeletionAppleRequestCopyWithImpl<_AccountDeletionAppleRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AccountDeletionAppleRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountDeletionAppleRequest&&(identical(other.idToken, idToken) || other.idToken == idToken)&&(identical(other.nonce, nonce) || other.nonce == nonce)&&(identical(other.authorizationCode, authorizationCode) || other.authorizationCode == authorizationCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,idToken,nonce,authorizationCode);
}

@override
String toString() {
    return 'AccountDeletionAppleRequest(idToken: $idToken, nonce: $nonce, authorizationCode: $authorizationCode)';
}


}

/// @nodoc
abstract mixin class _$AccountDeletionAppleRequestCopyWith<$Res> implements $AccountDeletionAppleRequestCopyWith<$Res> {
  factory _$AccountDeletionAppleRequestCopyWith(_AccountDeletionAppleRequest value, $Res Function(_AccountDeletionAppleRequest) _then) = __$AccountDeletionAppleRequestCopyWithImpl;
@override @useResult
$Res call({
 String idToken, String nonce,@JsonKey(includeIfNull: false) String? authorizationCode
});




}
/// @nodoc
class __$AccountDeletionAppleRequestCopyWithImpl<$Res>
    implements _$AccountDeletionAppleRequestCopyWith<$Res> {
  __$AccountDeletionAppleRequestCopyWithImpl(this._self, this._then);

  final _AccountDeletionAppleRequest _self;
  final $Res Function(_AccountDeletionAppleRequest) _then;

/// Create a copy of AccountDeletionAppleRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? idToken = null,Object? nonce = null,Object? authorizationCode = freezed,}) {
  return _then(_AccountDeletionAppleRequest(
idToken: null == idToken ? _self.idToken : idToken // ignore: cast_nullable_to_non_nullable
as String,nonce: null == nonce ? _self.nonce : nonce // ignore: cast_nullable_to_non_nullable
as String,authorizationCode: freezed == authorizationCode ? _self.authorizationCode : authorizationCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$AccountDeletionPasswordRequest {

 String get password;
/// Create a copy of AccountDeletionPasswordRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountDeletionPasswordRequestCopyWith<AccountDeletionPasswordRequest> get copyWith => _$AccountDeletionPasswordRequestCopyWithImpl<AccountDeletionPasswordRequest>(this as AccountDeletionPasswordRequest, _$identity);

  /// Serializes this AccountDeletionPasswordRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AccountDeletionPasswordRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeletionPasswordRequest&&(identical(other.password, _this.password) || other.password == _this.password));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AccountDeletionPasswordRequest;
  return Object.hash(runtimeType,_this.password);
}

@override
String toString() {
  final _this = this as AccountDeletionPasswordRequest;
  return 'AccountDeletionPasswordRequest(password: ${_this.password})';
}


}

/// @nodoc
abstract mixin class $AccountDeletionPasswordRequestCopyWith<$Res>  {
  factory $AccountDeletionPasswordRequestCopyWith(AccountDeletionPasswordRequest value, $Res Function(AccountDeletionPasswordRequest) _then) = _$AccountDeletionPasswordRequestCopyWithImpl;
@useResult
$Res call({
 String password
});




}
/// @nodoc
class _$AccountDeletionPasswordRequestCopyWithImpl<$Res>
    implements $AccountDeletionPasswordRequestCopyWith<$Res> {
  _$AccountDeletionPasswordRequestCopyWithImpl(this._self, this._then);

  final AccountDeletionPasswordRequest _self;
  final $Res Function(AccountDeletionPasswordRequest) _then;

/// Create a copy of AccountDeletionPasswordRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? password = null,}) {
  return _then(AccountDeletionPasswordRequest(
password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createFactory: false)

class _AccountDeletionPasswordRequest implements AccountDeletionPasswordRequest {
  const _AccountDeletionPasswordRequest({required this.password});
  

@override final  String password;

/// Create a copy of AccountDeletionPasswordRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountDeletionPasswordRequestCopyWith<_AccountDeletionPasswordRequest> get copyWith => __$AccountDeletionPasswordRequestCopyWithImpl<_AccountDeletionPasswordRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AccountDeletionPasswordRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountDeletionPasswordRequest&&(identical(other.password, password) || other.password == password));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,password);
}

@override
String toString() {
    return 'AccountDeletionPasswordRequest(password: $password)';
}


}

/// @nodoc
abstract mixin class _$AccountDeletionPasswordRequestCopyWith<$Res> implements $AccountDeletionPasswordRequestCopyWith<$Res> {
  factory _$AccountDeletionPasswordRequestCopyWith(_AccountDeletionPasswordRequest value, $Res Function(_AccountDeletionPasswordRequest) _then) = __$AccountDeletionPasswordRequestCopyWithImpl;
@override @useResult
$Res call({
 String password
});




}
/// @nodoc
class __$AccountDeletionPasswordRequestCopyWithImpl<$Res>
    implements _$AccountDeletionPasswordRequestCopyWith<$Res> {
  __$AccountDeletionPasswordRequestCopyWithImpl(this._self, this._then);

  final _AccountDeletionPasswordRequest _self;
  final $Res Function(_AccountDeletionPasswordRequest) _then;

/// Create a copy of AccountDeletionPasswordRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? password = null,}) {
  return _then(_AccountDeletionPasswordRequest(
password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$AccountDeletionPassResponse {

 String get deletionPass;
/// Create a copy of AccountDeletionPassResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountDeletionPassResponseCopyWith<AccountDeletionPassResponse> get copyWith => _$AccountDeletionPassResponseCopyWithImpl<AccountDeletionPassResponse>(this as AccountDeletionPassResponse, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AccountDeletionPassResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeletionPassResponse&&(identical(other.deletionPass, _this.deletionPass) || other.deletionPass == _this.deletionPass));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AccountDeletionPassResponse;
  return Object.hash(runtimeType,_this.deletionPass);
}

@override
String toString() {
  final _this = this as AccountDeletionPassResponse;
  return 'AccountDeletionPassResponse(deletionPass: ${_this.deletionPass})';
}


}

/// @nodoc
abstract mixin class $AccountDeletionPassResponseCopyWith<$Res>  {
  factory $AccountDeletionPassResponseCopyWith(AccountDeletionPassResponse value, $Res Function(AccountDeletionPassResponse) _then) = _$AccountDeletionPassResponseCopyWithImpl;
@useResult
$Res call({
 String deletionPass
});




}
/// @nodoc
class _$AccountDeletionPassResponseCopyWithImpl<$Res>
    implements $AccountDeletionPassResponseCopyWith<$Res> {
  _$AccountDeletionPassResponseCopyWithImpl(this._self, this._then);

  final AccountDeletionPassResponse _self;
  final $Res Function(AccountDeletionPassResponse) _then;

/// Create a copy of AccountDeletionPassResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? deletionPass = null,}) {
  return _then(AccountDeletionPassResponse(
deletionPass: null == deletionPass ? _self.deletionPass : deletionPass // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _AccountDeletionPassResponse implements AccountDeletionPassResponse {
  const _AccountDeletionPassResponse({required this.deletionPass});
  factory _AccountDeletionPassResponse.fromJson(Map<String, dynamic> json) => _$AccountDeletionPassResponseFromJson(json);

@override final  String deletionPass;

/// Create a copy of AccountDeletionPassResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountDeletionPassResponseCopyWith<_AccountDeletionPassResponse> get copyWith => __$AccountDeletionPassResponseCopyWithImpl<_AccountDeletionPassResponse>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountDeletionPassResponse&&(identical(other.deletionPass, deletionPass) || other.deletionPass == deletionPass));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,deletionPass);
}

@override
String toString() {
    return 'AccountDeletionPassResponse(deletionPass: $deletionPass)';
}


}

/// @nodoc
abstract mixin class _$AccountDeletionPassResponseCopyWith<$Res> implements $AccountDeletionPassResponseCopyWith<$Res> {
  factory _$AccountDeletionPassResponseCopyWith(_AccountDeletionPassResponse value, $Res Function(_AccountDeletionPassResponse) _then) = __$AccountDeletionPassResponseCopyWithImpl;
@override @useResult
$Res call({
 String deletionPass
});




}
/// @nodoc
class __$AccountDeletionPassResponseCopyWithImpl<$Res>
    implements _$AccountDeletionPassResponseCopyWith<$Res> {
  __$AccountDeletionPassResponseCopyWithImpl(this._self, this._then);

  final _AccountDeletionPassResponse _self;
  final $Res Function(_AccountDeletionPassResponse) _then;

/// Create a copy of AccountDeletionPassResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? deletionPass = null,}) {
  return _then(_AccountDeletionPassResponse(
deletionPass: null == deletionPass ? _self.deletionPass : deletionPass // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$DeleteAccountRequest {

 String get deletionPass;
/// Create a copy of DeleteAccountRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeleteAccountRequestCopyWith<DeleteAccountRequest> get copyWith => _$DeleteAccountRequestCopyWithImpl<DeleteAccountRequest>(this as DeleteAccountRequest, _$identity);

  /// Serializes this DeleteAccountRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DeleteAccountRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeleteAccountRequest&&(identical(other.deletionPass, _this.deletionPass) || other.deletionPass == _this.deletionPass));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DeleteAccountRequest;
  return Object.hash(runtimeType,_this.deletionPass);
}

@override
String toString() {
  final _this = this as DeleteAccountRequest;
  return 'DeleteAccountRequest(deletionPass: ${_this.deletionPass})';
}


}

/// @nodoc
abstract mixin class $DeleteAccountRequestCopyWith<$Res>  {
  factory $DeleteAccountRequestCopyWith(DeleteAccountRequest value, $Res Function(DeleteAccountRequest) _then) = _$DeleteAccountRequestCopyWithImpl;
@useResult
$Res call({
 String deletionPass
});




}
/// @nodoc
class _$DeleteAccountRequestCopyWithImpl<$Res>
    implements $DeleteAccountRequestCopyWith<$Res> {
  _$DeleteAccountRequestCopyWithImpl(this._self, this._then);

  final DeleteAccountRequest _self;
  final $Res Function(DeleteAccountRequest) _then;

/// Create a copy of DeleteAccountRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? deletionPass = null,}) {
  return _then(DeleteAccountRequest(
deletionPass: null == deletionPass ? _self.deletionPass : deletionPass // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createFactory: false)

class _DeleteAccountRequest implements DeleteAccountRequest {
  const _DeleteAccountRequest({required this.deletionPass});
  

@override final  String deletionPass;

/// Create a copy of DeleteAccountRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeleteAccountRequestCopyWith<_DeleteAccountRequest> get copyWith => __$DeleteAccountRequestCopyWithImpl<_DeleteAccountRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DeleteAccountRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeleteAccountRequest&&(identical(other.deletionPass, deletionPass) || other.deletionPass == deletionPass));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,deletionPass);
}

@override
String toString() {
    return 'DeleteAccountRequest(deletionPass: $deletionPass)';
}


}

/// @nodoc
abstract mixin class _$DeleteAccountRequestCopyWith<$Res> implements $DeleteAccountRequestCopyWith<$Res> {
  factory _$DeleteAccountRequestCopyWith(_DeleteAccountRequest value, $Res Function(_DeleteAccountRequest) _then) = __$DeleteAccountRequestCopyWithImpl;
@override @useResult
$Res call({
 String deletionPass
});




}
/// @nodoc
class __$DeleteAccountRequestCopyWithImpl<$Res>
    implements _$DeleteAccountRequestCopyWith<$Res> {
  __$DeleteAccountRequestCopyWithImpl(this._self, this._then);

  final _DeleteAccountRequest _self;
  final $Res Function(_DeleteAccountRequest) _then;

/// Create a copy of DeleteAccountRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? deletionPass = null,}) {
  return _then(_DeleteAccountRequest(
deletionPass: null == deletionPass ? _self.deletionPass : deletionPass // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$DeleteAccountResponse {

@JsonKey(unknownEnumValue: AppleAccess.unknown) AppleAccess get appleAccess;
/// Create a copy of DeleteAccountResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeleteAccountResponseCopyWith<DeleteAccountResponse> get copyWith => _$DeleteAccountResponseCopyWithImpl<DeleteAccountResponse>(this as DeleteAccountResponse, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DeleteAccountResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeleteAccountResponse&&(identical(other.appleAccess, _this.appleAccess) || other.appleAccess == _this.appleAccess));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DeleteAccountResponse;
  return Object.hash(runtimeType,_this.appleAccess);
}

@override
String toString() {
  final _this = this as DeleteAccountResponse;
  return 'DeleteAccountResponse(appleAccess: ${_this.appleAccess})';
}


}

/// @nodoc
abstract mixin class $DeleteAccountResponseCopyWith<$Res>  {
  factory $DeleteAccountResponseCopyWith(DeleteAccountResponse value, $Res Function(DeleteAccountResponse) _then) = _$DeleteAccountResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: AppleAccess.unknown) AppleAccess appleAccess
});




}
/// @nodoc
class _$DeleteAccountResponseCopyWithImpl<$Res>
    implements $DeleteAccountResponseCopyWith<$Res> {
  _$DeleteAccountResponseCopyWithImpl(this._self, this._then);

  final DeleteAccountResponse _self;
  final $Res Function(DeleteAccountResponse) _then;

/// Create a copy of DeleteAccountResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? appleAccess = null,}) {
  return _then(DeleteAccountResponse(
appleAccess: null == appleAccess ? _self.appleAccess : appleAccess // ignore: cast_nullable_to_non_nullable
as AppleAccess,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _DeleteAccountResponse implements DeleteAccountResponse {
  const _DeleteAccountResponse({@JsonKey(unknownEnumValue: AppleAccess.unknown) required this.appleAccess});
  factory _DeleteAccountResponse.fromJson(Map<String, dynamic> json) => _$DeleteAccountResponseFromJson(json);

@override@JsonKey(unknownEnumValue: AppleAccess.unknown) final  AppleAccess appleAccess;

/// Create a copy of DeleteAccountResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeleteAccountResponseCopyWith<_DeleteAccountResponse> get copyWith => __$DeleteAccountResponseCopyWithImpl<_DeleteAccountResponse>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeleteAccountResponse&&(identical(other.appleAccess, appleAccess) || other.appleAccess == appleAccess));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,appleAccess);
}

@override
String toString() {
    return 'DeleteAccountResponse(appleAccess: $appleAccess)';
}


}

/// @nodoc
abstract mixin class _$DeleteAccountResponseCopyWith<$Res> implements $DeleteAccountResponseCopyWith<$Res> {
  factory _$DeleteAccountResponseCopyWith(_DeleteAccountResponse value, $Res Function(_DeleteAccountResponse) _then) = __$DeleteAccountResponseCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: AppleAccess.unknown) AppleAccess appleAccess
});




}
/// @nodoc
class __$DeleteAccountResponseCopyWithImpl<$Res>
    implements _$DeleteAccountResponseCopyWith<$Res> {
  __$DeleteAccountResponseCopyWithImpl(this._self, this._then);

  final _DeleteAccountResponse _self;
  final $Res Function(_DeleteAccountResponse) _then;

/// Create a copy of DeleteAccountResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? appleAccess = null,}) {
  return _then(_DeleteAccountResponse(
appleAccess: null == appleAccess ? _self.appleAccess : appleAccess // ignore: cast_nullable_to_non_nullable
as AppleAccess,
  ));
}


}


/// @nodoc
mixin _$AccountDeletionErrorResponse {

@JsonKey(unknownEnumValue: AccountDeletionErrorCode.unknown) AccountDeletionErrorCode get error;
/// Create a copy of AccountDeletionErrorResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountDeletionErrorResponseCopyWith<AccountDeletionErrorResponse> get copyWith => _$AccountDeletionErrorResponseCopyWithImpl<AccountDeletionErrorResponse>(this as AccountDeletionErrorResponse, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AccountDeletionErrorResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeletionErrorResponse&&(identical(other.error, _this.error) || other.error == _this.error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AccountDeletionErrorResponse;
  return Object.hash(runtimeType,_this.error);
}

@override
String toString() {
  final _this = this as AccountDeletionErrorResponse;
  return 'AccountDeletionErrorResponse(error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $AccountDeletionErrorResponseCopyWith<$Res>  {
  factory $AccountDeletionErrorResponseCopyWith(AccountDeletionErrorResponse value, $Res Function(AccountDeletionErrorResponse) _then) = _$AccountDeletionErrorResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: AccountDeletionErrorCode.unknown) AccountDeletionErrorCode error
});




}
/// @nodoc
class _$AccountDeletionErrorResponseCopyWithImpl<$Res>
    implements $AccountDeletionErrorResponseCopyWith<$Res> {
  _$AccountDeletionErrorResponseCopyWithImpl(this._self, this._then);

  final AccountDeletionErrorResponse _self;
  final $Res Function(AccountDeletionErrorResponse) _then;

/// Create a copy of AccountDeletionErrorResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? error = null,}) {
  return _then(AccountDeletionErrorResponse(
error: null == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as AccountDeletionErrorCode,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _AccountDeletionErrorResponse implements AccountDeletionErrorResponse {
  const _AccountDeletionErrorResponse({@JsonKey(unknownEnumValue: AccountDeletionErrorCode.unknown) required this.error});
  factory _AccountDeletionErrorResponse.fromJson(Map<String, dynamic> json) => _$AccountDeletionErrorResponseFromJson(json);

@override@JsonKey(unknownEnumValue: AccountDeletionErrorCode.unknown) final  AccountDeletionErrorCode error;

/// Create a copy of AccountDeletionErrorResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountDeletionErrorResponseCopyWith<_AccountDeletionErrorResponse> get copyWith => __$AccountDeletionErrorResponseCopyWithImpl<_AccountDeletionErrorResponse>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountDeletionErrorResponse&&(identical(other.error, error) || other.error == error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,error);
}

@override
String toString() {
    return 'AccountDeletionErrorResponse(error: $error)';
}


}

/// @nodoc
abstract mixin class _$AccountDeletionErrorResponseCopyWith<$Res> implements $AccountDeletionErrorResponseCopyWith<$Res> {
  factory _$AccountDeletionErrorResponseCopyWith(_AccountDeletionErrorResponse value, $Res Function(_AccountDeletionErrorResponse) _then) = __$AccountDeletionErrorResponseCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: AccountDeletionErrorCode.unknown) AccountDeletionErrorCode error
});




}
/// @nodoc
class __$AccountDeletionErrorResponseCopyWithImpl<$Res>
    implements _$AccountDeletionErrorResponseCopyWith<$Res> {
  __$AccountDeletionErrorResponseCopyWithImpl(this._self, this._then);

  final _AccountDeletionErrorResponse _self;
  final $Res Function(_AccountDeletionErrorResponse) _then;

/// Create a copy of AccountDeletionErrorResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? error = null,}) {
  return _then(_AccountDeletionErrorResponse(
error: null == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as AccountDeletionErrorCode,
  ));
}


}

// dart format on
