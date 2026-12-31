import "dart:async";
import "dart:io";

import "package:http/http.dart" as http;
import "package:http/io_client.dart";

import "../models/added_mcp_call.dart";

/// The HTTP client under one added MCP server's connection. It talks only to
/// the origin of [_address], refuses redirects and compressed answers, limits
/// each answer's size and time, opens no standing stream, and adds the sign-in
/// itself, so `mcp_dart` never holds it. A refusal is an [AddedMcpException].
class AddedMcpHttpClient({
  required final Uri _address,

  /// Added to every request, as they are then.
  required final Map<String, String> _signInHeaders,
  required final int _maxBytes,
  required final Duration _limit,
}) extends http.BaseClient {
  late final IOClient _inner = IOClient(
    HttpClient()
      ..autoUncompress = false
      // A server on this computer is never asked for through a proxy.
      ..findProxy = isLoopbackHost(host: _address.host) ? ((_) => "DIRECT") : HttpClient.findProxyFromEnvironment,
  );

  AddedMcpException? _cutOff;

  /// Why the last answer was cut off midway, once. `mcp_dart` reports a cut
  /// off event stream only as a lost connection.
  AddedMcpException? takeCutOff() {
    final cutOff = _cutOff;
    _cutOff = null;
    return cutOff;
  }

  static bool isLoopbackHost({required String host}) =>
      host == "localhost" || (InternetAddress.tryParse(host)?.isLoopback ?? false);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request is! http.Request || request.url.origin != _address.origin) {
      throw _refusal(kind: AddedMcpProblemKind.otherAddress);
    }
    // The stream for messages the server sends by itself, which have no use here.
    if (request.method == "GET" && !request.headers.containsKey("last-event-id")) {
      return http.StreamedResponse(const Stream.empty(), HttpStatus.methodNotAllowed, request: request);
    }
    final stop = Completer<void>();
    AddedMcpException? refusal;
    void refuse(AddedMcpProblem problem) {
      refusal ??= AddedMcpException(problem: problem, callSent: false, cause: null);
      if (!stop.isCompleted) stop.complete();
    }

    void refuseKind(AddedMcpProblemKind kind) => refuse(AddedMcpConnectionProblem(kind: kind));

    final timer = Timer(_limit, () => refuseKind(AddedMcpProblemKind.timeout));
    final callerAbort = switch (request) {
      http.Abortable(:final abortTrigger) => abortTrigger,
      _ => null,
    };
    final bounded =
        http.AbortableRequest(
            request.method,
            request.url,
            abortTrigger: Future.any([stop.future, ?callerAbort]),
          )
          ..followRedirects = false
          ..headers.addAll(request.headers)
          ..headers.addAll(_signInHeaders)
          // Else dart:io asks for gzip by itself.
          ..headers["accept-encoding"] = "identity"
          ..bodyBytes = request.bodyBytes;
    final http.StreamedResponse response;
    try {
      response = await _inner.send(bounded);
    } on Object {
      timer.cancel();
      if (refusal case final refusal?) throw refusal;
      rethrow;
    }
    final status = response.statusCode;
    if (status >= 300 && status < 400) {
      refuseKind(AddedMcpProblemKind.redirect);
    } else if (status >= 400 && (status != HttpStatus.badRequest || request.headers.containsKey("mcp-session-id"))) {
      // mcp_dart needs the 400 of a server that doesn't know its first request.
      // It must not see a 404: it would send every running call again.
      refuse(AddedMcpHttpStatusProblem(status: status));
    } else if ((response.headers["content-encoding"] ?? "identity") != "identity") {
      refuseKind(AddedMcpProblemKind.compressed);
    } else if ((response.contentLength ?? 0) > _maxBytes) {
      refuseKind(AddedMcpProblemKind.tooLarge);
    }
    if (refusal case final refusal?) {
      timer.cancel();
      throw refusal;
    }

    Stream<List<int>> body() async* {
      var size = 0;
      try {
        await for (final chunk in response.stream) {
          size += chunk.length;
          if (size > _maxBytes) {
            throw _cutOff = _refusal(kind: AddedMcpProblemKind.tooLarge);
          }
          yield chunk;
        }
      } on http.RequestAbortedException {
        // The limit, which the use has reported by itself.
        if (refusal case final refusal?) throw refusal;
        rethrow;
      } finally {
        timer.cancel();
      }
    }

    return http.StreamedResponse(
      body(),
      status,
      contentLength: response.contentLength,
      request: request,
      headers: response.headers,
      reasonPhrase: response.reasonPhrase,
    );
  }

  static AddedMcpException _refusal({required AddedMcpProblemKind kind}) => AddedMcpException(
    problem: AddedMcpConnectionProblem(kind: kind),
    callSent: false,
    cause: null,
  );

  @override
  void close() => _inner.close();
}
