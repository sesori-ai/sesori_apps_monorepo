import "package:freezed_annotation/freezed_annotation.dart";

part "added_mcp_sign_in.freezed.dart";
part "added_mcp_sign_in.g.dart";

/// What an MCP server publishes about how to sign in to it (RFC 9728).
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class McpProtectedResource with _$McpProtectedResource {
  const factory({
    required String resource,
    @JsonKey(name: "authorization_servers") required List<String> authorizationServers,
    @JsonKey(name: "scopes_supported") required List<String>? scopesSupported,
  }) = _McpProtectedResource;

  factory fromJson(Map<String, dynamic> json) => _$McpProtectedResourceFromJson(json);
}

/// What a sign-in server publishes about itself (RFC 8414).
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class McpAuthorizationServer with _$McpAuthorizationServer {
  const factory({
    required String issuer,
    @JsonKey(name: "authorization_endpoint") required String authorizationEndpoint,
    @JsonKey(name: "token_endpoint") required String tokenEndpoint,

    /// Null when it registers no apps by itself.
    @JsonKey(name: "registration_endpoint") required String? registrationEndpoint,
    @JsonKey(name: "scopes_supported") required List<String>? scopesSupported,
    @JsonKey(name: "code_challenge_methods_supported") required List<String>? codeChallengeMethods,

    /// RFC 8414 reads a missing list as `client_secret_basic`.
    @JsonKey(name: "token_endpoint_auth_methods_supported")
    @Default(["client_secret_basic"])
    List<String> tokenAuthMethods,

    /// Whether the browser always returns with the issuer (RFC 9207).
    @JsonKey(name: "authorization_response_iss_parameter_supported") @Default(false) bool returnsIssuer,
  }) = _McpAuthorizationServer;

  factory fromJson(Map<String, dynamic> json) => _$McpAuthorizationServerFromJson(json);
}

/// How the bridge names itself to a sign-in server that asks for its secret.
enum McpClientAuthMethod() {
  /// It has no secret.
  @JsonValue("none")
  none,
  @JsonValue("client_secret_basic")
  clientSecretBasic,
  @JsonValue("client_secret_post")
  clientSecretPost;

  String get wireName => switch (this) {
    none => "none",
    clientSecretBasic => "client_secret_basic",
    clientSecretPost => "client_secret_post",
  };
}

/// Registers the bridge with a sign-in server (RFC 7591).
@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false)
sealed class McpClientRegistrationRequest with _$McpClientRegistrationRequest {
  const factory({
    @JsonKey(name: "client_name") required String clientName,
    @JsonKey(name: "redirect_uris") required List<String> redirectUris,
    @JsonKey(name: "grant_types") required List<String> grantTypes,
    @JsonKey(name: "response_types") required List<String> responseTypes,
    @JsonKey(name: "token_endpoint_auth_method") required McpClientAuthMethod tokenAuthMethod,
    @JsonKey(name: "application_type") required String applicationType,
  }) = _McpClientRegistrationRequest;
}

/// Its [toString] never shows the secret.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false, toStringOverride: false)
sealed class McpClientRegistration with _$McpClientRegistration {
  const factory({
    @JsonKey(name: "client_id") required String clientId,
    @JsonKey(name: "client_secret") required String? clientSecret,

    /// Null when the server keeps the method the bridge asked for.
    @JsonKey(name: "token_endpoint_auth_method") required McpClientAuthMethod? tokenAuthMethod,
  }) = _McpClientRegistration;

  factory fromJson(Map<String, dynamic> json) => _$McpClientRegistrationFromJson(json);
}

/// The answer to a request for tokens: tokens or an [error]. Its [toString]
/// never shows a token.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false, toStringOverride: false)
sealed class McpTokenAnswer with _$McpTokenAnswer {
  const factory({
    @JsonKey(name: "access_token") required String? accessToken,
    @JsonKey(name: "refresh_token") required String? refreshToken,

    /// In seconds; null when the server doesn't say.
    @JsonKey(name: "expires_in") required num? expiresIn,
    @JsonKey(unknownEnumValue: McpTokenError.other) required McpTokenError? error,
  }) = _McpTokenAnswer;

  factory fromJson(Map<String, dynamic> json) => _$McpTokenAnswerFromJson(json);
}

/// Why a sign-in server gave no tokens.
enum McpTokenError() {
  /// The code or renewal token is used, expired or withdrawn.
  @JsonValue("invalid_grant")
  invalidGrant,

  /// The server no longer knows the bridge's registration.
  @JsonValue("invalid_client")
  invalidClient,
  @JsonValue("unauthorized_client")
  unauthorizedClient,

  /// Anything else, which says nothing about the sign-in itself.
  other,
}
