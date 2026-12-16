import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:antigravity_plugin/antigravity_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/unused_host_processes.dart";

class const _UnusedCommands() implements CommandExecutor {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _VersionCommands({required final CommandResult result}) implements CommandExecutor {
  String? executable;
  List<String>? arguments;
  Map<String, String>? environment;
  Duration? timeout;

  @override
  Future<CommandResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    required Duration? timeout,
  }) async {
    this.executable = executable;
    this.arguments = List<String>.unmodifiable(arguments);
    this.environment = environment == null ? null : Map<String, String>.unmodifiable(environment);
    this.timeout = timeout;
    return result;
  }
}

class _AbortAfterInitializeSignal() implements StartAbortSignal {
  int _polls = 0;

  @override
  bool get isAborted => ++_polls >= 4;

  @override
  Future<void> get whenAborted => Completer<void>().future;
}

void main() {
  late FakeAcpProcess process;
  late List<AcpLaunchSpec> launchSpecs;
  late AntigravityAcpApi api;

  setUp(() {
    process = FakeAcpProcess();
    launchSpecs = [];
    api = AntigravityAcpApi(
      commands: const _UnusedCommands(),
      processes: const UnusedHostProcesses(),
      stderrInterceptor: AcpOutputInterceptor(
        maxLineBytes: 65536,
        consumeLine: const AntigravityStderrMapper().consumeLine,
      ),
      processFactory: (spec) async {
        launchSpecs.add(spec);
        return process;
      },
    );
  });
  tearDown(() => process.close());

  test("version runs only the bounded --version command and reads its semantic version", () async {
    const timeout = Duration(seconds: 1);
    final commands = _VersionCommands(
      result: const CommandResult(exitCode: 0, stdout: "${AntigravityRelease.agentVersion}\n", stderr: "ignored"),
    );
    api = AntigravityAcpApi(
      commands: commands,
      processes: const UnusedHostProcesses(),
      stderrInterceptor: AcpOutputInterceptor(maxLineBytes: 65536, consumeLine: ({required line}) => false),
      processFactory: (_) async => process,
    );

    final version = await api.version(
      binaryPath: "/runtime/antigravity",
      environment: const {"AGY_CLI_DISABLE_AUTO_UPDATE": "1"},
      timeout: timeout,
    );

    expect((version.exitCode, version.version), (0, AntigravityRelease.agentVersion));
    expect(commands.executable, "/runtime/antigravity");
    expect(commands.arguments, const ["--version"]);
    expect(commands.environment, const {"AGY_CLI_DISABLE_AUTO_UPDATE": "1"});
    expect(commands.timeout, timeout);
    expect(launchSpecs, isEmpty);
  });

  test("version rejects output whose first line is not a bare semantic version", () async {
    for (final output in [
      "",
      "Build label: 1.5.29\n",
      "1.5.29 private@example.com\n",
      "development build\n1.5.29\n",
    ]) {
      api = AntigravityAcpApi(
        commands: _VersionCommands(
          result: CommandResult(exitCode: 0, stdout: output, stderr: ""),
        ),
        processes: const UnusedHostProcesses(),
        stderrInterceptor: AcpOutputInterceptor(maxLineBytes: 65536, consumeLine: ({required line}) => false),
        processFactory: (_) async => process,
      );

      final version = await api.version(
        binaryPath: "/runtime/antigravity",
        environment: const {},
        timeout: const Duration(seconds: 1),
      );

      expect(version.version, isNull, reason: output);
    }
  });

  test("probe abort awaits and reaps a late spawn", () async {
    final spawn = Completer<AcpProcessHandle>();
    final spawning = Completer<void>();
    final abort = StartAbortController();
    api = AntigravityAcpApi(
      commands: const _UnusedCommands(),
      processes: const UnusedHostProcesses(),
      processFactory: (_) {
        spawning.complete();
        return spawn.future;
      },
      stderrInterceptor: AcpOutputInterceptor(maxLineBytes: 65536, consumeLine: ({required line}) => false),
    );
    var settled = false;
    final assertion = expectLater(
      api.initializeOnly(
        launchSpec: const AcpLaunchSpec(command: "/synthetic/agent", args: [], includeParentEnvironment: false),
        timeout: const Duration(seconds: 2),
        abortSignal: abort.signal,
      ),
      throwsA(isA<PluginStartAbortedException>()),
    ).then((_) => settled = true);
    await spawning.future;
    abort.abort();
    await Future<void>(() {});
    expect(settled, isFalse);
    spawn.complete(process);
    await assertion;
    expect(await process.exitCode, -15);
    expect(process.written, isEmpty);
  });

  Future<Map<String, dynamic>> waitForRequest({required String method}) async {
    for (var attempt = 0; attempt < 400; attempt++) {
      final frames = process.written.where((frame) => frame["method"] == method);
      if (frames.isNotEmpty) return frames.last;
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    throw StateError("agent never received $method");
  }

  Future<AntigravityInitializeDto> probe({required Duration timeout, required StartAbortSignal abortSignal}) =>
      api.initializeOnly(
        launchSpec: const AcpLaunchSpec(
          includeParentEnvironment: true,
          command: "/runtime/antigravity",
          args: [],
        ),
        timeout: timeout,
        abortSignal: abortSignal,
      );

  Map<String, dynamic> initializeResult() => {
    "protocolVersion": 1,
    "agentInfo": {"name": AntigravityIdentity.upstreamAgentName, "version": AntigravityRelease.agentVersion},
    "agentCapabilities": {
      "loadSession": true,
      "sessionCapabilities": {
        "resume": <String, dynamic>{},
        "close": <String, dynamic>{},
        "list": <String, dynamic>{},
      },
      "auth": {"logout": <String, dynamic>{}},
    },
    "authMethods": [
      {"id": "oauth-personal", "name": "Log in with Google"},
    ],
  };

  test("runs initialize-only and cleans up without authenticating", () async {
    final probing = probe(timeout: const Duration(seconds: 2), abortSignal: StartAbortSignal.never);
    final initialize = await waitForRequest(method: "initialize");
    expect((initialize["params"] as Map)["clientInfo"], {
      "name": "zed",
      "title": "Sesori Bridge (Zed compatibility)",
      "version": bridgeVersion,
    });
    process.emit({"jsonrpc": "2.0", "id": initialize["id"], "result": initializeResult()});

    final result = await probing;
    expect(launchSpecs.single.command, "/runtime/antigravity");
    expect(
      (result.agentInfo?.name, result.authMethods?.single.id),
      (AntigravityIdentity.upstreamAgentName, "oauth-personal"),
    );
    expect(process.written.where((frame) => frame["method"] == "authenticate"), isEmpty);
    expect(await process.exitCode, -15);
  });

  test("surfaces malformed initialize data and cleans up", () async {
    final probing = probe(timeout: const Duration(seconds: 2), abortSignal: StartAbortSignal.never);
    final initialize = await waitForRequest(method: "initialize");
    process.emit({
      "jsonrpc": "2.0",
      "id": initialize["id"],
      "result": {...initializeResult(), "protocolVersion": "invalid"},
    });
    await expectLater(probing, throwsA(isA<FormatException>()));
    expect(await process.exitCode, -15);
  });

  test("bounds an unresponsive initialize request", () async {
    final probing = probe(timeout: const Duration(milliseconds: 250), abortSignal: StartAbortSignal.never);
    await waitForRequest(method: "initialize");
    await expectLater(probing, throwsA(isA<TimeoutException>()));
    expect(await process.exitCode, -15);
  });

  test("aborts an in-flight initialize and cleans up", () async {
    final controller = StartAbortController();
    final probing = probe(timeout: const Duration(seconds: 2), abortSignal: controller.signal);
    await waitForRequest(method: "initialize");
    controller.abort();
    await expectLater(probing, throwsA(isA<PluginStartAbortedException>()));
    expect(await process.exitCode, -15);
  });

  test("rechecks cancellation after initialize completes", () async {
    final probing = probe(
      timeout: const Duration(seconds: 2),
      abortSignal: _AbortAfterInitializeSignal(),
    );
    final initialize = await waitForRequest(method: "initialize");
    process.emit({"jsonrpc": "2.0", "id": initialize["id"], "result": initializeResult()});
    await expectLater(probing, throwsA(isA<PluginStartAbortedException>()));
    expect(await process.exitCode, -15);
  });

  test("preserves process-exit context and cleans up", () async {
    final probing = probe(timeout: const Duration(seconds: 2), abortSignal: StartAbortSignal.never);
    await waitForRequest(method: "initialize");
    process.exit(23);
    await expectLater(
      probing,
      throwsA(isA<AcpRpcException>().having((error) => error.message, "message", contains("23"))),
    );
    expect(await process.exitCode, 23);
  });
}
