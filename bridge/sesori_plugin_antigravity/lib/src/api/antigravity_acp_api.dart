import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../foundation/antigravity_identity.dart";
import "antigravity_login_process.dart";
import "models/antigravity_initialize_dto.dart";
import "models/antigravity_version_dto.dart";

/// Layer-1 process boundary for the official Antigravity CLI.
class AntigravityAcpApi({
  required final AcpProcessFactory _processFactory,
  required final AcpOutputInterceptor _stderrInterceptor,
  required final CommandExecutor _commands,
  required final HostProcessService _processes,
  final Duration _loginKillGrace = const Duration(seconds: 5),
}) {
  /// Reads the official semantic version without starting ACP or initializing state.
  Future<AntigravityVersionDto> version({
    required String binaryPath,
    required Map<String, String> environment,
    required Duration timeout,
  }) async {
    final command = await _commands.run(
      executable: binaryPath,
      arguments: const ["--version"],
      workingDirectory: null,
      environment: environment,
      timeout: timeout,
    );
    return AntigravityVersionDto(
      exitCode: command.exitCode,
      version: _parseVersion(output: command.stdout),
    );
  }

  /// Spawns `antigravity acp --login` for one sign-in attempt.
  Future<AntigravityLoginProcess> startLogin({
    required String binaryPath,
    required List<String> arguments,
    required Map<String, String> environment,
  }) async {
    final process = await _processes.spawn(
      executable: binaryPath,
      arguments: arguments,
      environment: environment,
      workingDirectory: null,
      runInShell: false,
      includeParentEnvironment: false,
      lifetime: const ProcessLifetime.endsWithBridge(sharedHelperArguments: {}),
    );
    // A broken pipe surfaces here; the exit code reports the failure itself.
    unawaited(
      process.stdin.done.catchError(
        (Object error, StackTrace stackTrace) => Log.w("[antigravity] login stdin closed", error, stackTrace),
      ),
    );
    return AntigravityLoginProcess(process: process, processes: _processes, killGrace: _loginKillGrace);
  }

  Future<AntigravityInitializeDto> initializeOnly({
    required AcpLaunchSpec launchSpec,
    required Duration timeout,
    required StartAbortSignal abortSignal,
  }) async {
    final deadline = Stopwatch()..start();
    _throwIfAborted(abortSignal: abortSignal);
    final client = AcpStdioClient(
      launchSpec: launchSpec,
      processFactory: _processFactory,
      logTag: "antigravity-probe",
      stderrInterceptor: _stderrInterceptor,
    );
    final connecting = client.connect();
    final connected = connecting.then<AsyncError?>((_) => null, onError: AsyncError.new);
    try {
      await _awaitPhase(
        operation: connecting,
        timeout: timeout,
        deadline: deadline,
        abortSignal: abortSignal,
      );
      final initialized = await _awaitPhase(
        operation: AcpAgentApi(client: client).initializeOnly(
          clientIdentity: AntigravityIdentity.acpClientIdentity,
          formElicitation: false,
          capabilityMeta: null,
          timeout: _remaining(timeout: timeout, deadline: deadline),
        ),
        timeout: timeout,
        deadline: deadline,
        abortSignal: abortSignal,
      );
      final result = AntigravityInitializeDto.fromJson(initialized.raw);
      _throwIfAborted(abortSignal: abortSignal);
      return result;
    } finally {
      await client.dispose();
      // A cancelled runtime probe must also reap an already-started late spawn.
      await connected;
    }
  }

  Future<T> _awaitPhase<T>({
    required Future<T> operation,
    required Duration timeout,
    required Stopwatch deadline,
    required StartAbortSignal abortSignal,
  }) {
    _throwIfAborted(abortSignal: abortSignal);
    final remaining = _remaining(timeout: timeout, deadline: deadline);
    return Future.any<T>([
      operation,
      abortSignal.whenAborted.then<T>((_) => throw const PluginStartAbortedException()),
    ]).timeout(
      remaining,
      onTimeout: () => throw TimeoutException("Antigravity ACP initialize probe exceeded its deadline"),
    );
  }

  String? _parseVersion({required String output}) {
    final firstLine = output.trimLeft().split("\n").first.trim();
    return SemanticVersion.tryParse(value: firstLine) == null ? null : firstLine;
  }

  Duration _remaining({required Duration timeout, required Stopwatch deadline}) {
    final remaining = timeout - deadline.elapsed;
    if (remaining <= Duration.zero) {
      throw TimeoutException("Antigravity ACP initialize probe exceeded its deadline");
    }
    return remaining;
  }

  void _throwIfAborted({required StartAbortSignal abortSignal}) {
    if (abortSignal.isAborted) throw const PluginStartAbortedException();
  }
}
