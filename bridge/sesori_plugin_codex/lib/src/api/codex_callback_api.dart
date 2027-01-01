import "dart:async";

import "package:http/http.dart" as http;
import "package:http/io_client.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show createLoopbackDirectHttpClient;

final class const CodexCallbackHttpException({required final int statusCode}) implements Exception {
  @override
  String toString() => "Codex callback returned HTTP $statusCode";
}

/// What Codex's listener answered to an account sign-in's return.
enum CodexLoginCallbackAnswer() {
  /// Codex has what it needs and reports the outcome itself.
  received,

  /// Signed in, but Codex waits until its own local success page is opened.
  opensLocalPage,
}

/// Delivers only repository-validated callbacks to the native loopback listener.
class CodexCallbackApi({required final http.Client _client, required final Duration _budget}) {
  /// The local return address is always fetched directly.
  factory direct({required Duration budget}) => CodexCallbackApi(
    client: IOClient(createLoopbackDirectHttpClient()),
    budget: budget,
  );

  /// Opens [callbackUri] and expects a 2xx answer.
  Future<void> submit({required Uri callbackUri}) => _get(
    uri: callbackUri,
    read: (response) {
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw CodexCallbackHttpException(statusCode: response.statusCode);
      }
    },
  );

  /// Delivers an account sign-in's return. Codex answers a success with a
  /// redirect. It isn't followed: its scheme and host already say which kind of
  /// success it is.
  Future<CodexLoginCallbackAnswer> submitLogin({required Uri callbackUri}) => _get(
    uri: callbackUri,
    read: (response) => switch (response.statusCode) {
      >= 200 && < 300 => CodexLoginCallbackAnswer.received,
      302 => switch (Uri.tryParse(response.headers["location"] ?? "")) {
        Uri(scheme: "https") => CodexLoginCallbackAnswer.received,
        Uri(scheme: "http", host: "localhost" || "127.0.0.1") => CodexLoginCallbackAnswer.opensLocalPage,
        _ => throw const CodexCallbackHttpException(statusCode: 302),
      },
      final statusCode => throw CodexCallbackHttpException(statusCode: statusCode),
    },
  );

  Future<T> _get<T>({required Uri uri, required T Function(http.StreamedResponse response) read}) async {
    final abort = Completer<void>();
    final request = http.AbortableRequest("GET", uri, abortTrigger: abort.future)..followRedirects = false;
    try {
      return await _deliver(request: request, read: read).timeout(
        _budget,
        onTimeout: () {
          abort.complete();
          throw TimeoutException("Codex callback delivery timed out", _budget);
        },
      );
    } finally {
      if (!abort.isCompleted) abort.complete();
    }
  }

  Future<T> _deliver<T>({
    required http.BaseRequest request,
    required T Function(http.StreamedResponse response) read,
  }) async {
    final response = await _client.send(request);
    await response.stream.drain<void>();
    return read(response);
  }

  void close() => _client.close();
}
