import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:typed_data" show BytesBuilder;

import "package:mcp_dart/mcp_dart.dart" show OAuthBearerChallengeParameters;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../models/added_mcp_call.dart";
import "added_mcp_http_client.dart";
import "models/added_mcp_sign_in.dart";
import "public_internet_address.dart";

/// An address the sign-in may not use: not `https`, or not public.
final class const AddedMcpSignInAddressException() implements Exception {
  @override
  String toString() => "AddedMcpSignInAddressException";
}

/// The HTTP requests of signing in to an added MCP server, besides the server's
/// own connection. Every address but the server's own comes from outside, so
/// each request refuses redirects and compressed answers, limits size and time,
/// and connects only to a public address, unless the server itself is on this
/// computer or it is the server's own origin.
///
/// A failure is an [AddedMcpException] or [AddedMcpSignInAddressException].
/// Neither says an address, a code or a token; only [AddedMcpException.cause]
/// can.
class AddedMcpSignInApi({
  required final Duration _limit,
  required final Future<List<InternetAddress>> Function(String host) _lookup,
}) {
  /// Short, as a use that renews its token first still has to end in time.
  static const Duration defaultLimit = Duration(seconds: 8);
  static const int _maxAnswerBytes = 256 * 1024;

  /// Asks the MCP server at [server] without a sign-in. Returns where it says
  /// its [McpProtectedResource] is and which scope to ask for, each null when
  /// it doesn't say.
  Future<({Uri? resourceMetadata, String? scope})> challenge({required Uri server}) async {
    final answer = await _send(
      server: server,
      method: "POST",
      url: server,
      headers: const {"content-type": "application/json", "accept": "application/json, text/event-stream"},
      body: jsonEncode(const {
        "jsonrpc": "2.0",
        "id": 0,
        "method": "initialize",
        "params": {
          "protocolVersion": "2025-06-18",
          "capabilities": <String, Object?>{},
          "clientInfo": {"name": "sesori", "version": "1"},
        },
      }),
      readsBody: false,
    );
    final challenge = OAuthBearerChallengeParameters.fromHeader(answer.challenge);
    return (resourceMetadata: challenge?.resourceMetadata, scope: challenge?.scope);
  }

  /// Null when there is none at [url].
  Future<McpProtectedResource?> protectedResource({required Uri server, required Uri url}) =>
      _get(server: server, url: url, fromJson: McpProtectedResource.fromJson);

  /// Null when there is none at [url].
  Future<McpAuthorizationServer?> authorizationServer({required Uri server, required Uri url}) =>
      _get(server: server, url: url, fromJson: McpAuthorizationServer.fromJson);

  Future<McpClientRegistration> register({
    required Uri server,
    required Uri url,
    required McpClientRegistrationRequest request,
  }) async {
    final answer = await _send(
      server: server,
      method: "POST",
      url: url,
      headers: const {"content-type": "application/json", "accept": "application/json"},
      body: jsonEncode(request.toJson()),
      readsBody: true,
    );
    if (answer.status != HttpStatus.ok && answer.status != HttpStatus.created) throw _status(status: answer.status);
    return _decode<McpClientRegistration>(body: answer.body, fromJson: McpClientRegistration.fromJson);
  }

  /// Asks for tokens with the form [fields], signed with [authorization] if
  /// given. An answer that is neither tokens nor an OAuth error throws.
  Future<McpTokenAnswer> requestTokens({
    required Uri server,
    required Uri url,
    required Map<String, String> fields,
    required String? authorization,
  }) async {
    final answer = await _send(
      server: server,
      method: "POST",
      url: url,
      headers: {
        "content-type": "application/x-www-form-urlencoded",
        "accept": "application/json",
        "authorization": ?authorization,
      },
      body: Uri(queryParameters: fields).query,
      readsBody: true,
    );
    switch (answer.status) {
      case HttpStatus.ok || HttpStatus.badRequest || HttpStatus.unauthorized:
        return _decode<McpTokenAnswer>(body: answer.body, fromJson: McpTokenAnswer.fromJson);
      case final status:
        throw _status(status: status);
    }
  }

  /// Whether a sign-in to [server] may use [url], as far as its text tells.
  static bool isAllowed({required Uri server, required Uri url}) {
    if (url.host.isEmpty || url.userInfo.isNotEmpty || url.hasFragment) return false;
    if (_isTrusted(server: server, url: url)) return true;
    final literal = InternetAddress.tryParse(url.host);
    return url.isScheme("https") &&
        !AddedMcpHttpClient.isLoopbackHost(host: url.host) &&
        (literal == null || PublicInternetAddress.matches(address: literal));
  }

  /// The origin the user entered themselves, or one on this computer for a
  /// server that is on it too.
  static bool _isTrusted({required Uri server, required Uri url}) =>
      (url.isScheme("https") || url.isScheme("http")) &&
      (url.origin == server.origin ||
          (AddedMcpHttpClient.isLoopbackHost(host: server.host) && AddedMcpHttpClient.isLoopbackHost(host: url.host)));

  Future<T?> _get<T>({
    required Uri server,
    required Uri url,
    required T Function(Map<String, dynamic> json) fromJson,
  }) async {
    final answer = await _send(
      server: server,
      method: "GET",
      url: url,
      headers: const {"accept": "application/json"},
      body: null,
      readsBody: true,
    );
    return switch (answer.status) {
      HttpStatus.ok => _tryDecode(body: answer.body, fromJson: fromJson),
      HttpStatus.tooManyRequests || >= 500 => throw _status(status: answer.status),
      // Servers answer any of the 4xx for a page they don't have.
      _ => null,
    };
  }

  static T _decode<T>({required String body, required T Function(Map<String, dynamic> json) fromJson}) =>
      _tryDecode(body: body, fromJson: fromJson) ?? (throw _problem(kind: AddedMcpProblemKind.invalidAnswer));

  /// Null for anything else: servers also answer 200 with a web page for a page
  /// they don't have.
  static T? _tryDecode<T>({required String body, required T Function(Map<String, dynamic> json) fromJson}) {
    try {
      return fromJson(jsonDecodeMap(body));
    } on Object catch (error) {
      // Only the type: the error quotes the answer, which may hold a token.
      Log.w("An answer of a sign-in server can't be read: ${error.runtimeType}");
      return null;
    }
  }

  Future<_Answer> _send({
    required Uri server,
    required String method,
    required Uri url,
    required Map<String, String> headers,
    required String? body,
    required bool readsBody,
  }) async {
    if (!isAllowed(server: server, url: url)) throw const AddedMcpSignInAddressException();
    final client = HttpClient()..autoUncompress = false;
    try {
      return await _connectAndExchange(
        client: client,
        mustBePublic: !_isTrusted(server: server, url: url),
        method: method,
        url: url,
        headers: headers,
        body: body,
        readsBody: readsBody,
      ).timeout(_limit);
    } on TimeoutException {
      throw _problem(kind: AddedMcpProblemKind.timeout);
    } on IOException catch (error, stackTrace) {
      Log.w(
        "A sign-in request for an added MCP server failed: ${_textOf(error: error, host: url.host)}",
        null,
        stackTrace,
      );
      Error.throwWithStackTrace(
        AddedMcpException(
          problem: const AddedMcpConnectionProblem(kind: AddedMcpProblemKind.unreachable),
          callSent: false,
          cause: error,
        ),
        stackTrace,
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<_Answer> _connectAndExchange({
    required HttpClient client,
    required bool mustBePublic,
    required String method,
    required Uri url,
    required Map<String, String> headers,
    required String? body,
    required bool readsBody,
  }) async {
    final proxy = AddedMcpHttpClient.isLoopbackHost(host: url.host)
        ? "DIRECT"
        : HttpClient.findProxyFromEnvironment(url);
    client.findProxy = (_) => proxy;
    // A proxy looks the name up itself.
    if (proxy == "DIRECT") {
      final addresses = await _lookup(url.host);
      if (mustBePublic && !addresses.every((address) => PublicInternetAddress.matches(address: address))) {
        throw const AddedMcpSignInAddressException();
      }
      // Connected before the task is made: HttpClient leaves the error of a
      // failed one unhandled.
      client.connectionFactory = (_, _, _) async {
        final socket = await _connect(url: url, addresses: addresses);
        return ConnectionTask.fromSocket(Future.value(socket), () {});
      };
    }
    return await _exchange(
      client: client,
      method: method,
      url: url,
      headers: headers,
      body: body,
      readsBody: readsBody,
    );
  }

  /// Connects to the very [addresses] that were checked, so that a second look
  /// at the name can't lead elsewhere. The certificate is checked against the
  /// name.
  Future<Socket> _connect({required Uri url, required List<InternetAddress> addresses}) async {
    SocketException? failure;
    for (final address in addresses) {
      try {
        final socket = await Socket.connect(address, url.port, timeout: _limit ~/ 2);
        return url.isScheme("https") ? await SecureSocket.secure(socket, host: url.host) : socket;
      } on SocketException catch (error) {
        failure = error;
      }
    }
    throw failure ?? const SocketException("No address found");
  }

  static Future<_Answer> _exchange({
    required HttpClient client,
    required String method,
    required Uri url,
    required Map<String, String> headers,
    required String? body,
    required bool readsBody,
  }) async {
    final request = await client.openUrl(method, url);
    request.followRedirects = false;
    headers.forEach(request.headers.set);
    request.headers.set(HttpHeaders.acceptEncodingHeader, "identity");
    if (body != null) request.add(utf8.encode(body));
    final response = await request.close();
    final status = response.statusCode;
    if (status >= 300 && status < 400) throw _problem(kind: AddedMcpProblemKind.redirect);
    final challenge = response.headers[HttpHeaders.wwwAuthenticateHeader]?.join(", ");
    if (!readsBody) return (status: status, challenge: challenge, body: "");
    if ((response.headers.value(HttpHeaders.contentEncodingHeader) ?? "identity") != "identity") {
      throw _problem(kind: AddedMcpProblemKind.compressed);
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response) {
      bytes.add(chunk);
      if (bytes.length > _maxAnswerBytes) throw _problem(kind: AddedMcpProblemKind.tooLarge);
    }
    return (status: status, challenge: challenge, body: utf8.decode(bytes.takeBytes(), allowMalformed: true));
  }

  /// Without the address: [HttpException] quotes it with its query, and a failed
  /// lookup puts the [host] into its message.
  static String _textOf({required IOException error, required String host}) => switch (error) {
    SocketException(:final message, :final osError) || TlsException(:final message, :final osError) =>
      "${error.runtimeType}: ${message.replaceAll(host, "…")}${osError == null ? "" : " ($osError)"}",
    HttpException(:final message) => "HttpException: ${message.replaceAll(host, "…")}",
    _ => "${error.runtimeType}",
  };

  static AddedMcpException _problem({required AddedMcpProblemKind kind}) => AddedMcpException(
    problem: AddedMcpConnectionProblem(kind: kind),
    callSent: false,
    cause: null,
  );

  static AddedMcpException _status({required int status}) => AddedMcpException(
    problem: AddedMcpHttpStatusProblem(status: status),
    callSent: false,
    cause: null,
  );
}

typedef _Answer = ({int status, String? challenge, String body});
