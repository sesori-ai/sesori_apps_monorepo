import "dart:async";
import "dart:convert";
import "dart:io" as io;

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";

import "acp_output_interceptor.dart";
import "acp_process_factory.dart";

class AcpRpcException({
  required final String method,
  required final int code,
  required final String message,
  final Object? data,
}) implements Exception {
  /// The ACP `auth_required` error code.
  static const int authRequiredCode = -32000;

  /// The [method] of an error the agent answered a request with.
  static const String responseMethod = "<response>";

  /// The [method] of the error every pending request fails with when the
  /// agent process exits.
  static const String processExitMethod = "<process>";

  /// The [message] of an agent error response that carried none.
  static const String missingMessage = "unknown error";

  /// Whether the agent answered a request with ACP `auth_required`.
  bool get isAuthRequired => method == responseMethod && code == authRequiredCode;

  /// Whether [message] is the agent's own words rather than text made up here.
  bool get hasAgentMessage => method == responseMethod && message != missingMessage && message.trim().isNotEmpty;

  @override
  String toString() => "AcpRpcException($method, code=$code, $message)";
}

class const AcpNotification({required final String method, required final Map<String, dynamic> params}) {
  @override
  String toString() => "AcpNotification($method)";
}

class const AcpServerRequest({
  required final Object id,
  required final String method,
  required final Map<String, dynamic> params,
});

class AcpStdioClient({
  required final AcpLaunchSpec _launchSpec,
  required final AcpProcessFactory _processFactory,
  final String _logTag = "acp",
  final AcpOutputInterceptor? _stdoutInterceptor,
  final AcpOutputInterceptor? _stderrInterceptor,
}) {
  late final NdjsonProcessClient _transport = NdjsonProcessClient(
    responseCorrelationId: (frame) => frame["method"] == null ? frame["id"] : null,
    exitError: (code) => AcpRpcException(
      method: AcpRpcException.processExitMethod,
      code: -32000,
      message: "agent process exited with code $code",
    ),
    malformedFramePolicy: MalformedFramePolicy.discard,
    stderrPolicy: StderrPolicy.log,
    logTag: _logTag,
    reapTimeout: const Duration(seconds: 5),
  );
  // Synchronous, so agent frames reach listeners in arrival order and before
  // a response that follows them resolves its request.
  final StreamController<AcpNotification> _notifications = StreamController.broadcast(sync: true);
  final StreamController<AcpServerRequest> _serverRequests = StreamController.broadcast(sync: true);
  StreamSubscription<JsonObject>? _frames;
  bool _disposed = false;
  int _nextId = 1;

  String get logTag => _logTag;
  Stream<AcpNotification> get notifications => _notifications.stream;
  Stream<AcpServerRequest> get serverRequests => _serverRequests.stream;
  Future<int> get processExit => _transport.exit;
  bool get isConnected => _transport.isAttached;

  Future<void> connect() async {
    if (_disposed) throw StateError("AcpStdioClient is disposed");
    final token = _transport.beginAttach();
    final process = await _processFactory(_launchSpec);
    await _transport.attach(
      token: token,
      process: _AcpProcessHandle(
        process: process,
        stdout: () => _intercept(bytes: process.stdout, interceptor: _stdoutInterceptor),
        stderr: () => _intercept(bytes: process.stderr, interceptor: _stderrInterceptor),
      ),
    );
    await _frames?.cancel();
    _frames = _transport.notifications.listen(_handleFrame);
  }

  Stream<List<int>> _intercept({required Stream<List<int>> bytes, required AcpOutputInterceptor? interceptor}) {
    if (interceptor == null) return bytes;
    return interceptor.intercept(bytes: bytes).handleError((Object error, StackTrace stackTrace) {
      if (error is AcpOutputInterceptionException) {
        // A failed filter cannot safely deliver further output. Detach now so
        // future dispatch fails immediately, and use the existing teardown owner.
        Log.w("[$_logTag] output interception failed; disconnecting", error, stackTrace);
        unawaited(_transport.reset(reason: error, stackTrace: stackTrace, gracefulTimeout: Duration.zero));
      }
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<dynamic> request({
    required String method,
    required Object? params,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final dispatched = await dispatchRequest(method: method, params: params, timeout: timeout);
    return await dispatched.response;
  }

  Future<({Future<dynamic> response})> dispatchRequest({
    required String method,
    required Object? params,
    Duration timeout = const Duration(seconds: 60),
  }) => _dispatchRequest(
    method: method,
    params: params,
    timeout: timeout,
    activitySessionId: null,
  );

  /// Dispatches a long-running session request with an inactivity deadline.
  /// Each inbound notification or server request explicitly attributed to
  /// [sessionId] restarts [inactivityTimeout]; other sessions do not.
  Future<({Future<dynamic> response})> dispatchSessionRequest({
    required String method,
    required Object? params,
    required String sessionId,
    required Duration inactivityTimeout,
  }) => _dispatchRequest(
    method: method,
    params: params,
    timeout: inactivityTimeout,
    activitySessionId: sessionId,
  );

  Future<({Future<dynamic> response})> _dispatchRequest({
    required String method,
    required Object? params,
    required Duration timeout,
    required String? activitySessionId,
  }) async {
    final id = _nextId++;
    final frame = <String, Object?>{"jsonrpc": "2.0", "id": id, "method": method};
    if (params != null) frame["params"] = params;
    final dispatched = activitySessionId == null
        ? await _transport.dispatch(id: id, frame: frame, timeout: timeout)
        : await _transport.dispatchWithInactivityTimeout(
            id: id,
            frame: frame,
            timeout: timeout,
            activityMatcher: (incoming) => _isSessionActivity(
              frame: incoming,
              sessionId: activitySessionId,
            ),
          );
    final response = _mapResponse(dispatched.response);
    response.ignore();
    return (response: response);
  }

  bool _isSessionActivity({required JsonObject frame, required String sessionId}) {
    if (frame["method"] is! String) return false;
    final params = frame["params"];
    return params is Map && params["sessionId"] == sessionId;
  }

  Future<dynamic> _mapResponse(Future<JsonObject> response) async {
    final frame = await response;
    if (frame.containsKey("error")) {
      final rawError = frame["error"];
      final error = rawError is Map ? rawError : null;
      final code = error?["code"];
      final message = error?["message"];
      throw AcpRpcException(
        method: AcpRpcException.responseMethod,
        code: code is int ? code : -32603,
        message: message is String ? message : AcpRpcException.missingMessage,
        data: error?["data"],
      );
    }
    return frame["result"];
  }

  void notify({required String method, required Object? params}) {
    final frame = <String, Object?>{"jsonrpc": "2.0", "method": method};
    if (params != null) frame["params"] = params;
    _sendFrame(frame);
  }

  void respondToServerRequest({required Object id, required Object? result}) {
    _sendFrame({"jsonrpc": "2.0", "id": id, "result": result});
  }

  void respondToServerRequestWithError({required Object id, required int code, required String message}) {
    _sendFrame({
      "jsonrpc": "2.0",
      "id": id,
      "error": {"code": code, "message": message},
    });
  }

  void _sendFrame(JsonObject frame) {
    if (!_transport.isAttached) return;
    try {
      _transport.sendFrame(frame: frame);
    } on Object catch (error, stackTrace) {
      Log.w("[$_logTag] failed to write frame", error, stackTrace);
    }
  }

  void _handleFrame(JsonObject frame) {
    final id = frame["id"];
    final method = frame["method"];
    if (method is! String) {
      Log.d("[$_logTag] unrecognised frame");
      return;
    }
    final rawParams = frame["params"];
    final params = rawParams is Map ? Map<String, dynamic>.from(rawParams) : <String, dynamic>{};
    if (id != null) {
      _serverRequests.add(AcpServerRequest(id: id, method: method, params: params));
    } else {
      _notifications.add(AcpNotification(method: method, params: params));
    }
  }

  Future<void> reset({required Duration gracefulTimeout}) async {
    if (_disposed) return;
    await _frames?.cancel();
    _frames = null;
    await _transport.reset(
      reason: StateError("AcpStdioClient reset"),
      stackTrace: null,
      gracefulTimeout: gracefulTimeout,
    );
  }

  Future<void> dispose({Duration gracefulTimeout = const Duration(seconds: 5)}) async {
    if (_disposed) return;
    _disposed = true;
    await _frames?.cancel();
    _frames = null;
    await _transport.dispose(reason: StateError("AcpStdioClient disposed"), gracefulTimeout: gracefulTimeout);
    await _notifications.close();
    await _serverRequests.close();
  }
}

final class _AcpProcessHandle({
  required final AcpProcessHandle process,
  required final Stream<List<int>> Function() stdout,
  required final Stream<List<int>> Function() stderr,
}) implements NdjsonProcessHandle {
  @override
  io.IOSink get stdin => process.stdin;
  @override
  Stream<String> get stdoutLines => stdout().transform(utf8.decoder).transform(const LineSplitter());
  @override
  Stream<String> get stderrLines => stderr().transform(utf8.decoder).transform(const LineSplitter());
  @override
  Future<int> get done => process.exitCode;
  @override
  Future<void> kill({required bool force}) async {
    process.kill(force ? io.ProcessSignal.sigkill : io.ProcessSignal.sigterm);
  }
}
