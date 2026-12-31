import "dart:async";
import "dart:convert";
import "dart:io" show WebSocket;

import "package:http/http.dart" as http;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show createLoopbackDirectHttpClient;

/// Soft deadline applied to idempotent GET reads by default. Writes
/// (POST/PATCH/DELETE) default to no timeout — see [OpenCodeRawHttpClient] for
/// why the two are treated differently.
///
/// A read timeout is useful because `http.Client` (specifically `IOClient`)
/// does NOT impose a total request/response deadline by default — only
/// optional connection/idle timeouts. An OpenCode server that accepts the
/// connection and then stalls (a frequent failure mode) would otherwise hang a
/// read indefinitely. Abandoning a read this way is safe precisely because it
/// has no side effects: a timed-out GET can simply be retried.
const _defaultTimeout = Duration(seconds: 30);

/// HTTP status reported when a request exceeds its timeout. 504 (Gateway
/// Timeout) is the honest code: the bridge is a gateway and the upstream
/// (OpenCode) did not respond in time. Using a real status lets phone-side
/// error handling classify it like any other upstream failure.
const _timeoutStatusCode = 504;

/// Caps the sockets one plugin opens to its OpenCode server. A cold start asks
/// every known folder for pending input at once; uncapped, ~94 folders opened
/// ~190 sockets and hit the bridge's 256 file-descriptor limit. Queued requests
/// count towards [_defaultTimeout]; that 94-folder cold start takes ~10 s here.
const openCodeMaxConnectionsPerHost = 8;

enum _HttpMethod() {
  get,
  post,
  patch,
  delete,
}

/// Transport-level HTTP client for the OpenCode REST API.
///
/// Centralizes the cross-cutting concerns every OpenCode call needs so
/// individual endpoint methods (in [OpenCodeApi]) cannot bypass them:
///   1. applies a request timeout to idempotent reads ([get]), defaulting to
///      [_defaultTimeout]; non-idempotent writes ([post]/[patch]/[delete])
///      have no timeout (see below),
///   2. enforces a 2xx response (throws [OpenCodeApiException] otherwise),
///   3. computes a debug endpoint label ("METHOD /path") for error messages.
///
/// **Why reads time out but writes don't.** A timeout aborts the request and
/// frees its pooled connection, but it cannot undo work the server already
/// accepted. For an idempotent GET that is harmless: report a 504 and let the
/// caller retry. For
/// a non-idempotent write it is dangerous: OpenCode may have accepted the
/// mutation and merely be slow to respond, so a client-side timeout would
/// surface a false 504 while the write still commits server-side, leaving the
/// caller free to retry or run cleanup against state that actually changed. A
/// *longer* write timeout only widens the window before that same race; it
/// does not remove it. Writes therefore impose no timeout. They never block
/// shutdown anyway: the orchestrator abandons in-flight routes on teardown,
/// and the genuinely long-running synchronous command endpoint is detached by
/// `OpenCodeService`.
///
/// It also owns Basic-auth header computation and URI construction. It performs
/// no JSON decoding or model mapping — that stays in [OpenCodeApi].
class OpenCodeRawHttpClient({
  required final String _serverURL,
  required final String? _password,
  required final http.Client _client,
}) {
  Map<String, String> get _authHeaders {
    final password = _password;
    if (password == null || password.isEmpty) return const {};
    final creds = base64.encode(utf8.encode("opencode:$password"));
    return {"Authorization": "Basic $creds"};
  }

  /// Native callback delivery has no OpenCode server credentials or redirects.
  Future<void> deliverMcpCallback({required Uri callbackUri}) async {
    final abort = Completer<void>();
    final request = http.AbortableRequest("GET", callbackUri, abortTrigger: abort.future)..followRedirects = false;
    try {
      final response = await _client.send(request).then(http.Response.fromStream).timeout(_defaultTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw OpenCodeApiException("MCP callback", response.statusCode);
      }
    } finally {
      abort.complete();
    }
  }

  /// Opens a WebSocket to [path] with the same Basic auth as every request,
  /// sent as a handshake header rather than in the URL.
  Future<WebSocket> connectWebSocket({required String path, required Map<String, String> queryParameters}) {
    final uri = Uri.parse("$_serverURL$path").replace(queryParameters: queryParameters);
    return WebSocket.connect(
      uri.replace(scheme: uri.scheme == "https" ? "wss" : "ws").toString(),
      headers: _authHeaders,
      customClient: createLoopbackDirectHttpClient(),
    );
  }

  Future<http.Response> get({
    required String path,
    Map<String, String> queryParameters = const {},
    Map<String, String> headers = const {},
    Duration? timeout = _defaultTimeout,
  }) {
    return _send(
      method: _HttpMethod.get,
      path: path,
      queryParameters: queryParameters,
      headers: headers,
      body: null,
      timeout: timeout,
    );
  }

  Future<http.Response> post({
    required String path,
    Map<String, String> queryParameters = const {},
    Map<String, String> headers = const {},
    required String? body,
  }) {
    return _send(
      method: _HttpMethod.post,
      path: path,
      queryParameters: queryParameters,
      headers: headers,
      body: body,
      timeout: null,
    );
  }

  /// [post] for the user's answer to a question or form. A refusal is reported
  /// by its route and status, without the response body.
  Future<http.Response> postAnswer({
    required String path,
    Map<String, String> queryParameters = const {},
    required Map<String, String> headers,
    required String body,
  }) => post(path: path, queryParameters: queryParameters, headers: headers, body: body).onError<OpenCodeApiException>(
    (error, stackTrace) =>
        Error.throwWithStackTrace(OpenCodeApiException(error.endpoint, error.statusCode), stackTrace),
  );

  Future<http.Response> patch({
    required String path,
    Map<String, String> queryParameters = const {},
    Map<String, String> headers = const {},
    required String? body,
  }) {
    return _send(
      method: _HttpMethod.patch,
      path: path,
      queryParameters: queryParameters,
      headers: headers,
      body: body,
      timeout: null,
    );
  }

  Future<http.Response> delete({
    required String path,
    Map<String, String> queryParameters = const {},
    Map<String, String> headers = const {},
    required String? body,
  }) {
    return _send(
      method: _HttpMethod.delete,
      path: path,
      queryParameters: queryParameters,
      headers: headers,
      body: body,
      timeout: null,
    );
  }

  /// Sends [method] to [path], applying auth headers, the optional [timeout],
  /// and a 2xx success check. A `null` [timeout] means unbounded — the default
  /// for writes and for the long-running synchronous command endpoint.
  Future<http.Response> _send({
    required _HttpMethod method,
    required String path,
    required Map<String, String> queryParameters,
    required Map<String, String> headers,
    required String? body,
    required Duration? timeout,
  }) async {
    final uri = Uri.parse(
      "$_serverURL$path",
    ).replace(queryParameters: queryParameters.isEmpty ? null : queryParameters);
    final endpoint = "${method.name.toUpperCase()} $path";
    final mergedHeaders = {..._authHeaders, ...headers};

    // Aborting a timed-out request frees its connection; with a capped pool a
    // stalled server would otherwise hold every slot and queue all later calls.
    final abort = Completer<void>();
    final request = http.AbortableRequest(method.name.toUpperCase(), uri, abortTrigger: abort.future)
      ..headers.addAll(mergedHeaders);
    if (body != null) request.body = body;
    final sending = _client.send(request).then(http.Response.fromStream);

    final http.Response response;
    if (timeout == null) {
      response = await sending;
    } else {
      try {
        response = await sending.timeout(timeout);
      } on TimeoutException {
        abort.complete();
        throw OpenCodeApiException(
          endpoint,
          _timeoutStatusCode,
          responseBody: "request timed out after ${timeout.inSeconds}s",
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw OpenCodeApiException(endpoint, response.statusCode, responseBody: response.body);
    }
    return response;
  }
}

class OpenCodeApiException(final String endpoint, final int statusCode, {String? responseBody}) implements Exception {
  static const _maxBodyLength = 500;

  /// Upstream response body, truncated to [_maxBodyLength] characters.
  /// OpenCode error bodies carry the actual failure reason (e.g.
  /// `{"name":"UnknownError","data":{...}}`), which is essential for
  /// diagnosing failures from logs.
  final String? responseBody = switch (responseBody) {
    null => null,
    final body when body.length > _maxBodyLength => "${body.substring(0, _maxBodyLength)}…",
    final body => body,
  };

  /// The failure without what may name an MCP server or its address: OpenCode's
  /// answer is left out and names and ids in the path become `{id}`.
  String get routeFailure =>
      "OpenCodeApiException: ${endpoint.replaceAllMapped(_idSegment, (match) => "${match[1]}{id}")} "
      "failed with status $statusCode";

  static final _idSegment = RegExp("(/(?:mcp|integration|oauth|credential)/)[^/]+");

  @override
  String toString() {
    final bodySuffix = switch (responseBody) {
      final body? when body.isNotEmpty => " body=$body",
      _ => "",
    };
    return "OpenCodeApiException: $endpoint failed with status $statusCode$bodySuffix";
  }
}
