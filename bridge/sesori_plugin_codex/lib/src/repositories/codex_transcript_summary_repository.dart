import "dart:async";
import "dart:convert";
import "dart:io" as io;

import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/models/codex_mcp_list_entry_dto.dart";

/// The environment a Codex process on an account runs with (null: the
/// computer's own login).
typedef CodexLaunchEnvironment = Future<Map<String, String>> Function({required String? accountId});

/// Runs one headless `codex exec` turn for a transcript summary, outside the
/// app-server and its threads: no tools, no MCP servers, no rollout saved.
class CodexTranscriptSummaryRepository({
  required final HostProcessService _processes,
  required final String _executable,
  required final CodexLaunchEnvironment _launchEnvironment,
}) {
  static const _operation = "summarizeTranscript";
  static const _killGrace = Duration(seconds: 5);
  static const _replyFileName = "reply.txt";

  /// Tool features to turn off. Each exists from 0.139.0 (the oldest PATH
  /// Codex the bridge accepts) through 0.178.0; Codex refuses an unknown one.
  static const List<String> disabledFeatures = [
    "shell_tool",
    "unified_exec",
    "apps",
    "plugins",
    "image_generation",
    "multi_agent",
    "computer_use",
    "browser_use",
    "in_app_browser",
    "goals",
    "tool_suggest",
  ];

  /// Verified live on Codex 0.177.3: `-` reads the prompt from stdin,
  /// `--ephemeral` writes no session file, and a failed turn exits non-zero.
  /// Each configured MCP server is turned off by name, because overriding
  /// `mcp_servers` as a whole keeps the user's servers.
  static List<String> execArguments({required List<String> mcpServerNames, required String replyPath}) => [
    "exec",
    "--ephemeral",
    "--skip-git-repo-check",
    "--sandbox", "read-only",
    "--color", "never",
    // Unquoted values: Codex reads a value that is not TOML as a string.
    "-c", "approval_policy=never",
    "-c", "web_search=disabled",
    for (final feature in disabledFeatures) ...["--disable", feature],
    for (final name in mcpServerNames) ...["-c", "mcp_servers.$name.enabled=false"],
    "--output-last-message", replyPath,
    "-",
  ];

  static const List<String> mcpListArguments = ["mcp", "list", "--json"];

  Future<String> summarize({required String prompt, required String? accountId, required Duration timeout}) async {
    final deadline = DateTime.now().add(timeout);
    final environment = await _launchEnvironment(accountId: accountId);
    final directory = await io.Directory.systemTemp.createTemp("sesori-summary-");
    try {
      final servers = await _run(
        arguments: mcpListArguments,
        environment: environment,
        directory: directory.path,
        stdin: null,
        deadline: deadline,
        timeout: timeout,
      );
      final names = switch (jsonDecode(servers)) {
        final List<Object?> entries => [
          for (final entry in entries)
            if (entry case final Map<String, dynamic> json) CodexMcpListEntryDto.fromJson(json).name,
        ],
        _ => throw const PluginOperationException(operation: _operation, message: "codex mcp list printed no list"),
      };
      final replyPath = p.join(directory.path, _replyFileName);
      await _run(
        arguments: execArguments(mcpServerNames: names, replyPath: replyPath),
        environment: environment,
        directory: directory.path,
        stdin: prompt,
        deadline: deadline,
        timeout: timeout,
      );
      final replyFile = io.File(replyPath);
      final reply = replyFile.existsSync() ? (await replyFile.readAsString()).trim() : "";
      if (reply.isEmpty) {
        throw const PluginOperationException(operation: _operation, message: "Codex returned no reply");
      }
      Log.d(
        "[codex] summary finished: prompt ${prompt.length} chars, reply ${reply.length} chars, "
        "${names.length} MCP servers off",
      );
      return reply;
    } finally {
      await directory.delete(recursive: true);
    }
  }

  /// Runs one command to a zero exit and returns its stdout.
  Future<String> _run({
    required List<String> arguments,
    required Map<String, String> environment,
    required String directory,
    required String? stdin,
    required DateTime deadline,
    required Duration timeout,
  }) async {
    final left = deadline.difference(DateTime.now());
    if (left <= Duration.zero) throw TimeoutException("Codex summary did not finish", timeout);
    final process = await _processes.spawn(
      includeParentEnvironment: true,
      executable: _executable,
      arguments: arguments,
      environment: environment,
      workingDirectory: directory,
      runInShell: io.Platform.isWindows,
      lifetime: const ProcessLifetime.endsWithBridge(sharedHelperArguments: <String>{}),
    );
    var exited = false;
    final exit = process.exitCode.whenComplete(() => exited = true);
    final stdout = process.stdout.transform(utf8.decoder).join();
    final stderr = process.stderr.drain<void>();
    try {
      if (stdin != null) process.stdin.add(utf8.encode(stdin));
      await process.stdin.close();
    } on Object catch (error) {
      // A child that dies before reading its prompt fails on its exit code below.
      Log.w("[codex] summary stdin was not delivered: ${error.runtimeType}");
    }
    try {
      final (code, output, _) = await (exit, stdout, stderr).wait.timeout(left);
      if (code != 0) {
        throw PluginOperationException(
          operation: _operation,
          message: "codex ${arguments.first} exited with code $code",
        );
      }
      return output;
    } on TimeoutException {
      Log.w("[codex] summary did not finish within ${timeout.inSeconds} s; stopping it");
      throw TimeoutException("Codex summary did not finish", timeout);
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
