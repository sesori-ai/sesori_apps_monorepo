// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'added_mcp_sign_in.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_McpProtectedResource _$McpProtectedResourceFromJson(Map json) => _McpProtectedResource(
  resource: json['resource'] as String,
  authorizationServers: (json['authorization_servers'] as List<dynamic>).map((e) => e as String).toList(),
  scopesSupported: (json['scopes_supported'] as List<dynamic>?)?.map((e) => e as String).toList(),
);

_McpAuthorizationServer _$McpAuthorizationServerFromJson(Map json) => _McpAuthorizationServer(
  issuer: json['issuer'] as String,
  authorizationEndpoint: json['authorization_endpoint'] as String,
  tokenEndpoint: json['token_endpoint'] as String,
  registrationEndpoint: json['registration_endpoint'] as String?,
  scopesSupported: (json['scopes_supported'] as List<dynamic>?)?.map((e) => e as String).toList(),
  codeChallengeMethods: (json['code_challenge_methods_supported'] as List<dynamic>?)?.map((e) => e as String).toList(),
  tokenAuthMethods:
      (json['token_endpoint_auth_methods_supported'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const ["client_secret_basic"],
  returnsIssuer: json['authorization_response_iss_parameter_supported'] as bool? ?? false,
);

Map<String, dynamic> _$McpClientRegistrationRequestToJson(
  _McpClientRegistrationRequest instance,
) => <String, dynamic>{
  'client_name': instance.clientName,
  'redirect_uris': instance.redirectUris,
  'grant_types': instance.grantTypes,
  'response_types': instance.responseTypes,
  'token_endpoint_auth_method': _$McpClientAuthMethodEnumMap[instance.tokenAuthMethod]!,
  'application_type': instance.applicationType,
};

const _$McpClientAuthMethodEnumMap = {
  McpClientAuthMethod.none: 'none',
  McpClientAuthMethod.clientSecretBasic: 'client_secret_basic',
  McpClientAuthMethod.clientSecretPost: 'client_secret_post',
};

_McpClientRegistration _$McpClientRegistrationFromJson(Map json) => _McpClientRegistration(
  clientId: json['client_id'] as String,
  clientSecret: json['client_secret'] as String?,
  tokenAuthMethod: $enumDecodeNullable(
    _$McpClientAuthMethodEnumMap,
    json['token_endpoint_auth_method'],
  ),
);

_McpTokenAnswer _$McpTokenAnswerFromJson(Map json) => _McpTokenAnswer(
  accessToken: json['access_token'] as String?,
  refreshToken: json['refresh_token'] as String?,
  expiresIn: json['expires_in'] as num?,
  error: $enumDecodeNullable(
    _$McpTokenErrorEnumMap,
    json['error'],
    unknownValue: McpTokenError.other,
  ),
);

const _$McpTokenErrorEnumMap = {
  McpTokenError.invalidGrant: 'invalid_grant',
  McpTokenError.invalidClient: 'invalid_client',
  McpTokenError.unauthorizedClient: 'unauthorized_client',
  McpTokenError.other: 'other',
};
