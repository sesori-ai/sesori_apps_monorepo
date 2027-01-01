import "dart:async";
import "dart:convert";
import "dart:io";

import "package:acp_plugin/acp_testing.dart";
import "package:antigravity_plugin/antigravity_plugin.dart";
import "package:http/http.dart" as http;
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

const _target = PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64);

class _Store({required final _Store? parent}) implements HostJsonStore {
  final scopes = <String>[];

  _Store get _root => parent ?? this;

  @override
  HostJsonStore scope({required String directoryName}) {
    _root.scopes.add(directoryName);
    return _Store(parent: _root);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _HelperProcess({required final int status, final String stdoutText = "", final Future<int>? pendingExit})
    implements SpawnedProcess {
  @override
  int get pid => 1;
  @override
  Stream<List<int>> get stdout => Stream.value(utf8.encode(stdoutText));
  @override
  Stream<List<int>> get stderr => const Stream.empty();
  @override
  Future<int> get exitCode => pendingExit ?? Future<int>.value(status);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AgentInput({
  required final FakeAcpProcess process,
  required final Map<String, dynamic> initialize,
  required final bool respondToInitialize,
}) extends CapturingIOSink {
  @override
  void add(List<int> data) {
    super.add(data);
    final frame = frames.last;
    switch (frame["method"]) {
      case "initialize":
        if (respondToInitialize) {
          process.emit({"jsonrpc": "2.0", "id": frame["id"], "result": initialize});
        }
      default:
        fail("Descriptor startup must only initialize ACP: ${frame["method"]}");
    }
  }
}

class _AgentProcess({
  required final Map<String, dynamic> initialize,
  required final bool respondToInitialize,
  @override required final int pid,
}) implements SpawnedProcess {
  final FakeAcpProcess process = FakeAcpProcess();
  @override
  late final stdin = _AgentInput(
    process: process,
    initialize: initialize,
    respondToInitialize: respondToInitialize,
  );
  @override
  Stream<List<int>> get stdout => process.stdout;
  @override
  Stream<List<int>> get stderr => process.stderr;
  @override
  Future<int> get exitCode => process.exitCode;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Launch({
  required final String executable,
  required final List<String> arguments,
  required final Map<String, String> environment,
  required final String? workingDirectory,
  required final bool includeParentEnvironment,
});

class _Processes({
  required final String binaryPath,
  required final Map<String, dynamic> initialize,
  required final bool respondToInitialize,
  final String versionOutput = "${AntigravityRelease.agentVersion}\n",
  final Completer<int>? versionExit,
}) implements HostProcessService {
  final launches = <_Launch>[];
  final agents = <_AgentProcess>[];

  @override
  Future<SpawnedProcess> spawn({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    required bool runInShell,
    required bool includeParentEnvironment,
    required ProcessLifetime lifetime,
  }) async {
    launches.add(
      _Launch(
        executable: executable,
        arguments: List<String>.unmodifiable(arguments),
        environment: Map<String, String>.unmodifiable(environment ?? const {}),
        workingDirectory: workingDirectory,
        includeParentEnvironment: includeParentEnvironment,
      ),
    );
    if (arguments case ["--version"]) {
      return _HelperProcess(status: 0, stdoutText: versionOutput, pendingExit: versionExit?.future);
    }
    if (p.basename(executable) != p.basename(binaryPath)) return _HelperProcess(status: 0);
    final agent = _AgentProcess(
      initialize: initialize,
      respondToInitialize: respondToInitialize,
      pid: agents.length + 10,
    );
    agents.add(agent);
    return agent;
  }

  @override
  Future<SignalResult> signalGraceful({required int pid}) async {
    if (pid == 1) {
      if (versionExit case final exit? when !exit.isCompleted) exit.complete(143);
    } else {
      agents.singleWhere((agent) => agent.pid == pid).process.kill();
    }
    return _signal(pid: pid, signal: ShutdownSignal.graceful);
  }

  @override
  Future<SignalResult> signalForce({required int pid}) async {
    if (pid == 1) {
      if (versionExit case final exit? when !exit.isCompleted) exit.complete(137);
    } else {
      agents.singleWhere((agent) => agent.pid == pid).process.kill(ProcessSignal.sigkill);
    }
    return _signal(pid: pid, signal: ShutdownSignal.force);
  }

  SignalResult _signal({required int pid, required ShutdownSignal signal}) => SignalResult(
    pid: pid,
    requestedSignal: signal,
    deliveredSignal: signal == ShutdownSignal.force ? ProcessSignal.sigkill : ProcessSignal.sigterm,
    wasRequested: true,
    attemptedAt: DateTime.now(),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Host({
  @override required final PluginConfig config,
  @override required final String stateDirectory,
  @override required final Map<String, String> environment,
  @override required final HostProcessService processes,
  @override required final HostJsonStore store,
  @override required final StartAbortSignal startAborted,
}) implements PluginHost {
  @override
  String? provisionedRuntimePath;
  @override
  ServerClock get clock => const ServerClock();
  @override
  SesoriMcpAccess get sesoriMcp => RecordingSesoriMcpAccess(enabled: false);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DownloadHttp({required final Object failure}) extends http.BaseClient {
  bool closed = false;
  int requests = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests++;
    return Future.error(failure);
  }

  @override
  void close() {
    closed = true;
    super.close();
  }
}

Map<String, dynamic> _initialize() =>
    jsonDecode(File("test/fixtures/synthetic_current_initialize.json").readAsStringSync()) as Map<String, dynamic>;

String _writeBinary({required Directory directory}) {
  final binary = p.join(directory.path, AntigravityRelease.binaryFileName(target: _target));
  File(binary).writeAsStringSync("synthetic antigravity identity");
  return binary;
}

Directory _managedDirectory({required Directory state}) => Directory(
  p.join(state.path, AntigravityIdentity.pluginId, AntigravityRelease.registryPackageVersion),
)..createSync(recursive: true);

File _token({required Directory state}) =>
    File(p.join(state.path, "profile", "antigravity-cli", "antigravity-oauth-token"));

Future<void> _settle() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late Directory state;
  late Directory runtime;
  late String binary;
  late _Processes processes;
  late _Store store;

  setUp(() {
    state = Directory(Directory.systemTemp.createTempSync("antigravity-descriptor-state-").resolveSymbolicLinksSync());
    runtime = Directory(
      Directory.systemTemp.createTempSync("antigravity-descriptor-runtime-").resolveSymbolicLinksSync(),
    );
    binary = _writeBinary(directory: runtime);
    processes = _Processes(binaryPath: binary, initialize: _initialize(), respondToInitialize: true);
    store = _Store(parent: null);
  });

  tearDown(() async {
    for (final agent in processes.agents) {
      await agent.process.close();
    }
    state.deleteSync(recursive: true);
    runtime.deleteSync(recursive: true);
  });

  AntigravityPluginDescriptor descriptorWithTimeout({
    required Duration timeout,
    required Duration versionProbeTimeout,
    PlatformTarget target = _target,
    http.Client Function()? download,
  }) => AntigravityPluginDescriptor(
    target: target,
    launchDirectory: "/synthetic/worktree",
    runtimeDownloadHttpClientFactory: download ?? () => throw StateError("Runtime download was not expected"),
    operationTimeout: timeout,
    versionProbeTimeout: versionProbeTimeout,
    connectBudget: const Duration(seconds: 2),
  );

  AntigravityPluginDescriptor descriptor() =>
      descriptorWithTimeout(timeout: const Duration(seconds: 2), versionProbeTimeout: const Duration(seconds: 10));

  PluginConfig config({required String? bin}) => PluginConfig(values: {AntigravityPluginDescriptor.binOption: bin});

  test("defers history imports while a turn runs", () {
    expect(descriptor().replaysHistoryDuringTurn, isFalse);
  });

  test("gives its sessions Sesori's tools, so Sesori and its agents can run on it", () {
    expect(descriptor().injectsSesoriTools, isTrue);
  });

  test("inspection validates the explicit version without starting ACP or reading token contents", () async {
    final candidate = descriptor();
    final missing = await candidate.inspectSetup(
      config: config(bin: p.join(state.path, AntigravityRelease.posixBinaryFileName)),
      processes: processes,
      environment: const {},
      stateDirectory: state.path,
    );
    expect(missing, isA<PluginSetupRuntimeMissing>());
    expect(processes.launches, isEmpty);
    expect(state.listSync(), isEmpty);

    final noToken = await candidate.inspectSetup(
      config: config(bin: binary),
      processes: processes,
      environment: {"GOOGLE_API_KEY": "ambient"},
      stateDirectory: state.path,
    );
    expect(noToken, isA<PluginSetupAuthenticationRequired>());
    final token = _token(state: state);
    token.parent.createSync(recursive: true);
    token.writeAsStringSync("synthetic-not-json-token-content");
    expect(
      await candidate.inspectSetup(
        config: config(bin: binary),
        processes: processes,
        environment: const {},
        stateDirectory: state.path,
      ),
      const PluginSetupReady.versioned(runtimeVersion: AntigravityRelease.agentVersion, newerRuntimeVersion: null),
    );
    expect(token.readAsStringSync(), "synthetic-not-json-token-content");
    expect(processes.launches, hasLength(2));
    expect(processes.launches.map((launch) => launch.arguments), everyElement(const ["--version"]));
    expect(processes.launches.every((launch) => !launch.includeParentEnvironment), isTrue);
    expect(processes.launches.every((launch) => !launch.environment.containsKey("GOOGLE_API_KEY")), isTrue);
    expect(processes.agents, isEmpty);
    expect(store.scopes, isEmpty);
  });

  test("macOS x64 inspects missing, explicit and managed binaries without preparing a profile", () async {
    final candidate = descriptorWithTimeout(
      target: const PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.x64),
      timeout: const Duration(seconds: 2),
      versionProbeTimeout: const Duration(seconds: 10),
    );
    expect(
      await candidate.inspectSetup(
        config: config(bin: null),
        processes: processes,
        environment: {"PATH": runtime.path},
        stateDirectory: state.path,
      ),
      isA<PluginSetupRuntimeMissing>(),
      reason: "PATH is never searched",
    );
    expect(processes.launches, isEmpty);

    final explicit = await candidate.inspectSetup(
      config: config(bin: binary),
      processes: processes,
      environment: const {},
      stateDirectory: state.path,
    );
    expect(explicit, isA<PluginSetupAuthenticationRequired>());
    expect(explicit.runtimeVersion, AntigravityRelease.agentVersion);
    expect(state.listSync(), isEmpty);

    final managed = _writeBinary(directory: _managedDirectory(state: state));
    expect(
      await candidate.inspectSetup(
        config: config(bin: null),
        processes: processes,
        environment: const {},
        stateDirectory: state.path,
      ),
      isA<PluginSetupAuthenticationRequired>(),
    );
    expect(processes.launches.map((launch) => launch.executable), [binary, managed]);
    expect(processes.launches.map((launch) => launch.arguments), everyElement(const ["--version"]));
    expect(processes.launches.every((launch) => !launch.includeParentEnvironment), isTrue);
    expect(processes.agents, isEmpty);
    expect(store.scopes, isEmpty);
    expect(Directory(p.join(state.path, "profile")).existsSync(), isFalse);
  });

  test("an explicit runtime with another version is unavailable without starting ACP", () async {
    processes = _Processes(
      binaryPath: binary,
      initialize: _initialize(),
      respondToInitialize: true,
      versionOutput: "1.5.2\n",
    );

    final status = await descriptor().inspectSetup(
      config: config(bin: binary),
      processes: processes,
      environment: const {},
      stateDirectory: state.path,
    );

    expect(status, isA<PluginSetupUnavailable>());
    expect(status.actionHint, contains(AntigravityRelease.agentVersion));
    expect(processes.launches.single.arguments, const ["--version"]);
    expect(processes.agents, isEmpty);
  });

  test("a hanging setup version command uses the short probe budget", () async {
    final versionExit = Completer<int>();
    processes = _Processes(
      binaryPath: binary,
      initialize: _initialize(),
      respondToInitialize: true,
      versionExit: versionExit,
    );
    final elapsed = Stopwatch()..start();

    final status =
        await descriptorWithTimeout(
          timeout: const Duration(seconds: 5),
          versionProbeTimeout: const Duration(milliseconds: 20),
        ).inspectSetup(
          config: config(bin: binary),
          processes: processes,
          environment: const {},
          stateDirectory: state.path,
        );

    expect(status, isA<PluginSetupUnknown>());
    expect(elapsed.elapsed, lessThan(const Duration(seconds: 1)));
    expect(versionExit.isCompleted, isTrue);
    expect(processes.agents, isEmpty);
  });

  test("a managed runtime that cannot be probed blocks install as unknown", () async {
    _writeBinary(directory: _managedDirectory(state: state));
    final versionExit = Completer<int>();
    processes = _Processes(
      binaryPath: binary,
      initialize: _initialize(),
      respondToInitialize: true,
      versionExit: versionExit,
    );

    final status =
        await descriptorWithTimeout(
          timeout: const Duration(seconds: 5),
          versionProbeTimeout: const Duration(milliseconds: 20),
        ).inspectSetup(
          config: config(bin: null),
          processes: processes,
          environment: const {},
          stateDirectory: state.path,
        );

    expect(status, isA<PluginSetupManagedInstallBlockedUnknown>());
    expect(status.actionHint, isNot(contains("Reinstall")));
    expect(versionExit.isCompleted, isTrue);
    expect(processes.agents, isEmpty);
  });

  test("managed install is advertised only for supported targets without an explicit override", () async {
    final candidate = descriptor();
    expect(candidate.managementCapabilities(config: config(bin: null)), contains(PluginControlCapability.install));
    expect(
      candidate.managementCapabilities(config: config(bin: binary)),
      allOf(contains(PluginControlCapability.authentication), isNot(contains(PluginControlCapability.install))),
    );
    final missing = await candidate.inspectSetup(
      config: config(bin: null),
      processes: processes,
      environment: const {},
      stateDirectory: state.path,
    );
    expect(missing, isA<PluginSetupRuntimeMissing>());
    expect(
      missing.actionHint,
      allOf(
        contains("proprietary"),
        contains("https://antigravity.google/terms"),
        contains("https://antigravity.google/docs/"),
      ),
    );

    Directory(p.join(state.path, AntigravityIdentity.pluginId, "0.9.0")).createSync(recursive: true);
    expect(
      await candidate.needsManagedRuntimeUpgrade(
        config: config(bin: null),
        processes: processes,
        environment: {"PATH": runtime.path},
        stateDirectory: state.path,
      ),
      isTrue,
      reason: "An antigravity on PATH never blocks the managed upgrade",
    );
    expect(
      await candidate.needsManagedRuntimeUpgrade(
        config: config(bin: binary),
        processes: processes,
        environment: const {},
        stateDirectory: state.path,
      ),
      isFalse,
    );

    final macX64 = descriptorWithTimeout(
      target: const PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.x64),
      timeout: const Duration(seconds: 2),
      versionProbeTimeout: const Duration(seconds: 10),
    );
    expect(macX64.managementCapabilities(config: config(bin: null)), contains(PluginControlCapability.install));
    expect(
      macX64.managementCapabilities(config: config(bin: binary)),
      isNot(contains(PluginControlCapability.install)),
    );
  });

  test("an invalid managed runtime retains both disclosure URLs before installation", () async {
    Directory(p.join(_managedDirectory(state: state).path, AntigravityRelease.posixBinaryFileName)).createSync();
    final status = await descriptor().inspectSetup(
      config: config(bin: null),
      processes: processes,
      environment: const {},
      stateDirectory: state.path,
    );
    expect(status, isA<PluginSetupUnavailable>());
    expect(
      status.actionHint,
      allOf(
        contains("proprietary"),
        contains("https://antigravity.google/terms"),
        contains("https://antigravity.google/docs/"),
      ),
    );
    expect(processes.launches, isEmpty);
    expect(store.scopes, isEmpty);
  });

  test("explicit override prevents download and managed download failures stay plugin-local", () async {
    final blocked = await descriptor()
        .installRuntime(
          config: config(bin: binary),
          processes: processes,
          environment: const {},
          stateDirectory: state.path,
          startAborted: StartAbortSignal.never,
          runtimeInUse: RuntimeInUseSignal.never,
        )
        .toList();
    expect(blocked.single, isA<ProvisionFailed>());
    expect(processes.launches, isEmpty);

    final download = _DownloadHttp(failure: http.ClientException("synthetic download failure"));
    final progress =
        await descriptorWithTimeout(
              timeout: const Duration(seconds: 2),
              versionProbeTimeout: const Duration(seconds: 10),
              download: () => download,
            )
            .installRuntime(
              config: config(bin: null),
              processes: processes,
              environment: const {"PATH": "/usr/bin:/bin"},
              stateDirectory: state.path,
              startAborted: StartAbortSignal.never,
              runtimeInUse: RuntimeInUseSignal.never,
            )
            .toList();
    expect(progress.first, isA<ProvisionResolving>());
    expect(progress.last, isA<ProvisionFailed>());
    expect((progress.last as ProvisionFailed).message, isNot(contains(state.path)));
    expect(download.requests, 1);
    expect(download.closed, isTrue);
  });

  test("prepare, probe and live process share the isolated environment and existing lifecycle owner", () async {
    final token = _token(state: state);
    token.parent.createSync(recursive: true);
    token.writeAsStringSync("presence only");
    final candidate = descriptor();
    final host = _Host(
      config: config(bin: binary),
      stateDirectory: state.path,
      environment: {"PATH": "/usr/bin:/bin", "GOOGLE_API_KEY": "ambient-secret", "GEMINI_HOME": "/ambient"},
      processes: processes,
      store: store,
      startAborted: StartAbortSignal.never,
    );
    final progress = await candidate.ensureRuntime(host: host).toList();
    expect(progress.single, isA<ProvisionReady>());
    host.provisionedRuntimePath = (progress.single as ProvisionReady).binaryPath;
    final bridge = await candidate.start(host);
    addTearDown(() => bridge.shutdown(budget: null));

    expect(bridge.currentStatus, isA<PluginReady>());
    expect(bridge.api, isA<AntigravityPlugin>());
    expect(processes.agents, hasLength(3), reason: "ensure probe, start probe, then live process");
    expect(processes.launches.every((launch) => !launch.includeParentEnvironment), isTrue);
    for (final launch in processes.launches) {
      expect(launch.environment, isNot(contains("GOOGLE_API_KEY")));
      expect(launch.environment, isNot(contains("GEMINI_HOME")));
    }
    final profile = p.join(state.path, "profile");
    final live = processes.launches.last;
    expect(live.executable, binary);
    expect(live.arguments, ["acp", "--process-per-session", "--gemini-dir", profile]);
    expect(live.workingDirectory, "/synthetic/worktree");
    expect(live.environment["AGY_CLI_FORCE_FILE_TOKEN_STORAGE"], "1");
    expect(live.environment["AGY_CLI_DISABLE_AUTO_UPDATE"], "1");
    expect(live.environment["PATH"], "/usr/bin:/bin");

    processes.agents.last.process.exit(17);
    await _settle();
    final api = bridge.api as AntigravityPlugin;
    expect(api.client, isNull, reason: "The existing lifecycle exit watch resets the dead connection");
    expect(await api.ensureConnected(), isTrue);
    await _settle();
    expect(bridge.currentStatus, isA<PluginReady>());
    expect(processes.agents, hasLength(4));
    await bridge.shutdown(budget: null);
    expect(bridge.currentStatus, isA<PluginStopped>());
    expect(await Future.wait(processes.agents.map((agent) => agent.exitCode)), everyElement(anyOf(-15, 17)));
  });

  test("probe timeout is logged and settles provisioning as best-effort failure", () async {
    processes = _Processes(binaryPath: binary, initialize: _initialize(), respondToInitialize: false);
    final host = _Host(
      config: config(bin: binary),
      stateDirectory: state.path,
      environment: const {},
      processes: processes,
      store: store,
      startAborted: StartAbortSignal.never,
    );
    final logs = BufferingStdout();
    final previousLevel = Log.level;
    late List<RuntimeProvisionProgress> progress;
    try {
      Log.level = LogLevel.debug;
      await IOOverrides.runZoned(
        () async => progress = await descriptorWithTimeout(
          timeout: const Duration(milliseconds: 50),
          versionProbeTimeout: const Duration(seconds: 10),
        ).ensureRuntime(host: host).toList(),
        stderr: () => logs,
      );
    } finally {
      Log.level = previousLevel;
    }

    expect(progress.single, isA<ProvisionFailed>());
    expect(logs.text, contains("TimeoutException"));
    expect(
      logs.text,
      anyOf(contains("No matching process activity"), contains("Antigravity ACP initialize probe exceeded")),
    );
    expect(logs.text, anyOf(contains("ndjson_process_client.dart"), contains("antigravity_acp_api.dart")));
    expect(processes.agents, hasLength(1));
    expect(await processes.agents.single.exitCode, -15);
  });

  test("a missing runtime fails the start with a reason written for the user", () async {
    final host = _Host(
      config: config(bin: null),
      stateDirectory: state.path,
      environment: {"PATH": runtime.path},
      processes: processes,
      store: store,
      startAborted: StartAbortSignal.never,
    );

    await expectLater(
      descriptor().start(host),
      throwsA(
        isA<PluginStartException>().having(
          (error) => error.userFacingReason,
          "userFacingReason",
          startsWith("Sesori could not find the Antigravity runtime."),
        ),
      ),
    );
    expect(processes.agents, isEmpty);
  });

  test("initial abort prevents preparation and runtime launch", () async {
    final abort = StartAbortController()..abort();
    final host = _Host(
      config: config(bin: binary),
      stateDirectory: state.path,
      environment: const {},
      processes: processes,
      store: store,
      startAborted: abort.signal,
    );
    await expectLater(
      descriptor().ensureRuntime(host: host).toList(),
      throwsA(isA<PluginStartAbortedException>()),
    );
    expect(processes.launches, isEmpty);
    expect(store.scopes, isEmpty);
  });

  // The login flow itself, including cancellation, is covered by antigravity_authentication_composer_test.dart.
  test("authentication is a pasted-code login that launches nothing until it is listened to", () {
    final operation = descriptor().authenticate(
      acceptsBrowserReturn: false,
      target: const PluginAuthenticationTarget.computer(),
      config: config(bin: binary),
      processes: processes,
      environment: const {},
      stateDirectory: state.path,
      store: store,
      aborted: StartAbortSignal.never,
    );
    expect(operation, isA<PluginAuthenticationPastedCodeOperation>());
    expect(processes.launches, isEmpty);
    expect(store.scopes, isEmpty);
    expect(state.listSync(), isEmpty);
  });

  test("an already aborted login ends as aborted without launching anything", () async {
    final abort = StartAbortController()..abort();
    final operation = descriptor().authenticate(
      acceptsBrowserReturn: false,
      target: const PluginAuthenticationTarget.computer(),
      config: config(bin: binary),
      processes: processes,
      environment: const {},
      stateDirectory: state.path,
      store: store,
      aborted: abort.signal,
    );
    await expectLater(
      (operation as PluginAuthenticationPastedCodeOperation).events.toList(),
      throwsA(isA<PluginStartAbortedException>()),
    );
    expect(processes.launches, isEmpty);
  });
}
