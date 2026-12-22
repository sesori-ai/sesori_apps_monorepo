import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show CommandExecutor;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginOperationException;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../hermes_binary.dart";
import "../models/hermes_gateway_dto.dart";
import "hermes_gateway_api.dart" show HermesGatewayException;

/// Hermes CLI and ACP operations.
class HermesAcpApi({
  required final String _binaryPath,
  required final AcpProcessFactory _processFactory,
  required final CommandExecutor _commandExecutor,
  required final Map<String, String> _environment,
}) {
  static const String _sessionSetModel = "session/set_model";
  AcpStdioClient? _scratchClient;
  bool _disposed = false;

  Future<void> openScratch({
    required String cwd,
    required Duration timeout,
  }) async {
    if (_disposed) throw StateError("HermesAcpApi is disposed");
    if (_scratchClient != null) throw StateError("Hermes scratch ACP lease is already open");
    final stopwatch = Stopwatch()..start();
    final client = AcpStdioClient(
      launchSpec: HermesBinary.launchSpec(
        binary: _binaryPath,
        cwd: cwd,
        environment: const {},
      ),
      processFactory: _processFactory,
      logTag: "hermes-catalog",
    );
    _scratchClient = client;
    await client.connect().timeout(_remaining(timeout: timeout, stopwatch: stopwatch));
    // Same stock handshake as the live plugin: no capability meta, and the
    // first non-terminal auth method (Hermes advertises its configured provider
    // first, then an interactive terminal setup the bridge cannot complete).
    await AcpAgentApi(client: client).initialize(
      clientIdentity: acpDefaultClientIdentity,
      formElicitation: false,
      capabilityMeta: null,
      authMethodId: null,
      authMethodAllowlist: null,
      timeout: _remaining(timeout: timeout, stopwatch: stopwatch),
    );
  }

  Future<AcpNewSessionResult> newScratchSession({
    required String cwd,
    required Duration timeout,
  }) => AcpAgentApi(client: _openScratchClient()).newSession(cwd: cwd, sesoriMcp: null, meta: null, timeout: timeout);

  Future<void> setModel({
    required AcpStdioClient liveClient,
    required String sessionId,
    required String modelId,
    required Duration timeout,
  }) async {
    await liveClient.request(
      method: _sessionSetModel,
      params: {"sessionId": sessionId, "modelId": modelId},
      timeout: timeout,
    );
  }

  Future<void> settleScratch({required Duration timeout}) async {
    final client = _scratchClient;
    _scratchClient = null;
    if (client == null) return;
    final processExit = client.processExit;
    await client.dispose(gracefulTimeout: timeout);
    await processExit.timeout(timeout);
  }

  Future<void> deletePersistedSession({
    required String sessionId,
    required Duration timeout,
  }) async {
    final result = await _commandExecutor.run(
      executable: _binaryPath,
      arguments: ["sessions", "delete", sessionId, "--yes"],
      workingDirectory: null,
      environment: _environment,
      timeout: timeout,
    );
    if (result.exitCode == 0) return;
    // Empty ACP discovery sessions may never be persisted by Hermes. 0.21.6
    // through at least 1.0.0 print the "No session" form.
    final stdout = result.stdout.trim();
    if (result.exitCode == 1 &&
        (stdout == "No session '$sessionId'. Run: hermes sessions list to find the id." ||
            stdout == "Session '$sessionId' not found.") &&
        result.stderr.trim().isEmpty) {
      Log.d("[hermes] Discovery session $sessionId is already absent; persisted cleanup is complete");
      return;
    }
    final diagnostics = "${result.stderr.trim()}\n${result.stdout.trim()}".trim();
    throw PluginOperationException(
      operation: "hermes sessions delete",
      message: "Hermes exited with code ${result.exitCode}: $diagnostics",
    );
  }

  /// Finds the running gateway; without `--start` it never starts one. A
  /// refusal is part of the reply, so the exit code adds nothing.
  Future<HermesGatewayAttachDto> attachGateway({required Duration timeout}) async {
    final result = await _commandExecutor.run(
      executable: _binaryPath,
      arguments: const ["gateway", "attach", "--json"],
      workingDirectory: null,
      environment: _environment,
      timeout: timeout,
    );
    try {
      return HermesGatewayAttachDto.fromJson(jsonDecodeMap(result.stdout));
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        HermesGatewayException(
          message: "unreadable attach reply (exit code ${result.exitCode}, ${error.runtimeType})",
          cause: error,
        ),
        stackTrace,
      );
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await settleScratch(timeout: const Duration(seconds: 5));
  }

  AcpStdioClient _openScratchClient() {
    final client = _scratchClient;
    if (client == null || !client.isConnected) {
      throw StateError("Hermes scratch ACP lease is not open");
    }
    return client;
  }

  Duration _remaining({required Duration timeout, required Stopwatch stopwatch}) {
    final remaining = timeout - stopwatch.elapsed;
    if (remaining <= Duration.zero) {
      throw TimeoutException("Hermes scratch ACP lease exceeded its operation deadline");
    }
    return remaining;
  }
}
