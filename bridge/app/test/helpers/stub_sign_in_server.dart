import "dart:async";
import "dart:convert";
import "dart:io";

import "package:crypto/crypto.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "stub_mcp_server.dart";

/// An OAuth sign-in server of the test's own on a free port of 127.0.0.1, for
/// a [StubMcpServer] that [protects] it. It checks what a real one checks:
/// the return address, the one-time code, the PKCE verifier and the resource.
class StubSignInServer._({required final HttpServer _server}) {
  static Future<StubSignInServer> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final stub = StubSignInServer._(server: server);
    server.listen((HttpRequest request) => unawaited(stub._handle(request: request).onError((_, _) {})));
    return stub;
  }

  /// Replaces or, with null, drops fields of the published description.
  Map<String, Object?> metadata = {};

  /// Any other path answers with a web page.
  String descriptionPath = "/.well-known/oauth-authorization-server";

  /// Answers every token request with this when set.
  ({int status, String body})? tokenAnswer;

  /// What a client has to sign its token requests with; `none` needs nothing.
  String authMethod = "none";
  String get accessToken => "access-token-$_tokens";

  /// How many times it gave out tokens. Each renewal replaces both.
  int _tokens = 1;
  StubMcpServer? _protected;

  /// Whether a renewal answers without a new renewal token, so the old stays.
  bool keepsRenewalToken = false;
  final List<Map<String, Object?>> registrations = [];
  final List<Map<String, String>> tokenRequests = [];
  final List<String> paths = [];
  final Map<String, Uri> _codes = {};

  String get issuer => "http://127.0.0.1:${_server.port}";

  Future<void> stop() async {
    await _server.close(force: true);
  }

  /// Makes [mcp] take only this server's tokens and say so.
  void protects({required StubMcpServer mcp}) {
    _protected = mcp;
    final description = mcp.address.replace(path: "/.well-known/oauth-protected-resource/mcp");
    mcp
      ..key = "Bearer $accessToken"
      ..challenge = 'Bearer resource_metadata="$description", scope="read"'
      ..pages = {
        description.path: {
          "resource": "${mcp.address}",
          "authorization_servers": [issuer],
        },
      };
  }

  /// What the browser returns with once the user agreed on [page].
  Uri agree({required String page}) {
    final asked = Uri.parse(page);
    final code = "code-${_codes.length + 1}";
    _codes[code] = asked;
    return returnOf(page: page, parameters: {"code": code});
  }

  /// The return of [page] with [parameters], its state and this issuer.
  Uri returnOf({required String page, required Map<String, String> parameters}) {
    final asked = Uri.parse(page).queryParameters;
    return Uri.parse(asked["redirect_uri"] ?? "").replace(
      queryParameters: {"state": asked["state"] ?? "", "iss": issuer, ...parameters},
    );
  }

  Future<void> _handle({required HttpRequest request}) async {
    final body = await utf8.decodeStream(request);
    paths.add(request.uri.path);
    switch (request.uri.path) {
      case final path when path == descriptionPath:
        await _json(
          request: request,
          status: 200,
          body: {
            "issuer": issuer,
            "authorization_endpoint": "$issuer/authorize",
            "token_endpoint": "$issuer/token",
            "registration_endpoint": "$issuer/register",
            "code_challenge_methods_supported": ["S256"],
            "token_endpoint_auth_methods_supported": [authMethod],
            "scopes_supported": ["read", "offline_access"],
            "authorization_response_iss_parameter_supported": true,
            ...metadata,
          }..removeWhere((_, value) => value == null),
        );
      case "/register":
        registrations.add(jsonDecodeMap(body));
        await _json(
          request: request,
          status: 201,
          body: {
            "client_id": "client-${registrations.length}",
            if (authMethod != "none") "client_secret": "client-secret",
            "token_endpoint_auth_method": authMethod,
          },
        );
      case "/token":
        final fields = Uri.splitQueryString(body);
        tokenRequests.add(fields);
        if (tokenAnswer case final answer?) {
          request.response.statusCode = answer.status;
          request.response.write(answer.body);
          await request.response.close();
          return;
        }
        if (fields["grant_type"] == "refresh_token") {
          final isCurrent = fields["refresh_token"] == "renewal-token-${keepsRenewalToken ? 1 : _tokens}";
          if (!isCurrent) return await _json(request: request, status: 400, body: {"error": "invalid_grant"});
          _tokens++;
          _protected?.key = "Bearer $accessToken";
          return await _json(
            request: request,
            status: 200,
            body: {
              "access_token": accessToken,
              if (!keepsRenewalToken) "refresh_token": "renewal-token-$_tokens",
              "expires_in": 3600,
            },
          );
        }
        final asked = _codes.remove(fields["code"])?.queryParameters;
        final challenge = base64UrlEncode(sha256.convert(ascii.encode(fields["code_verifier"] ?? "")).bytes);
        final isSigned = switch (authMethod) {
          "client_secret_basic" =>
            request.headers.value("authorization") ==
                "Basic ${base64Encode(utf8.encode("${asked?["client_id"]}:client-secret"))}",
          "client_secret_post" => fields["client_secret"] == "client-secret",
          _ => true,
        };
        if (asked == null ||
            !isSigned ||
            asked["code_challenge"] != challenge.replaceAll("=", "") ||
            asked["redirect_uri"] != fields["redirect_uri"] ||
            asked["resource"] != fields["resource"]) {
          return await _json(request: request, status: 400, body: {"error": "invalid_grant"});
        }
        await _json(
          request: request,
          status: 200,
          body: {
            "access_token": accessToken,
            "token_type": "Bearer",
            "refresh_token": "renewal-token-$_tokens",
            "expires_in": 3600,
          },
        );
      default:
        request.response.write("<html></html>");
        await request.response.close();
    }
  }

  static Future<void> _json({
    required HttpRequest request,
    required int status,
    required Map<String, Object?> body,
  }) async {
    request.response.statusCode = status;
    request.response.headers.contentType = ContentType.json;
    request.response.write(jsonEncode(body));
    await request.response.close();
  }
}
