// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'added_mcp_sign_in.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$McpProtectedResource {

 String get resource;@JsonKey(name: "authorization_servers") List<String> get authorizationServers;@JsonKey(name: "scopes_supported") List<String>? get scopesSupported;





@override
String toString() {
  final _this = this as McpProtectedResource;
  return 'McpProtectedResource(resource: ${_this.resource}, authorizationServers: ${_this.authorizationServers}, scopesSupported: ${_this.scopesSupported})';
}


}





/// @nodoc
@JsonSerializable(createToJson: false)

class _McpProtectedResource implements McpProtectedResource {
  const _McpProtectedResource({required this.resource, @JsonKey(name: "authorization_servers") required  List<String> authorizationServers, @JsonKey(name: "scopes_supported") required  List<String>? scopesSupported}): _authorizationServers = authorizationServers,_scopesSupported = scopesSupported;
  factory _McpProtectedResource.fromJson(Map<String, dynamic> json) => _$McpProtectedResourceFromJson(json);

@override final  String resource;
 final  List<String> _authorizationServers;
@override@JsonKey(name: "authorization_servers") List<String> get authorizationServers {
  if (_authorizationServers is EqualUnmodifiableListView) return _authorizationServers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_authorizationServers);
}

 final  List<String>? _scopesSupported;
@override@JsonKey(name: "scopes_supported") List<String>? get scopesSupported {
  final value = _scopesSupported;
  if (value == null) return null;
  if (_scopesSupported is EqualUnmodifiableListView) return _scopesSupported;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}







@override
String toString() {
    return 'McpProtectedResource(resource: $resource, authorizationServers: $authorizationServers, scopesSupported: $scopesSupported)';
}


}





/// @nodoc
mixin _$McpAuthorizationServer {

 String get issuer;@JsonKey(name: "authorization_endpoint") String get authorizationEndpoint;@JsonKey(name: "token_endpoint") String get tokenEndpoint;/// Null when it registers no apps by itself.
@JsonKey(name: "registration_endpoint") String? get registrationEndpoint;@JsonKey(name: "scopes_supported") List<String>? get scopesSupported;@JsonKey(name: "code_challenge_methods_supported") List<String>? get codeChallengeMethods;/// RFC 8414 reads a missing list as `client_secret_basic`.
@JsonKey(name: "token_endpoint_auth_methods_supported") List<String> get tokenAuthMethods;/// Whether the browser always returns with the issuer (RFC 9207).
@JsonKey(name: "authorization_response_iss_parameter_supported") bool get returnsIssuer;





@override
String toString() {
  final _this = this as McpAuthorizationServer;
  return 'McpAuthorizationServer(issuer: ${_this.issuer}, authorizationEndpoint: ${_this.authorizationEndpoint}, tokenEndpoint: ${_this.tokenEndpoint}, registrationEndpoint: ${_this.registrationEndpoint}, scopesSupported: ${_this.scopesSupported}, codeChallengeMethods: ${_this.codeChallengeMethods}, tokenAuthMethods: ${_this.tokenAuthMethods}, returnsIssuer: ${_this.returnsIssuer})';
}


}





/// @nodoc
@JsonSerializable(createToJson: false)

class _McpAuthorizationServer implements McpAuthorizationServer {
  const _McpAuthorizationServer({required this.issuer, @JsonKey(name: "authorization_endpoint") required this.authorizationEndpoint, @JsonKey(name: "token_endpoint") required this.tokenEndpoint, @JsonKey(name: "registration_endpoint") required this.registrationEndpoint, @JsonKey(name: "scopes_supported") required  List<String>? scopesSupported, @JsonKey(name: "code_challenge_methods_supported") required  List<String>? codeChallengeMethods, @JsonKey(name: "token_endpoint_auth_methods_supported")  List<String> tokenAuthMethods = const ["client_secret_basic"], @JsonKey(name: "authorization_response_iss_parameter_supported") this.returnsIssuer = false}): _scopesSupported = scopesSupported,_codeChallengeMethods = codeChallengeMethods,_tokenAuthMethods = tokenAuthMethods;
  factory _McpAuthorizationServer.fromJson(Map<String, dynamic> json) => _$McpAuthorizationServerFromJson(json);

@override final  String issuer;
@override@JsonKey(name: "authorization_endpoint") final  String authorizationEndpoint;
@override@JsonKey(name: "token_endpoint") final  String tokenEndpoint;
/// Null when it registers no apps by itself.
@override@JsonKey(name: "registration_endpoint") final  String? registrationEndpoint;
 final  List<String>? _scopesSupported;
@override@JsonKey(name: "scopes_supported") List<String>? get scopesSupported {
  final value = _scopesSupported;
  if (value == null) return null;
  if (_scopesSupported is EqualUnmodifiableListView) return _scopesSupported;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<String>? _codeChallengeMethods;
@override@JsonKey(name: "code_challenge_methods_supported") List<String>? get codeChallengeMethods {
  final value = _codeChallengeMethods;
  if (value == null) return null;
  if (_codeChallengeMethods is EqualUnmodifiableListView) return _codeChallengeMethods;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// RFC 8414 reads a missing list as `client_secret_basic`.
 final  List<String> _tokenAuthMethods;
/// RFC 8414 reads a missing list as `client_secret_basic`.
@override@JsonKey(name: "token_endpoint_auth_methods_supported") List<String> get tokenAuthMethods {
  if (_tokenAuthMethods is EqualUnmodifiableListView) return _tokenAuthMethods;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tokenAuthMethods);
}

/// Whether the browser always returns with the issuer (RFC 9207).
@override@JsonKey(name: "authorization_response_iss_parameter_supported") final  bool returnsIssuer;






@override
String toString() {
    return 'McpAuthorizationServer(issuer: $issuer, authorizationEndpoint: $authorizationEndpoint, tokenEndpoint: $tokenEndpoint, registrationEndpoint: $registrationEndpoint, scopesSupported: $scopesSupported, codeChallengeMethods: $codeChallengeMethods, tokenAuthMethods: $tokenAuthMethods, returnsIssuer: $returnsIssuer)';
}


}




/// @nodoc
mixin _$McpClientRegistrationRequest {

@JsonKey(name: "client_name") String get clientName;@JsonKey(name: "redirect_uris") List<String> get redirectUris;@JsonKey(name: "grant_types") List<String> get grantTypes;@JsonKey(name: "response_types") List<String> get responseTypes;@JsonKey(name: "token_endpoint_auth_method") McpClientAuthMethod get tokenAuthMethod;@JsonKey(name: "application_type") String get applicationType;

  /// Serializes this McpClientRegistrationRequest to a JSON map.
  Map<String, dynamic> toJson();




@override
String toString() {
  final _this = this as McpClientRegistrationRequest;
  return 'McpClientRegistrationRequest(clientName: ${_this.clientName}, redirectUris: ${_this.redirectUris}, grantTypes: ${_this.grantTypes}, responseTypes: ${_this.responseTypes}, tokenAuthMethod: ${_this.tokenAuthMethod}, applicationType: ${_this.applicationType})';
}


}





/// @nodoc
@JsonSerializable(createFactory: false)

class _McpClientRegistrationRequest implements McpClientRegistrationRequest {
  const _McpClientRegistrationRequest({@JsonKey(name: "client_name") required this.clientName, @JsonKey(name: "redirect_uris") required  List<String> redirectUris, @JsonKey(name: "grant_types") required  List<String> grantTypes, @JsonKey(name: "response_types") required  List<String> responseTypes, @JsonKey(name: "token_endpoint_auth_method") required this.tokenAuthMethod, @JsonKey(name: "application_type") required this.applicationType}): _redirectUris = redirectUris,_grantTypes = grantTypes,_responseTypes = responseTypes;
  

@override@JsonKey(name: "client_name") final  String clientName;
 final  List<String> _redirectUris;
@override@JsonKey(name: "redirect_uris") List<String> get redirectUris {
  if (_redirectUris is EqualUnmodifiableListView) return _redirectUris;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_redirectUris);
}

 final  List<String> _grantTypes;
@override@JsonKey(name: "grant_types") List<String> get grantTypes {
  if (_grantTypes is EqualUnmodifiableListView) return _grantTypes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_grantTypes);
}

 final  List<String> _responseTypes;
@override@JsonKey(name: "response_types") List<String> get responseTypes {
  if (_responseTypes is EqualUnmodifiableListView) return _responseTypes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_responseTypes);
}

@override@JsonKey(name: "token_endpoint_auth_method") final  McpClientAuthMethod tokenAuthMethod;
@override@JsonKey(name: "application_type") final  String applicationType;


@override
Map<String, dynamic> toJson() {
  return _$McpClientRegistrationRequestToJson(this, );
}



@override
String toString() {
    return 'McpClientRegistrationRequest(clientName: $clientName, redirectUris: $redirectUris, grantTypes: $grantTypes, responseTypes: $responseTypes, tokenAuthMethod: $tokenAuthMethod, applicationType: $applicationType)';
}


}





/// @nodoc
mixin _$McpClientRegistration {

@JsonKey(name: "client_id") String get clientId;@JsonKey(name: "client_secret") String? get clientSecret;/// Null when the server keeps the method the bridge asked for.
@JsonKey(name: "token_endpoint_auth_method") McpClientAuthMethod? get tokenAuthMethod;







}





/// @nodoc
@JsonSerializable(createToJson: false)

class _McpClientRegistration implements McpClientRegistration {
  const _McpClientRegistration({@JsonKey(name: "client_id") required this.clientId, @JsonKey(name: "client_secret") required this.clientSecret, @JsonKey(name: "token_endpoint_auth_method") required this.tokenAuthMethod});
  factory _McpClientRegistration.fromJson(Map<String, dynamic> json) => _$McpClientRegistrationFromJson(json);

@override@JsonKey(name: "client_id") final  String clientId;
@override@JsonKey(name: "client_secret") final  String? clientSecret;
/// Null when the server keeps the method the bridge asked for.
@override@JsonKey(name: "token_endpoint_auth_method") final  McpClientAuthMethod? tokenAuthMethod;








}





/// @nodoc
mixin _$McpTokenAnswer {

@JsonKey(name: "access_token") String? get accessToken;@JsonKey(name: "refresh_token") String? get refreshToken;/// In seconds; null when the server doesn't say.
@JsonKey(name: "expires_in") num? get expiresIn;@JsonKey(unknownEnumValue: McpTokenError.other) McpTokenError? get error;







}





/// @nodoc
@JsonSerializable(createToJson: false)

class _McpTokenAnswer implements McpTokenAnswer {
  const _McpTokenAnswer({@JsonKey(name: "access_token") required this.accessToken, @JsonKey(name: "refresh_token") required this.refreshToken, @JsonKey(name: "expires_in") required this.expiresIn, @JsonKey(unknownEnumValue: McpTokenError.other) required this.error});
  factory _McpTokenAnswer.fromJson(Map<String, dynamic> json) => _$McpTokenAnswerFromJson(json);

@override@JsonKey(name: "access_token") final  String? accessToken;
@override@JsonKey(name: "refresh_token") final  String? refreshToken;
/// In seconds; null when the server doesn't say.
@override@JsonKey(name: "expires_in") final  num? expiresIn;
@override@JsonKey(unknownEnumValue: McpTokenError.other) final  McpTokenError? error;








}




// dart format on
