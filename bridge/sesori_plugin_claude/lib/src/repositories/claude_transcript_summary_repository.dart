import "dart:async";
import "dart:convert";
import "dart:io" as io;

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../api/claude_process_factory.dart";
import "../api/claude_process_launch.dart";
import "../api/models/claude_stream_message.dart";

/// Starts a short-lived Claude command child.
typedef ClaudeCommandSpawner = Future<ClaudeProcessHandle> Function({required ClaudeProcessLaunch launch});

/// The environment a launch on an account runs with (null: the computer's login).
typedef ClaudeLaunchEnvironment = Future<Map<String, String>> Function({required String? accountId});

/// Runs one headless `claude -p` turn for a transcript summary, outside every
/// session: no tools, no MCP servers, no hooks, nothing saved to disk.
class ClaudeTranscriptSummaryRepository({
  required final ClaudeCommandSpawner _spawn,
  required final ClaudeLaunchEnvironment _launchEnvironment,
  required final String _binaryPath,
}) {
  static const _operation = "summarizeTranscript";
  static const _killGrace = Duration(seconds: 5);

  /// Verified live on Claude Code 2.1.348: the prompt is read from stdin, the
  /// single JSON result carries `is_error`, and no transcript is written.
  static const List<String> arguments = [
    "-p",
    "--output-format", "json",
    "--no-session-persistence",
    // An empty list turns every built-in tool off.
    "--tools", "",
    // With no `--mcp-config`, this loads no MCP server at all.
    "--strict-mcp-config",
    "--disable-slash-commands",
    "--settings", '{"disableAllHooks":true}',
  ];

  Future<String> summarize({required String prompt, required String? accountId, required Duration timeout}) async {
    final environment = await _launchEnvironment(accountId: accountId);
    final directory = await io.Directory.systemTemp.createTemp("sesori-summary-");
    final started = DateTime.now();
    try {
      final process = await _spawn(
        launch: ClaudeProcessLaunch(
          binaryPath: _binaryPath,
          arguments: arguments,
          workingDirectory: directory.path,
          environment: environment,
        ),
      );
      final output = await _run(process: process, prompt: prompt, timeout: timeout);
      final reply = _reply(output: output);
      Log.d(
        "[claude] summary finished: prompt ${prompt.length} chars, reply ${reply.length} chars, "
        "${DateTime.now().difference(started).inMilliseconds} ms",
      );
      return reply;
    } finally {
      await directory.delete(recursive: true);
    }
  }

  /// The child's stdout once it exits with code 0.
  Future<String> _run({required ClaudeProcessHandle process, required String prompt, required Duration timeout}) async {
    var exited = false;
    final exit = process.exitCode.whenComplete(() => exited = true);
    final stdout = process.stdout.transform(utf8.decoder).join();
    final stderr = process.stderr.drain<void>();
    try {
      process.stdin.add(utf8.encode(prompt));
      await process.stdin.close();
    } on Object catch (error) {
      // A child that dies before reading its prompt fails on its exit code below.
      Log.w("[claude] summary prompt was not delivered: ${error.runtimeType}");
    }
    try {
      final (code, output, _) = await (exit, stdout, stderr).wait.timeout(timeout);
      if (code != 0) {
        throw PluginOperationException(operation: _operation, message: "Claude Code exited with code $code");
      }
      return output;
    } on TimeoutException {
      Log.w("[claude] summary did not finish within ${timeout.inSeconds} s; stopping it");
      throw TimeoutException("Claude Code summary did not finish", timeout);
    } finally {
      if (!exited) await _stop(process: process);
    }
  }

  Future<void> _stop({required ClaudeProcessHandle process}) async {
    process.kill();
    try {
      await process.exitCode.timeout(_killGrace);
    } on TimeoutException {
      process.kill(io.ProcessSignal.sigkill);
      await process.exitCode;
    }
  }

  String _reply({required String output}) {
    final message = ClaudeStreamMessage.parse(jsonDecodeMap(output));
    if (message case ClaudeResultMessage(isError: false, subtype: ClaudeResultSubtype.success, :final result?)) {
      final reply = result.trim();
      if (reply.isNotEmpty) return reply;
    }
    throw const PluginOperationException(operation: _operation, message: "Claude Code returned no reply");
  }
}
