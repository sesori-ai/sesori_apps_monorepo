import "dart:convert";
import "dart:io" show IOException;
import "dart:math";

import "package:clock/clock.dart";
import "package:crypto/crypto.dart" show sha256;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/added_mcp_sign_in_api.dart";
import "../api/models/added_mcp_sign_in.dart";
import "../models/added_mcp_call.dart";
import "models/added_mcp_browser_sign_in.dart";
import "models/added_mcp_server.dart";

/// Signs in to added MCP servers in the browser, as the MCP specification of
/// 2025-11-25 describes: it finds the sign-in server, registers the bridge with
/// it, and gets tokens for the code the browser returns with.
///
/// A failure is an [AddedMcpSignInException] or an [AddedMcpException].
class AddedMcpSignInRepository({required final AddedMcpSignInApi _api, required final Clock _clock}) {
  static const String _clientName = "Sesori";

  /// Asks for a renewal token where the server lists it.
  static const String _offlineScope = "offline_access";
  static final Random _random = Random.secure();
  static final RegExp _token = RegExp(r"^[\x21-\x7e]+$");

  /// A century. What a server says beyond it, or below a second, says nothing.
  static const int _maxTokenSeconds = 100 * 365 * 24 * 60 * 60;

  /// Prepares a sign-in to the MCP server at [server] whose page returns to
  /// [returnAddress]. It registers anew each time, because a registration
  /// holds for one return address.
  Future<AddedMcpPreparedSignIn> prepare({required Uri server, required Uri returnAddress}) => _checked(
    work: () async {
      final challenge = await _api.challenge(server: server);
      final resource = await _protectedResource(server: server, named: challenge.resourceMetadata);
      final issuer =
          resource.authorizationServers.firstOrNull ?? (throw _failure(problem: AddedMcpSignInProblem.unavailable));
      final signInServer = await _authorizationServer(server: server, issuer: issuer);
      final pageAddress = _allowed(server: server, address: signInServer.authorizationEndpoint);
      final tokenAddress = _allowed(server: server, address: signInServer.tokenEndpoint);
      final registrationEndpoint = signInServer.registrationEndpoint;
      if (registrationEndpoint == null || !(signInServer.codeChallengeMethods ?? const []).contains("S256")) {
        throw _failure(problem: AddedMcpSignInProblem.unavailable);
      }
      final authMethod =
          const [
            McpClientAuthMethod.none,
            McpClientAuthMethod.clientSecretPost,
            McpClientAuthMethod.clientSecretBasic,
          ].where((method) => signInServer.tokenAuthMethods.contains(method.wireName)).firstOrNull ??
          (throw _failure(problem: AddedMcpSignInProblem.unavailable));
      final registered = await _api.register(
        server: server,
        url: _allowed(server: server, address: registrationEndpoint),
        request: McpClientRegistrationRequest(
          clientName: _clientName,
          redirectUris: ["$returnAddress"],
          grantTypes: const ["authorization_code", "refresh_token"],
          responseTypes: const ["code"],
          tokenAuthMethod: authMethod,
          applicationType: "native",
        ),
      );
      final state = _randomText();
      final verifier = _randomText();
      final scopes = {
        ...challenge.scope?.split(" ") ?? resource.scopesSupported ?? const <String>[],
        if ((signInServer.scopesSupported ?? const []).contains(_offlineScope)) _offlineScope,
      }..remove("");
      return AddedMcpPreparedSignIn(
        page: pageAddress.replace(
          queryParameters: {
            ...pageAddress.queryParametersAll,
            "response_type": "code",
            "client_id": registered.clientId,
            "redirect_uri": "$returnAddress",
            "code_challenge": _base64(bytes: sha256.convert(ascii.encode(verifier)).bytes),
            "code_challenge_method": "S256",
            "state": state,
            "resource": resource.resource,
            if (scopes.isNotEmpty) "scope": scopes.join(" "),
          },
        ),
        returnAddress: returnAddress,
        state: state,
        issuer: issuer,
        returnsIssuer: signInServer.returnsIssuer,
        verifier: verifier,
        registration: AddedMcpRegistration(
          tokenAddress: tokenAddress,
          clientId: registered.clientId,
          authMethod: registered.tokenAuthMethod ?? authMethod,
          resource: resource.resource,
        ),
        clientSecret: registered.clientSecret,
      );
    },
  );

  /// The sign-in to the MCP server at [server] that the page's return with
  /// [code] completes.
  Future<AddedMcpNewBrowserSignIn> complete({
    required Uri server,
    required AddedMcpPreparedSignIn prepared,
    required String code,
  }) => _checked(
    work: () async {
      final AddedMcpPreparedSignIn(:registration, :clientSecret) = prepared;
      final answer = await _requestTokens(
        server: server,
        registration: registration,
        clientSecret: clientSecret,
        fields: {
          "grant_type": "authorization_code",
          "code": code,
          "redirect_uri": "${prepared.returnAddress}",
          "code_verifier": prepared.verifier,
        },
      );
      return AddedMcpNewBrowserSignIn(
        registration: registration,
        clientSecret: clientSecret,
        tokens:
            _tokensOf(answer: answer, askedAt: _clock.now()) ??
            (throw _failure(problem: AddedMcpSignInProblem.refused)),
      );
    },
  );

  /// Renews the sign-in to the MCP server at [server]. Null when its sign-in
  /// server says that it has ended. Any other failure says nothing about the
  /// sign-in, so it is an [AddedMcpException] of an unreachable server.
  Future<AddedMcpTokens?> renew({
    required Uri server,
    required AddedMcpRegistration registration,
    required String? clientSecret,
    required String renewalToken,
  }) async {
    final askedAt = _clock.now();
    try {
      final answer = await _requestTokens(
        server: server,
        registration: registration,
        clientSecret: clientSecret,
        fields: {"grant_type": "refresh_token", "refresh_token": renewalToken},
      );
      switch (answer.error) {
        case McpTokenError.invalidGrant || McpTokenError.invalidClient || McpTokenError.unauthorizedClient:
          Log.i("The sign-in to an added MCP server has ended: ${answer.error?.name}");
          return null;
        case McpTokenError.other:
          throw _unreachable(cause: null);
        case null:
          return _tokensOf(answer: answer, askedAt: askedAt);
      }
    } on AddedMcpException catch (error, stackTrace) {
      Log.w("Renewing the sign-in to an added MCP server failed: ${error.problem}");
      Error.throwWithStackTrace(_unreachable(cause: error.cause), stackTrace);
    } on AddedMcpSignInAddressException catch (_, stackTrace) {
      Log.w("Renewing the sign-in to an added MCP server failed: its address isn't public");
      Error.throwWithStackTrace(_unreachable(cause: null), stackTrace);
    }
  }

  static AddedMcpException _unreachable({required IOException? cause}) => AddedMcpException(
    problem: const AddedMcpConnectionProblem(kind: AddedMcpProblemKind.unreachable),
    callSent: false,
    cause: cause,
  );

  Future<McpTokenAnswer> _requestTokens({
    required Uri server,
    required AddedMcpRegistration registration,
    required String? clientSecret,
    required Map<String, String> fields,
  }) {
    final AddedMcpRegistration(:clientId, :authMethod) = registration;
    return _api.requestTokens(
      server: server,
      url: registration.tokenAddress,
      fields: {
        ...fields,
        "resource": registration.resource,
        // With Basic, the header names the client; both would be two ways.
        if (authMethod != McpClientAuthMethod.clientSecretBasic) "client_id": clientId,
        if (authMethod == McpClientAuthMethod.clientSecretPost) "client_secret": ?clientSecret,
      },
      authorization: switch (authMethod) {
        McpClientAuthMethod.clientSecretBasic =>
          "Basic ${base64Encode(utf8.encode("${Uri.encodeQueryComponent(clientId)}:${Uri.encodeQueryComponent(clientSecret ?? "")}"))}",
        McpClientAuthMethod.none || McpClientAuthMethod.clientSecretPost => null,
      },
    );
  }

  /// Null when [answer] holds an error instead.
  static AddedMcpTokens? _tokensOf({required McpTokenAnswer answer, required DateTime askedAt}) {
    final McpTokenAnswer(:accessToken, :refreshToken, :expiresIn, :error) = answer;
    if (error != null) {
      Log.w("A sign-in server gave no tokens: ${error.name}");
      return null;
    }
    // It has to fit in a header.
    if (accessToken == null || !_token.hasMatch(accessToken)) {
      throw const AddedMcpException(
        problem: AddedMcpConnectionProblem(kind: AddedMcpProblemKind.invalidAnswer),
        callSent: false,
        cause: null,
      );
    }
    return AddedMcpTokens(
      access: accessToken,
      renewal: refreshToken,
      expiresAt: switch (expiresIn) {
        final seconds? when seconds >= 1 && seconds <= _maxTokenSeconds => askedAt.add(
          Duration(seconds: seconds.toInt()),
        ),
        _ => null,
      },
    );
  }

  /// What the server at [server] publishes at the address it [named], else at
  /// the well-known ones.
  Future<McpProtectedResource> _protectedResource({required Uri server, required Uri? named}) async {
    const wellKnown = "/.well-known/oauth-protected-resource";
    final candidates = [
      if (named != null)
        named
      else ...{
        Uri.parse("${server.origin}$wellKnown${_withoutEndSlash(text: server.path)}"),
        Uri.parse("${server.origin}$wellKnown"),
      },
    ];
    for (final url in candidates) {
      final found = await _api.protectedResource(
        server: server,
        url: _allowed(server: server, address: "$url"),
      );
      if (found == null) continue;
      if (_isResourceOf(resource: found.resource, server: server)) return found;
      Log.w("An added MCP server's sign-in description is for another address");
    }
    throw _failure(problem: AddedMcpSignInProblem.unavailable);
  }

  /// Whether [resource] is [server] or one it lies under, so that its tokens
  /// are meant for that server.
  static bool _isResourceOf({required String resource, required Uri server}) {
    final uri = Uri.tryParse(resource);
    if (uri == null || !(uri.isScheme("https") || uri.isScheme("http")) || uri.host.isEmpty) return false;
    final path = _withoutEndSlash(text: uri.path);
    return uri.origin == server.origin && (server.path == path || server.path.startsWith("$path/") || path.isEmpty);
  }

  Future<McpAuthorizationServer> _authorizationServer({required Uri server, required String issuer}) async {
    final address = _allowed(server: server, address: issuer);
    final path = _withoutEndSlash(text: address.path);
    for (final candidate in {
      "/.well-known/oauth-authorization-server$path",
      "/.well-known/openid-configuration$path",
      "$path/.well-known/openid-configuration",
    }) {
      final found = await _api.authorizationServer(
        server: server,
        url: address.replace(path: candidate),
      );
      if (found == null) continue;
      // Else one server could pass itself off as another.
      if (isSameIssuer(a: found.issuer, b: issuer)) return found;
      Log.w("The sign-in server of an added MCP server names another issuer");
    }
    throw _failure(problem: AddedMcpSignInProblem.unavailable);
  }

  static Uri _allowed({required Uri server, required String address}) {
    final url = Uri.tryParse(address);
    if (url == null || !AddedMcpSignInApi.isAllowed(server: server, url: url)) {
      throw _failure(problem: AddedMcpSignInProblem.addressRefused);
    }
    return url;
  }

  static Future<T> _checked<T>({required Future<T> Function() work}) async {
    try {
      return await work();
    } on AddedMcpSignInAddressException {
      throw _failure(problem: AddedMcpSignInProblem.addressRefused);
    }
  }

  /// Servers aren't consistent about a slash at the end of their issuer.
  static bool isSameIssuer({required String a, required String b}) =>
      _withoutEndSlash(text: a) == _withoutEndSlash(text: b);

  static String _withoutEndSlash({required String text}) =>
      text.endsWith("/") ? text.substring(0, text.length - 1) : text;

  /// 256 random bits, as both the state and the PKCE verifier need.
  static String _randomText() => _base64(bytes: [for (var i = 0; i < 32; i++) _random.nextInt(256)]);

  static String _base64({required List<int> bytes}) => base64UrlEncode(bytes).replaceAll("=", "");

  static AddedMcpSignInException _failure({required AddedMcpSignInProblem problem}) =>
      AddedMcpSignInException(problem: problem);
}
