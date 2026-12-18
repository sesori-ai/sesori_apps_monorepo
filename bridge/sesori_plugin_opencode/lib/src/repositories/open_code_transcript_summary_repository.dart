import "dart:async";
import "dart:convert";
import "dart:io" as io;
import "dart:math";

import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../models/open_code_run_event_dto.dart";
import "../runtime/open_code_runtime_policy.dart" show openCodeChildEnvironment;

/// Runs one headless `opencode run` turn for a transcript summary on a private
/// server, outside the bridge's OpenCode server: every tool off, and its
/// session deleted afterwards.
class OpenCodeTranscriptSummaryRepository({
  required final HostProcessService _processes,

  /// The `opencode` executable; null when no runtime is installed.
  required final String? _executable,
  required final Map<String, String> _environment,
}) {
  static const _operation = "summarizeTranscript";
  static const _killGrace = Duration(seconds: 5);
  static const _deleteTimeout = Duration(seconds: 15);

  /// The one folder every summary runs in. OpenCode keeps a project for each
  /// folder it ran in, so the project lists leave this one out
  /// ([isSummaryDirectory]).
  static String get summaryDirectory => p.join(io.Directory.systemTemp.path, "sesori-summary");

  /// Whether [path] is [summaryDirectory], as given or as OpenCode records it,
  /// with symbolic links resolved (`/tmp` is `/private/tmp` on macOS).
  static bool isSummaryDirectory({required String path}) {
    if (p.equals(path, summaryDirectory)) return true;
    try {
      return p.equals(path, p.join(io.Directory.systemTemp.resolveSymbolicLinksSync(), "sesori-summary"));
    } on io.FileSystemException {
      return false;
    }
  }

  /// Verified live on OpenCode 2.5.1: with no message argument the prompt is
  /// read from stdin, `--standalone` keeps the run off the shared background
  /// service, and a failed turn prints an `error` line and exits non-zero.
  /// `--session` names the session up front, so it can be deleted even when
  /// the run is stopped before it prints anything. `--title` skips the title
  /// model call.
  static List<String> runArguments({required String sessionId}) => [
    "run",
    "--standalone",
    "--format",
    "json",
    "--archived",
    "--title",
    "sesori-summary",
    "--session",
    sessionId,
  ];

  /// Turns every tool off, MCP servers' tools included, and denies every
  /// permission, so nothing can ask. OpenCode still starts the user's MCP
  /// servers: its config has no switch for all of them.
  static const String configContent = '{"tools":{"*":false},"permission":{"*":"deny"}}';

  static List<String> deleteArguments({required String sessionId}) => [
    "session",
    "delete",
    sessionId,
    "--standalone",
  ];

  static final Random _random = Random.secure();

  /// OpenCode's `ses_` prefix and a random tail.
  static String _newSessionId() =>
      "ses_sesori${List.generate(20, (_) => _random.nextInt(16).toRadixString(16)).join()}";

  Future<String> summarize({required String prompt, required Duration timeout}) async {
    final executable = _executable;
    if (executable == null) {
      throw const PluginOperationException(operation: _operation, message: "No OpenCode runtime is installed");
    }
    final environment = {
      ...openCodeChildEnvironment(environment: _environment),
      "OPENCODE_CONFIG_CONTENT": configContent,
    };
    final sessionId = _newSessionId();
    final directory = await io.Directory(summaryDirectory).create(recursive: true);
    final lines = <String>[];
    try {
      final code = await _run(
        executable: executable,
        arguments: runArguments(sessionId: sessionId),
        environment: environment,
        directory: directory.path,
        stdin: prompt,
        lines: lines,
        timeout: timeout,
      );
      final reply = _reply(
        events: _parse(lines: lines),
        exitCode: code,
      );
      Log.d("[opencode] summary finished: prompt ${prompt.length} chars, reply ${reply.length} chars");
      return reply;
    } finally {
      await _delete(executable: executable, sessionId: sessionId, environment: environment, directory: directory);
    }
  }

  /// The text of the last step, once the run exited cleanly with no error.
  String _reply({required List<OpenCodeRunEventDto> events, required int exitCode}) {
    if (exitCode != 0) {
      throw PluginOperationException(operation: _operation, message: "opencode run exited with code $exitCode");
    }
    if (events.any((event) => event.type == OpenCodeRunEventType.error)) {
      throw const PluginOperationException(operation: _operation, message: "opencode run reported an error");
    }
    final lastStep = events.lastIndexWhere((event) => event.type == OpenCodeRunEventType.stepStart);
    final reply = [
      for (final event in events.skip(lastStep < 0 ? 0 : lastStep))
        if (event case OpenCodeRunEventDto(type: OpenCodeRunEventType.text, part: OpenCodeRunPartDto(:final text?)))
          text,
    ].join().trim();
    if (reply.isEmpty) {
      throw const PluginOperationException(operation: _operation, message: "OpenCode returned no reply");
    }
    return reply;
  }

  /// The JSON event lines; any other line (a stray warning) is skipped.
  List<OpenCodeRunEventDto> _parse({required List<String> lines}) => [
    for (final line in lines)
      if (line.startsWith("{"))
        if (jsonDecode(line) case final Map<String, dynamic> json) OpenCodeRunEventDto.fromJson(json),
  ];

  Future<void> _delete({
    required String executable,
    required String sessionId,
    required Map<String, String> environment,
    required io.Directory directory,
  }) async {
    try {
      final code = await _run(
        executable: executable,
        arguments: deleteArguments(sessionId: sessionId),
        environment: environment,
        directory: directory.path,
        stdin: null,
        lines: [],
        timeout: _deleteTimeout,
      );
      // Exit code 1 also when the run was stopped before it created the session.
      if (code != 0) Log.w("[opencode] deleting summary session $sessionId exited with code $code");
    } on Object catch (error) {
      Log.w("[opencode] deleting summary session $sessionId failed: ${error.runtimeType}");
    }
  }

  /// Runs one command to its exit, collecting its stdout [lines], and returns
  /// its exit code. Past [timeout] the process is stopped and this throws.
  Future<int> _run({
    required String executable,
    required List<String> arguments,
    required Map<String, String> environment,
    required String directory,
    required String? stdin,
    required List<String> lines,
    required Duration timeout,
  }) async {
    final process = await _processes.spawn(
      // [environment] already copies the bridge environment; inheriting it again
      // would restore the password variables removed from it.
      includeParentEnvironment: false,
      executable: executable,
      arguments: arguments,
      environment: environment,
      workingDirectory: directory,
      runInShell: io.Platform.isWindows,
      lifetime: const ProcessLifetime.endsWithBridge(sharedHelperArguments: <String>{}),
    );
    var exited = false;
    final exit = process.exitCode.whenComplete(() => exited = true);
    final stdout = process.stdout.transform(utf8.decoder).transform(const LineSplitter()).forEach(lines.add);
    final stderr = process.stderr.drain<void>();
    try {
      if (stdin != null) process.stdin.add(utf8.encode(stdin));
      await process.stdin.close();
    } on Object catch (error) {
      // A child that dies before reading its prompt fails on its exit code.
      Log.w("[opencode] summary stdin was not delivered: ${error.runtimeType}");
    }
    try {
      final (code, _, _) = await (exit, stdout, stderr).wait.timeout(timeout);
      return code;
    } on TimeoutException {
      Log.w("[opencode] ${arguments.first} did not finish within ${timeout.inSeconds} s; stopping it");
      throw TimeoutException("OpenCode summary did not finish", timeout);
    } finally {
      if (!exited) await _stop(process: process);
    }
  }

  Future<void> _stop({required SpawnedProcess process}) async {
    await _processes.signalGraceful(pid: process.pid);
    try {
      await process.exitCode.timeout(_killGrace);
    } on TimeoutException {
      await _processes.signalForce(pid: process.pid);
      await process.exitCode;
    }
  }
}
