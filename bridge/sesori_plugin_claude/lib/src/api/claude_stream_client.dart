import "dart:async";
import "dart:convert";
import "dart:io" as io;

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../foundation/claude_message_guard.dart";
import "claude_launch_spec.dart";
import "claude_process_factory.dart";
import "models/claude_interrupt_response_dto.dart";
import "models/claude_mcp_status_dto.dart";
import "models/claude_side_question_response_dto.dart";
import "models/claude_stream_message.dart";
import "models/claude_usage_dto.dart";

/// A control request that the CLI answered with a failure, or that could not be
/// delivered at all.
class ClaudeControlException({required final String subtype, required final String message}) implements Exception {
  @override
  String toString() => "ClaudeControlException($subtype, $message)";
}

/// The CLI has no handler for the control request [subtype]: it predates it.
final class const ClaudeControlUnsupportedSubtypeException({
  required final String subtype,
  required final ClaudeControlException innerError,
}) implements Exception {
  @override
  String toString() => "ClaudeControlUnsupportedSubtypeException($subtype)";
}

/// The CLI exited at startup because it does not know the command-line
/// [option]: this version predates or dropped it.
final class const ClaudeUnknownOptionException({required final String option, required final Object innerError})
    implements Exception {
  @override
  String toString() => "ClaudeUnknownOptionException($option)";
}

/// Native status decoding failed; presentation excludes the native payload.
sealed class const ClaudeMcpStatusDecodeException() implements Exception {
  @override
  String toString() => "Claude MCP status could not be decoded";
}

final class const ClaudeMcpStatusFormatException({required final FormatException innerError})
    extends ClaudeMcpStatusDecodeException;

final class const ClaudeMcpStatusTypeException({required final TypeError innerError})
    extends ClaudeMcpStatusDecodeException;

/// Speaks the stream-json protocol to exactly one `claude` process.
///
/// One process serves one session. The process stays alive only while its stdin
/// stays open, so this client owns that pipe for the session's whole residency
/// and closing it is what ends the process.
///
/// The transport mechanics — line framing, connection-generation fencing across
/// teardown, broken-pipe absorption, failing pending requests on exit, and
/// SIGTERM-then-SIGKILL termination — are ported from `AcpStdioClient`, where
/// they are load-bearing.
class ClaudeStreamClient({
  required final ClaudeLaunchSpec _launchSpec,
  required final ClaudeProcessFactory _processFactory,
  final Duration _controlTimeout = const Duration(seconds: 60),
  final String _logTag = "claude",
}) {
  String get workingDirectory => _launchSpec.workingDirectory;
  ClaudeProcessHandle? _process;
  StreamSubscription<String>? _stdoutSubscription;
  StreamSubscription<String>? _stderrSubscription;
  bool _disposed = false;
  int _nextRequestId = 1;
  int _connectionGeneration = 0;

  final Map<String, Completer<Map<String, Object?>>> _pending = {};
  final StreamController<ClaudeStreamMessage> _messages = StreamController.broadcast();
  Completer<int> _exited = Completer<int>();
  Map<String, Object?>? _handshake;

  /// Every parsed stdout frame, including unknown ones (broadcast).
  ///
  /// The `system`/`init` frame arrives when the session's first turn starts,
  /// not when the process spawns, so nothing in the connect path may wait on
  /// it.
  Stream<ClaudeStreamMessage> get messages => _messages.stream;

  /// The `initialize` control response: the command, agent, model, and account
  /// catalog in one payload. Null until [connect] completes.
  Map<String, Object?>? get handshake => _handshake;

  /// Completes with the process's exit code.
  Future<int> get processExit => _exited.future;

  /// Spawns the process, wires the framing, and performs the `initialize`
  /// handshake.
  ///
  /// A failed handshake tears the connection down and rethrows rather than
  /// returning a half-live client: the handshake is the only source of the
  /// session's catalog, and continuing without it would surface an empty model
  /// and command list as if the backend genuinely had none.
  Future<void> connect() async {
    if (_process != null) throw StateError("ClaudeStreamClient already connected");
    if (_disposed) throw StateError("ClaudeStreamClient is disposed");

    final generation = ++_connectionGeneration;
    final process = await _processFactory(_launchSpec);
    if (_disposed || generation != _connectionGeneration) {
      // Teardown ran while the spawn was in flight and saw no process to reap.
      // Kill it here rather than leaking it past teardown.
      try {
        process.kill(io.ProcessSignal.sigkill);
      } on Object catch (error, stack) {
        Log.w("[$_logTag] failed to reap process spawned during teardown", error, stack);
      }
      throw StateError(
        _disposed ? "ClaudeStreamClient disposed during connect" : "ClaudeStreamClient reset during connect",
      );
    }
    final exited = Completer<int>();
    _exited = exited;
    _process = process;

    // Broken pipes surface asynchronously on `stdin.done` rather than from
    // `add`, so an unexpected exit would otherwise raise an unhandled async
    // error. The exit itself is logged below.
    unawaited(process.stdin.done.catchError((Object _) {}));

    _stdoutSubscription = process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(
          (line) {
            if (generation == _connectionGeneration) _handleLine(line);
          },
          onError: (Object error, StackTrace stack) {
            if (generation != _connectionGeneration) return;
            Log.w("[$_logTag] stdout stream error: ${_redactForLog("$error")}");
            _failPending(error: error, stack: stack);
          },
          cancelOnError: false,
        );

    String? unknownOption;
    final stderrDone = Completer<void>();
    _stderrSubscription = process.stderr
        // A crashing child can emit non-UTF-8 bytes on stderr, and a decoder
        // that throws there would take out the diagnostic stream exactly when
        // it matters most.
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(
          (line) {
            unknownOption ??= _unknownOptionPattern.firstMatch(line)?.group(1);
            Log.d("[$_logTag][stderr] ${_redactForLog(line)}");
          },
          onError: (Object error, StackTrace stack) => Log.w("[$_logTag] stderr stream error", error, stack),
          onDone: stderrDone.complete,
          cancelOnError: false,
        );

    unawaited(
      process.exitCode.then((code) {
        if (!exited.isCompleted) exited.complete(code);
        if (generation != _connectionGeneration) return;
        if (!_disposed) Log.w("[$_logTag] process exited with code $code");
        _failPending(
          error: ClaudeControlException(subtype: "<process>", message: "claude process exited with code $code"),
          stack: StackTrace.current,
        );
      }),
    );

    try {
      _handshake = await sendControlRequest(
        subtype: "initialize",
        params: const {"elicitation": <String, Object?>{}},
      );
    } on Object catch (error, stack) {
      if (!_disposed) Log.e("[$_logTag] initialize handshake failed", error, stack);
      // The CLI names an option it does not know on stderr and exits, and the
      // exit can be observed before that line arrives, so drain stderr first.
      if (exited.isCompleted) await stderrDone.future.timeout(const Duration(seconds: 1), onTimeout: () {});
      await _teardownConnection(
        gracefulTimeout: const Duration(seconds: 5),
        pendingError: StateError("ClaudeStreamClient handshake failed"),
      );
      if (unknownOption case final option?) throw ClaudeUnknownOptionException(option: option, innerError: error);
      rethrow;
    }
  }

  /// Commander's startup refusal, `error: unknown option '--flag=value'`.
  static final RegExp _unknownOptionPattern = RegExp(r"unknown option '(--[^'=\s]+)");

  /// Sends a user turn. Content blocks are built by the caller.
  ///
  /// The CLI keeps [uuid] as the id of its echo and of the transcript record
  /// (verified on 2.1.221 and 2.1.294).
  ///
  /// Throws [ClaudeControlException] when the process has already exited or the
  /// frame cannot be written. Calls after explicit teardown remain a no-op so a
  /// late UI callback cannot revive a disposed session.
  void sendUserMessage({
    required List<Map<String, Object?>> content,
    required String uuid,
    required bool isSynthetic,
  }) {
    final process = _process;
    if (process == null) return;
    if (_exited.isCompleted) {
      throw ClaudeControlException(
        subtype: "<user>",
        message: "claude process has exited",
      );
    }
    if (!_writeFrame(
      process: process,
      envelope: {
        "type": "user",
        "message": {"role": "user", "content": content},
        "session_id": _launchSpec.launch.sessionId,
        "uuid": uuid,
        // Text Sesori wrote, not the user: the model is told so (CLI 2.1.332).
        if (isSynthetic) "isSynthetic": true,
        // Claude absorbs `next` messages at the next tool boundary when a turn
        // is active, without interrupting the model response currently streaming.
        "priority": "next",
      },
    )) {
      throw ClaudeControlException(
        subtype: "<user>",
        message: "failed to write user turn",
      );
    }
  }

  /// Inspects this resident process without sending a turn or changing configuration.
  Future<ClaudeMcpStatusDto> getMcpStatus() async {
    final response = await sendControlRequest(subtype: "mcp_status", params: const {});
    try {
      return ClaudeMcpStatusDto.fromJson(response);
    } on FormatException catch (error, stackTrace) {
      Error.throwWithStackTrace(ClaudeMcpStatusFormatException(innerError: error), stackTrace);
      // Generated DTO casts can fail when the native JSON shape changes.
      // ignore: avoid_catching_errors
    } on TypeError catch (error, stackTrace) {
      Error.throwWithStackTrace(ClaudeMcpStatusTypeException(innerError: error), stackTrace);
    }
  }

  /// Interrupts the running turn and drops every frame still waiting for it.
  Future<ClaudeInterruptResponseDto> interrupt() async => ClaudeInterruptResponseDto.fromJson(
    await sendControlRequest(subtype: "interrupt", params: const {"cancel_queued": true}),
  );

  /// The login's plan usage (`get_usage`, experimental). Skips the scan of
  /// local transcripts, which only the usage breakdown needs.
  /// Throws [ClaudeControlUnsupportedSubtypeException] when the CLI has no
  /// `get_usage` handler.
  Future<ClaudeUsageDto> getUsage() async {
    const subtype = "get_usage";
    try {
      return ClaudeUsageDto.fromJson(
        await sendControlRequest(subtype: subtype, params: const {"skip_behaviors": true}),
      );
    } on ClaudeControlException catch (error, stackTrace) {
      if (error.message.startsWith("Unsupported control request subtype")) {
        Error.throwWithStackTrace(
          ClaudeControlUnsupportedSubtypeException(subtype: subtype, innerError: error),
          stackTrace,
        );
      }
      rethrow;
    }
  }

  Future<void> reconnectMcpServer({required String serverName}) async {
    await sendControlRequest(subtype: "mcp_reconnect", params: {"serverName": serverName});
  }

  Future<void> setMcpServerEnabled({required String serverName, required bool enabled}) async {
    await sendControlRequest(subtype: "mcp_toggle", params: {"serverName": serverName, "enabled": enabled});
  }

  /// Asks the session a question beside any running turn. The CLI answers in
  /// one model call with tools denied and writes nothing to the transcript; it
  /// sends no partial answer, only `control_request_progress` frames.
  ///
  /// On [timeout] the request is cancelled, so the CLI stops working on an ask
  /// nobody waits for. Throws [ClaudeControlUnsupportedSubtypeException] when
  /// the CLI has no `side_question` handler.
  Future<ClaudeSideQuestionResponseDto> sendSideQuestion({
    required String question,
    required List<ClaudeSideQuestionHistoryEntry> history,
    required Duration timeout,
  }) async {
    const subtype = "side_question";
    final Map<String, Object?> response;
    try {
      response = await _sendControlRequest(
        subtype: subtype,
        params: {
          "question": question,
          if (history.isNotEmpty)
            "history": [
              for (final entry in history) {"question": entry.question, "response": entry.response},
            ],
        },
        timeout: timeout,
        cancelOnTimeout: true,
      );
    } on ClaudeControlException catch (error, stackTrace) {
      // The CLI's generic dispatcher error for a subtype it does not know
      // (verified on 2.1.322 with a made-up subtype).
      if (error.message.startsWith("Unsupported control request subtype")) {
        Error.throwWithStackTrace(
          ClaudeControlUnsupportedSubtypeException(subtype: subtype, innerError: error),
          stackTrace,
        );
      }
      rethrow;
    }
    return ClaudeSideQuestionResponseDto.fromJson(response);
  }

  /// Sends a control request and awaits its response payload.
  ///
  /// Throws [ClaudeControlException] when the CLI answers with a failure, when
  /// the frame cannot be written, or when the process has already exited;
  /// [TimeoutException] when no reply arrives.
  Future<Map<String, Object?>> sendControlRequest({
    required String subtype,
    Map<String, Object?> params = const {},
  }) => _sendControlRequest(subtype: subtype, params: params, timeout: _controlTimeout, cancelOnTimeout: false);

  Future<Map<String, Object?>> _sendControlRequest({
    required String subtype,
    required Map<String, Object?> params,
    required Duration timeout,
    required bool cancelOnTimeout,
  }) async {
    final process = _process;
    if (process == null) {
      throw ClaudeControlException(subtype: subtype, message: "not connected");
    }
    // The exit handler deliberately leaves _process set, so without this a
    // request issued after the process died would write to a dead pipe and then
    // block for the full timeout awaiting a reply that can never come.
    if (_exited.isCompleted) {
      throw ClaudeControlException(subtype: subtype, message: "claude process has exited");
    }

    final requestId = "sesori-${_nextRequestId++}";
    final completer = Completer<Map<String, Object?>>();
    _pending[requestId] = completer;

    if (!_writeFrame(
      process: process,
      envelope: {
        "type": "control_request",
        "request_id": requestId,
        "request": {...params, "subtype": subtype},
      },
    )) {
      // The frame never left the bridge, so no reply is coming. Fail now rather
      // than orphaning the request until it times out.
      _pending.remove(requestId);
      throw ClaudeControlException(subtype: subtype, message: "failed to write control request");
    }

    try {
      return await completer.future.timeout(timeout);
    } on TimeoutException {
      _pending.remove(requestId);
      if (cancelOnTimeout && !_exited.isCompleted) {
        // The CLI answers the cancel with an error for this id, which then
        // arrives as a response for an unknown request and is only logged.
        _writeFrame(process: process, envelope: {"type": "control_cancel_request", "request_id": requestId});
      }
      rethrow;
    }
  }

  /// Answers a CLI-originated control request, e.g. a `can_use_tool` ask.
  bool sendControlResponse({required String requestId, required Map<String, Object?> payload}) {
    final process = _process;
    if (process == null || _exited.isCompleted) return false;
    return _writeFrame(
      process: process,
      envelope: {
        "type": "control_response",
        "response": {"subtype": "success", "request_id": requestId, "response": payload},
      },
    );
  }

  bool _writeFrame({required ClaudeProcessHandle process, required Map<String, Object?> envelope}) {
    try {
      process.stdin.add(utf8.encode("${jsonEncode(envelope)}\n"));
      return true;
    } on Object catch (error, stack) {
      Log.w("[$_logTag] failed to write frame", error, stack);
      return false;
    }
  }

  void _handleLine(String line) {
    if (line.trim().isEmpty) return;
    final Object? decoded;
    try {
      decoded = jsonDecode(line);
    } on Object catch (error) {
      // Only the type: a FormatException embeds a snippet of the frame.
      Log.w("[$_logTag] failed to parse frame: ${error.runtimeType}");
      return;
    }
    if (decoded is! Map) {
      final kind = switch (decoded) {
        String() => "string",
        List() => "list",
        num() => "number",
        bool() => "boolean",
        _ => "null",
      };
      Log.d("[$_logTag] non-object frame: $kind");
      return;
    }

    dropOnError<Map<String, Object?>>(
      operation: "reading it",
      sessionIdOf: (_) => _launchSpec.launch.sessionId,
      handle: (json) => _handleMessage(ClaudeStreamMessage.parse(json)),
      failedTurnEnd: (json) => json["type"] != "result"
          ? null
          : {
              "type": "result",
              "session_id": _launchSpec.launch.sessionId,
              // The parser takes a uuid only as text and an origin only as a kind it knows.
              "uuid": json["uuid"],
              "origin": json["origin"],
              "is_error": true,
            },
    )(decoded.cast());
  }

  void _handleMessage(ClaudeStreamMessage message) {
    switch (message) {
      case ClaudeControlResponseMessage(:final requestId):
        final completer = requestId == null ? null : _pending.remove(requestId);
        if (completer == null) {
          Log.d("[$_logTag] control response for unknown request_id=${_nameForLog(requestId)}");
        } else if (message.isSuccess) {
          completer.complete(message.payload);
        } else {
          completer.completeError(
            ClaudeControlException(
              subtype: "<response>",
              message: message.error ?? "control request failed",
            ),
            StackTrace.current,
          );
        }
      case ClaudeUnknownMessage(:final type, :final subtype):
        // Debug, never a warning per line: the protocol adds message types
        // frequently and a warning would drown the log on a routine upgrade.
        Log.d("[$_logTag] unmodelled frame type=${_nameForLog(type)} subtype=${_nameForLog(subtype)}");
      case ClaudeInitMessage():
      case ClaudeStatusMessage():
      case ClaudeTaskStartedMessage():
      case ClaudeTaskNotificationMessage():
      case ClaudeCompactBoundaryMessage():
      case ClaudeApiRetryMessage():
      case ClaudeAssistantMessage():
      case ClaudeUserMessage():
      case ClaudeStreamEventMessage():
      case ClaudeResultMessage():
      case ClaudeControlRequestMessage():
      case ClaudeControlCancelRequestMessage():
      case ClaudeRateLimitEventMessage():
      case ClaudeIgnoredMessage():
      case ClaudeCommandStartedMessage():
        break;
    }

    if (!_messages.isClosed) _messages.add(message);
  }

  static final RegExp _protocolName = RegExp(r"^[\w-]{1,40}$");

  /// [value] when it looks like a protocol name: a damaged frame can hold chat
  /// text in its place.
  static String? _nameForLog(String? value) => value == null || _protocolName.hasMatch(value) ? value : "<not a name>";

  /// Masks JSON-style secret values before logging a frame. A best-effort
  /// string scrub rather than a JSON re-encode, so a partial or non-JSON frame
  /// is still redacted.
  static final RegExp _secretKeyValue = RegExp(
    r'("(?:token|authorization|api[_-]?key|secret|password|bearer)"\s*:\s*)"(?:\\.|[^"\\])*"',
    caseSensitive: false,
  );

  String _redactForLog(String frame) => frame.replaceAllMapped(_secretKeyValue, (m) => '${m.group(1)}"***"');

  void _failPending({required Object error, required StackTrace stack}) {
    final inflight = List<Completer<Map<String, Object?>>>.from(_pending.values);
    _pending.clear();
    for (final completer in inflight) {
      if (!completer.isCompleted) completer.completeError(error, stack);
    }
  }

  /// Terminates the process, fails in-flight requests, and closes the stream.
  Future<void> dispose({Duration gracefulTimeout = const Duration(seconds: 5)}) async {
    if (_disposed) return;
    _disposed = true;
    await _teardownConnection(
      gracefulTimeout: gracefulTimeout,
      pendingError: ClaudeControlException(subtype: "<process>", message: "ClaudeStreamClient disposed"),
    );
    try {
      await _messages.close();
    } on Object catch (error, stack) {
      Log.w("[$_logTag] failed to close message stream", error, stack);
    }
  }

  Future<void> _teardownConnection({
    required Duration gracefulTimeout,
    required Object pendingError,
  }) async {
    // Invalidate callbacks before the first await so a late frame from this
    // process cannot affect a connection established afterwards.
    _connectionGeneration++;
    final process = _process;
    _process = null;

    Future<void>? stdoutCancellation;
    try {
      stdoutCancellation = _stdoutSubscription?.cancel();
    } on Object catch (error, stack) {
      Log.w("[$_logTag] failed to cancel stdout subscription", error, stack);
    }
    _stdoutSubscription = null;

    Future<void>? stderrCancellation;
    try {
      stderrCancellation = _stderrSubscription?.cancel();
    } on Object catch (error, stack) {
      Log.w("[$_logTag] failed to cancel stderr subscription", error, stack);
    }
    _stderrSubscription = null;

    _failPending(error: pendingError, stack: StackTrace.current);

    if (process != null) {
      try {
        // Closing stdin is the protocol's own shutdown signal, so try it before
        // signalling. A broken pipe here is expected and already absorbed.
        await process.stdin.close().timeout(gracefulTimeout);
      } on Object catch (error, stack) {
        Log.w("[$_logTag] closing stdin during teardown failed", error, stack);
      }
      try {
        if (io.Platform.isWindows) {
          process.kill(io.ProcessSignal.sigkill);
        } else {
          process.kill(io.ProcessSignal.sigterm);
          try {
            await process.exitCode.timeout(gracefulTimeout);
          } on TimeoutException {
            process.kill(io.ProcessSignal.sigkill);
          }
        }
      } on Object catch (error, stack) {
        Log.w("[$_logTag] failed to stop process during teardown", error, stack);
      }
    }

    // Isolate each step so one failure does not skip the rest.
    try {
      await stdoutCancellation;
    } on Object catch (error, stack) {
      Log.w("[$_logTag] failed to cancel stdout subscription", error, stack);
    }
    try {
      await stderrCancellation;
    } on Object catch (error, stack) {
      Log.w("[$_logTag] failed to cancel stderr subscription", error, stack);
    }
  }
}
