import "dart:async";
import "dart:convert";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show bridgeVersion, createLoopbackDirectHttpClient;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:web_socket_channel/io.dart";
import "package:web_socket_channel/web_socket_channel.dart";

/// Result of a successful `initialize` handshake against codex app-server.
///
/// Fields mirror codex's `InitializeResponse` shape (see codex's
/// `app-server generate-json-schema` output for the source of truth).
class const CodexInitializeResult({required final String? userAgent}) {
  factory fromJson(Map<String, dynamic> json) {
    final userAgent = json["userAgent"];
    return CodexInitializeResult(userAgent: userAgent is String ? userAgent : null);
  }
}

/// A JSON-RPC error returned by codex app-server.
class CodexRpcException({
  required final String method,
  required final int code,
  required final String message,

  /// JSON-RPC `error.data`, which codex uses for structured errors.
  required final Object? data,
}) implements Exception {
  @override
  String toString() => "CodexRpcException($method, code=$code, $message)";
}

/// A server-originated notification on the JSON-RPC connection.
///
/// Codex's `ServerNotification` is a tagged union: every notification has
/// a `method` (e.g. `"thread/started"`, `"item/agentMessage/delta"`) and
/// a free-form `params` object. We keep the raw map here and let endpoint APIs
/// decode typed notifications where Codex exposes structured payloads.
class const CodexServerNotification({required final String method, required final Map<String, dynamic> params}) {
  /// The thread most notifications name. Another type is a protocol violation
  /// that fails the notification, which the plugin logs and drops.
  String? get threadId => switch (params["threadId"]) {
    null => null,
    final String threadId => threadId,
    _ => throw const FormatException("Codex notification threadId is not a string"),
  };

  @override
  String toString() => "CodexServerNotification($method)";
}

/// A notification of an added account's app-server. What it says of the login
/// is [accountId]'s, not the computer's own login's.
final class const CodexAccountServerNotification({
  required super.method,
  required super.params,
  required final String accountId,

  /// The server's process number, new with each start.
  required final int server,
}) extends CodexServerNotification;

/// A server-originated request that expects a response (approval prompts,
/// elicitations, user-input requests). The plugin routes them through its
/// approval registry.
class const CodexServerRequest({
  /// JSON-RPC `id` — caller must use this when sending a response.
  required final Object id,
  required final String method,
  required final Map<String, dynamic> params,
});

/// The `initialize` capabilities of every app-server connection that runs
/// threads.
const Map<String, Object?> codexClientCapabilities = {
  // Codex gates turn/start.collaborationMode and thread/sample (side
  // questions) behind this capability.
  "experimentalApi": true,
  // codex 0.139.0 added this capability: opting in makes codex send
  // `attestation/generate` server-requests (for upstream
  // `x-oai-attestation`) which the bridge does not handle. Stay opted
  // out so codex never blocks a turn waiting on an attestation reply.
  "requestAttestation": false,
  "optOutNotificationMethods": null,
};

/// Deadline for one app-server request when the caller needs no other.
const codexRequestTimeout = Duration(seconds: 30);

/// Request and notification surface shared by Codex App Server transports.
abstract interface class CodexAppServerTransport() {
  Stream<CodexServerNotification> get notifications;

  Future<dynamic> request({
    required String method,
    required Object? params,
    required Duration timeout,
  });
}

/// Factory used by the WebSocket client to open the underlying channel.
/// Injected for tests so we can swap in an in-memory transport.
typedef CodexWebSocketChannelFactory = WebSocketChannel Function(Uri uri);

WebSocketChannel _defaultConnect(Uri uri) =>
    IOWebSocketChannel.connect(uri, customClient: createLoopbackDirectHttpClient());

/// JSON-RPC 2.0 client for `codex app-server` over WebSocket.
///
/// Lifecycle:
///   1. Construct with the `ws://` URL discovered from
///      `startCodexAppServer`.
///   2. Call [connect]. This opens the socket and performs the
///      `initialize` handshake — the future resolves with the
///      [CodexInitializeResult] codex returns, or rejects on failure.
///   3. Send requests with [request]. Concurrent requests are demultiplexed
///      by JSON-RPC `id`.
///   4. Listen on [notifications] and [serverRequests] for streaming events.
///   5. Call [dispose] to close the socket and fail any in-flight requests.
class CodexAppServerClient({
  required final String _serverUrl,
  required CodexWebSocketChannelFactory? channelFactory,

  /// Fired at most once when the socket drops unexpectedly (error or close)
  /// while the client is still live — never during a deliberate [dispose].
  /// The runtime descriptor wires this to its status reporter so a transport
  /// drop surfaces as a debounced degraded status.
  required final void Function()? _onDisconnected,
}) implements CodexAppServerTransport {
  final CodexWebSocketChannelFactory _channelFactory = channelFactory ?? _defaultConnect;

  bool _disconnectedNotified = false;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  bool _disposed = false;
  int _nextId = 1;

  final Map<Object, Completer<dynamic>> _pending = {};
  final StreamController<CodexServerNotification> _notifications = StreamController.broadcast();
  final StreamController<CodexServerRequest> _serverRequests = StreamController.broadcast();

  /// Server-originated notifications (broadcast).
  @override
  Stream<CodexServerNotification> get notifications => _notifications.stream;

  /// Server-originated requests that expect a response (broadcast).
  Stream<CodexServerRequest> get serverRequests => _serverRequests.stream;

  /// Opens the socket and performs the `initialize` handshake.
  ///
  /// Idempotent only in the failure path — once `connect` succeeds, calling
  /// it again throws [StateError]. Re-connecting after a drop is a job for
  /// the caller (mirrors how the opencode SSE client externalises retry).
  Future<CodexInitializeResult> connect() async {
    if (_channel != null) {
      throw StateError("CodexAppServerClient already connected");
    }
    if (_disposed) {
      throw StateError("CodexAppServerClient is disposed");
    }
    // Re-arm the one-shot disconnect signal: a prior failed connect on this
    // instance may have set it, which would otherwise suppress the disconnect
    // notification for this fresh connection.
    _disconnectedNotified = false;

    final uri = Uri.parse(_serverUrl);
    final channel = _channelFactory(uri);
    _channel = channel;

    _subscription = channel.stream.listen(
      _handleIncoming,
      onError: (Object error, StackTrace stack) => _handleSocketError(error: error, stack: stack),
      onDone: _handleSocketDone,
      cancelOnError: false,
    );

    try {
      // A refused or failed connect errors `ready` as well as the stream. The
      // stream copy goes through the drop handlers; awaiting `ready` here turns
      // its copy into this connect's failure instead of an uncaught async error
      // that would take the whole bridge down.
      await channel.ready.timeout(codexRequestTimeout);
      final raw = await request(
        method: "initialize",
        params: {
          "clientInfo": {
            "name": "sesori-bridge",
            "title": null,
            "version": bridgeVersion,
          },
          "capabilities": codexClientCapabilities,
        },
        timeout: codexRequestTimeout,
      );

      if (raw is! Map) {
        throw CodexRpcException(
          method: "initialize",
          code: -32603,
          message: "expected object result, got ${raw.runtimeType}",
          data: null,
        );
      }
      return CodexInitializeResult.fromJson(raw.cast<String, dynamic>());
    } catch (_) {
      // A failed handshake (timeout, RPC error, socket drop mid-connect) must
      // not leave the client half-open: tear down the channel, subscription
      // and any in-flight request state so a subsequent `connect()` on this
      // instance (or a fresh one) can recover instead of tripping the
      // "already connected" guard above.
      await _teardownTransport();
      rethrow;
    }
  }

  /// Cancels the socket subscription and closes the channel sink, nulling both
  /// so later calls fail fast. Failure-isolated: a throwing cancel/close must
  /// not prevent the remaining teardown or surface as an unhandled async error.
  Future<void> _teardownTransport() async {
    final channel = _channel;
    _channel = null;
    try {
      // Cancel on the field directly (not a local copy) so the
      // `cancel_subscriptions` lint can see the teardown; null it immediately
      // after so a re-entrant teardown is a harmless no-op.
      await _subscription?.cancel();
    } on Object catch (error, stackTrace) {
      Log.w("[codex] failed to cancel app-server subscription during teardown", error, stackTrace);
    }
    _subscription = null;
    try {
      await channel?.sink.close();
    } on Object catch (error, stackTrace) {
      Log.w("[codex] failed to close app-server channel during teardown", error, stackTrace);
    }
  }

  /// Send a JSON-RPC request and wait for its response.
  ///
  /// Throws [CodexRpcException] on error responses, [TimeoutException] on
  /// timeout, [StateError] if the socket isn't open.
  @override
  Future<dynamic> request({
    required String method,
    required Object? params,
    required Duration timeout,
  }) async {
    final channel = _channel;
    if (channel == null) {
      throw StateError("CodexAppServerClient not connected");
    }
    final id = _nextId++;
    final completer = Completer<dynamic>();
    _pending[id] = completer;

    final envelope = <String, dynamic>{
      "jsonrpc": "2.0",
      "id": id,
      "method": method,
    };
    if (params != null) envelope["params"] = params;
    channel.sink.add(jsonEncode(envelope));

    try {
      return await completer.future.timeout(timeout);
    } on TimeoutException {
      _pending.remove(id);
      rethrow;
    }
  }

  /// Reply to a [CodexServerRequest] with a result payload.
  void respondToServerRequest({required Object id, required Object? result}) {
    final channel = _channel;
    if (channel == null) return;
    channel.sink.add(jsonEncode({"jsonrpc": "2.0", "id": id, "result": result}));
  }

  /// Reply to a [CodexServerRequest] with a JSON-RPC error.
  void respondToServerRequestWithError({
    required Object id,
    required int code,
    required String message,
  }) {
    final channel = _channel;
    if (channel == null) return;
    channel.sink.add(
      jsonEncode({
        "jsonrpc": "2.0",
        "id": id,
        "error": {"code": code, "message": message},
      }),
    );
  }

  void _handleIncoming(dynamic raw) {
    if (raw is! String) {
      Log.w("[codex][ws] non-string frame received: ${raw.runtimeType}");
      return;
    }
    Object? requestId;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final map = decoded.cast<String, dynamic>();
      final Object? id = map["id"];
      if (map["method"] != null) requestId = id;
      final method = switch (map["method"]) {
        null => null,
        final String method => method,
        _ => throw const FormatException("Codex frame method is not a string"),
      };

      if (id != null && method == null) {
        // Response to one of our requests.
        final completer = _pending.remove(id);
        if (completer == null) {
          Log.d("[codex][ws] response for unknown id=$id");
          return;
        }
        if (map.containsKey("error")) {
          final error = map["error"];
          final code = error is Map ? error["code"] : null;
          final message = error is Map ? error["message"] : null;
          completer.completeError(
            CodexRpcException(
              method: "<response>",
              code: code is int ? code : -32603,
              message: message is String ? message : "unknown error",
              data: error is Map ? error["data"] : null,
            ),
          );
        } else {
          final Object? result = map["result"];
          completer.complete(result);
        }
        return;
      }

      if (id != null && method != null) {
        // Server-originated request.
        final params = _frameParams(frame: map);
        _serverRequests.add(
          CodexServerRequest(id: id, method: method, params: params),
        );
        return;
      }

      if (method != null) {
        // Notification.
        final params = _frameParams(frame: map);
        _notifications.add(
          CodexServerNotification(method: method, params: params),
        );
        return;
      }

      Log.d("[codex][ws] unrecognised frame");
    } catch (error, stack) {
      // Only the type: a FormatException embeds a snippet of the frame.
      Log.w("[codex][ws] failed to parse frame: ${error.runtimeType}", null, stack);
      if (requestId != null) {
        respondToServerRequestWithError(
          id: requestId,
          code: -32600,
          message: "The bridge could not read this request.",
        );
      }
    }
  }

  /// A frame's `params` object; absent params are empty. Another type fails the
  /// frame, which [_handleIncoming] logs and drops.
  static Map<String, dynamic> _frameParams({required Map<String, dynamic> frame}) => switch (frame["params"]) {
    null => <String, dynamic>{},
    final Map<dynamic, dynamic> params => params.cast<String, dynamic>(),
    _ => throw const FormatException("Codex frame params is not an object"),
  };

  /// Masks JSON-style secret values before logging a raw frame. Matches
  /// case-insensitively on the usual credential keys and replaces the value
  /// with `"***"` while leaving the rest of the frame intact for diagnostics.
  /// Best-effort string scrub (not a JSON re-encode) so a non-JSON or partial
  /// frame still gets redacted.
  static final RegExp _secretKeyValue = RegExp(
    r'("(?:token|authorization|api[_-]?key|secret|password|bearer)"\s*:\s*)"(?:\\.|[^"\\])*"',
    caseSensitive: false,
  );

  String _redactForLog({required String frame}) => frame.replaceAllMapped(_secretKeyValue, (m) => '${m.group(1)}"***"');

  void _handleSocketError({required Object error, required StackTrace stack}) {
    Log.w("[codex][ws] socket error: ${_redactForLog(frame: "$error")}");
    _failPending(error: error, stack: stack);
    _tearDownDeadTransport();
    _notifyDisconnected();
  }

  void _handleSocketDone() {
    Log.d("[codex][ws] socket closed");
    _failPending(
      error: StateError("codex app-server WebSocket closed before reply"),
      stack: StackTrace.current,
    );
    _tearDownDeadTransport();
    _notifyDisconnected();
  }

  /// Drops the channel and cancels the subscription after an unexpected
  /// disconnect so later [request] calls fail fast (against a null channel)
  /// instead of writing to a dead sink. The cancel is best-effort and not
  /// awaited (these handlers are `void`); [_teardownTransport] swallows any
  /// cancellation error so it never escapes as an unhandled async error.
  void _tearDownDeadTransport() {
    if (_disposed) return;
    unawaited(_teardownTransport());
  }

  /// Surfaces a single unexpected-disconnect signal. Suppressed once the
  /// client is being disposed (a deliberate teardown is not a degradation)
  /// and after the first notification (error then close must not double-fire).
  void _notifyDisconnected() {
    if (_disposed || _disconnectedNotified) return;
    _disconnectedNotified = true;
    _onDisconnected?.call();
  }

  void _failPending({required Object error, required StackTrace stack}) {
    final inflight = List<Completer<dynamic>>.from(_pending.values);
    _pending.clear();
    for (final completer in inflight) {
      if (!completer.isCompleted) completer.completeError(error, stack);
    }
  }

  /// Closes the socket and fails any in-flight requests.
  ///
  /// Failure-isolated: every teardown step runs even if an earlier one throws,
  /// so a single failing close cannot strand the subscription, the pending
  /// requests, or the broadcast controllers. `dispose()` stays non-throwing
  /// (its callers — the plugin teardown and the connect-failure path — `await`
  /// it without a guard and rely on the statements after it running); any step
  /// failure is surfaced via [Log.w] instead of propagated.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;

    // Transport teardown is already best-effort (swallows its own errors).
    await _teardownTransport();

    try {
      _failPending(
        error: StateError("CodexAppServerClient disposed"),
        stack: StackTrace.current,
      );
    } catch (error, stack) {
      Log.w("[codex][ws] dispose: failing pending requests threw: $error", error, stack);
    }
    try {
      await _notifications.close();
    } catch (error, stack) {
      Log.w("[codex][ws] dispose: closing notifications stream threw: $error", error, stack);
    }
    try {
      await _serverRequests.close();
    } catch (error, stack) {
      Log.w("[codex][ws] dispose: closing serverRequests stream threw: $error", error, stack);
    }
  }
}
