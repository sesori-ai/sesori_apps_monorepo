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
  final writes = <String, String>{};

  _Store get _root => parent ?? this;

  @override
  HostJsonStore scope({required String directoryName}) {
    _root.scopes.add(directoryName);
    return _Store(parent: _root);
  }

  @override
  Future<void> write({required String name, required String contents}) async {
    _root.writes[name] = contents;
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
      case "authenticate":
        expect((frame["params"] as Map<String, dynamic>)["methodId"], AntigravityRelease.personalOauthMethodId);
        process.emit({"jsonrpc": "2.0", "id": frame["id"], "result": <String, dynamic>{}});
      default:
        fail("Descriptor startup must not create a session: ${frame["method"]}");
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
  required final String serverPath,
  required final Map<String, dynamic> initialize,
  required final bool respondToInitialize,
  final String versionOutput = "Build label: ${AntigravityRelease.agentVersion}\n",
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
    if (p.basename(executable) != p.basename(serverPath)) return _HelperProcess(status: 0);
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

class _ZipProcesses({required final Future<SpawnedProcess> Function() preflight}) implements HostProcessService {
  int calls = 0;

  @override
  Future<SpawnedProcess> spawn({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    required bool runInShell,
    required bool includeParentEnvironment,
    required ProcessLifetime lifetime,
  }) {
    calls++;
    expect(executable, "unzip");
    expect(arguments, ["-Z", "-h"]);
    expect(environment, {"PATH": "/synthetic/bin"});
    return preflight();
  }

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

class _Http() implements HttpClient {
  @override
  String Function(Uri)? findProxy;
  bool closed = false;
  @override
  void close({bool force = false}) => closed = true;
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

({String server, String harness}) _writePair({required Directory directory}) {
  final server = p.join(directory.path, AntigravityRelease.serverFileName(target: _target));
  final harness = p.join(directory.path, AntigravityRelease.harnessFileName(target: _target));
  File(server).writeAsStringSync("synthetic server identity");
  File(harness).writeAsStringSync("synthetic harness identity");
  return (server: server, harness: harness);
}

Future<void> _settle() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late Directory state;
  late Directory runtime;
  late ({String server, String harness}) pair;
  late _Processes processes;
  late _Store store;

  setUp(() {
    state = Directory(Directory.systemTemp.createTempSync("antigravity-descriptor-state-").resolveSymbolicLinksSync());
    runtime = Directory(
      Directory.systemTemp.createTempSync("antigravity-descriptor-runtime-").resolveSymbolicLinksSync(),
    );
    pair = _writePair(directory: runtime);
    processes = _Processes(serverPath: pair.server, initialize: _initialize(), respondToInitialize: true);
    store = _Store(parent: null);
  });

  tearDown(() async {
    for (final agent in processes.agents) {
      await agent.process.close();
    }
    state.deleteSync(recursive: true);
    runtime.deleteSync(recursive: true);
  });

  HttpClient unexpectedHttpClient() => throw StateError("Authentication HTTP client was not expected");

  AntigravityPluginDescriptor descriptorWithTimeout({
    required _Http? http,
    required Duration timeout,
    required Duration versionProbeTimeout,
  }) => AntigravityPluginDescriptor(
    target: _target,
    browserExecutable: "/synthetic/bridge",
    browserPrefixArguments: const [],
    launchDirectory: "/synthetic/worktree",
    callbackHttpClientFactory: http == null ? unexpectedHttpClient : () => http,
    runtimeDownloadHttpClientFactory: () => throw StateError("Runtime download was not expected"),
    operationTimeout: timeout,
    versionProbeTimeout: versionProbeTimeout,
    connectBudget: const Duration(seconds: 2),
  );

  AntigravityPluginDescriptor descriptor({required _Http? http}) => descriptorWithTimeout(
    http: http,
    timeout: const Duration(seconds: 2),
    versionProbeTimeout: const Duration(seconds: 10),
  );

  PluginConfig config({required String? server}) =>
      PluginConfig(values: {AntigravityPluginDescriptor.binOption: server});

  test("defers history imports while a turn runs", () {
    expect(descriptor(http: null).replaysHistoryDuringTurn, isFalse);
  });

  test("gives its sessions Sesori's tools, so Sesori and its agents can run on it", () {
    expect(descriptor(http: null).injectsSesoriTools, isTrue);
  });

  test("inspection validates the explicit version without starting ACP or reading token contents", () async {
    final candidate = descriptor(http: null);
    final missing = await candidate.inspectSetup(
      config: config(server: p.join(state.path, AntigravityRelease.posixServerFileName)),
      processes: processes,
      environment: {"PATH": runtime.path},
      stateDirectory: state.path,
    );
    expect(missing, isA<PluginSetupRuntimeMissing>());
    expect(processes.launches, isEmpty);
    expect(state.listSync(), isEmpty);

    final noToken = await candidate.inspectSetup(
      config: config(server: pair.server),
      processes: processes,
      environment: {"GOOGLE_API_KEY": "ambient"},
      stateDirectory: state.path,
    );
    expect(noToken, isA<PluginSetupAuthenticationRequired>());
    final token = File(p.join(state.path, "profile", "antigravity-acp", "acp_token.json"));
    token.parent.createSync(recursive: true);
    token.writeAsStringSync("synthetic-not-json-token-content");
    expect(
      await candidate.inspectSetup(
        config: config(server: pair.server),
        processes: processes,
        environment: const {},
        stateDirectory: state.path,
      ),
      const PluginSetupReady.versioned(runtimeVersion: AntigravityRelease.agentVersion),
    );
    expect(token.readAsStringSync(), "synthetic-not-json-token-content");
    expect(processes.launches, hasLength(2));
    expect(processes.launches.map((launch) => launch.arguments), everyElement(const ["--version"]));
    expect(processes.launches.every((launch) => !launch.includeParentEnvironment), isTrue);
    expect(processes.launches.every((launch) => !launch.environment.containsKey("GOOGLE_API_KEY")), isTrue);
    expect(processes.agents, isEmpty);
    expect(store.scopes, isEmpty);
  });

  test("macOS x64 inspects missing, PATH, explicit and managed pairs without preparing a profile", () async {
    final candidate = AntigravityPluginDescriptor(
      target: const PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.x64),
      callbackHttpClientFactory: unexpectedHttpClient,
      runtimeDownloadHttpClientFactory: () => throw StateError("Runtime download was not expected"),
      versionProbeTimeout: const Duration(seconds: 10),
    );
    expect(
      await candidate.inspectSetup(
        config: config(server: null),
        processes: processes,
        environment: const {"PATH": "/definitely/missing"},
        stateDirectory: state.path,
      ),
      isA<PluginSetupRuntimeMissing>(),
    );
    expect(processes.launches, isEmpty);
    for (final server in [null, pair.server]) {
      final status = await candidate.inspectSetup(
        config: config(server: server),
        processes: processes,
        environment: {"PATH": runtime.path},
        stateDirectory: state.path,
      );
      expect(status, isA<PluginSetupAuthenticationRequired>());
      expect((status as PluginSetupAuthenticationRequired).runtimeVersion, AntigravityRelease.agentVersion);
    }
    expect(state.listSync(), isEmpty);

    final managedDirectory = Directory(
      p.join(state.path, AntigravityIdentity.pluginId, AntigravityRelease.registryPackageVersion),
    )..createSync(recursive: true);
    final managedPair = _writePair(directory: managedDirectory);
    expect(
      await candidate.inspectSetup(
        config: config(server: null),
        processes: processes,
        environment: const {"PATH": "/definitely/missing"},
        stateDirectory: state.path,
      ),
      isA<PluginSetupAuthenticationRequired>(),
    );
    expect(processes.launches.map((launch) => launch.executable), [pair.server, pair.server, managedPair.server]);
    expect(processes.launches.map((launch) => launch.arguments), everyElement(const ["--version"]));
    expect(processes.launches.every((launch) => !launch.includeParentEnvironment), isTrue);
    expect(processes.agents, isEmpty);
    expect(store.scopes, isEmpty);
    expect(Directory(p.join(state.path, "profile")).existsSync(), isFalse);
  });

  test("PATH precedes managed pair and keeps an empty POSIX entry as current directory", () async {
    expect(
      await IOOverrides.runZoned(
        () => descriptor(http: null).inspectSetup(
          config: config(server: null),
          processes: processes,
          environment: const {"PATH": ":/definitely/missing"},
          stateDirectory: state.path,
        ),
        getCurrentDirectory: () => runtime,
      ),
      isA<PluginSetupAuthenticationRequired>(),
    );
    expect(processes.launches.single.arguments, const ["--version"]);
    expect(processes.agents, isEmpty);
  });

  test("an incompatible PATH pair blocks managed fallback without starting ACP", () async {
    final managedDirectory = Directory(
      p.join(state.path, AntigravityIdentity.pluginId, AntigravityRelease.registryPackageVersion),
    )..createSync(recursive: true);
    _writePair(directory: managedDirectory);
    processes = _Processes(
      serverPath: pair.server,
      initialize: _initialize(),
      respondToInitialize: true,
      versionOutput: "Build label: agy_acp_server_1.0.0\n",
    );

    final status = await descriptor(http: null).inspectSetup(
      config: config(server: null),
      processes: processes,
      environment: {"PATH": runtime.path},
      stateDirectory: state.path,
    );

    expect(status, isA<PluginSetupRuntimeOutdated>());
    expect(status.runtimeVersion, "agy_acp_server_1.0.0");
    expect(processes.launches.single.executable, pair.server);
    expect(processes.launches.single.arguments, const ["--version"]);
    expect(processes.agents, isEmpty);
  });

  test("a newer PATH pair stays authoritative without being reported as outdated", () async {
    final managedDirectory = Directory(
      p.join(state.path, AntigravityIdentity.pluginId, AntigravityRelease.registryPackageVersion),
    )..createSync(recursive: true);
    _writePair(directory: managedDirectory);
    processes = _Processes(
      serverPath: pair.server,
      initialize: _initialize(),
      respondToInitialize: true,
      versionOutput: "Build label: 1.6.0\n",
    );

    final status = await descriptor(http: null).inspectSetup(
      config: config(server: null),
      processes: processes,
      environment: {"PATH": runtime.path},
      stateDirectory: state.path,
    );

    expect(status, isA<PluginSetupManagedInstallBlockedUnknown>());
    expect(status.runtimeVersion, "1.6.0");
    expect(status.actionHint, contains("newer"));
    expect(processes.launches.single.executable, pair.server);
    expect(processes.agents, isEmpty);
  });

  test("an incomplete PATH pair blocks managed fallback as unknown", () async {
    File(pair.harness).deleteSync();
    final managedDirectory = Directory(
      p.join(state.path, AntigravityIdentity.pluginId, AntigravityRelease.registryPackageVersion),
    )..createSync(recursive: true);
    _writePair(directory: managedDirectory);

    final status = await descriptor(http: null).inspectSetup(
      config: config(server: null),
      processes: processes,
      environment: {"PATH": runtime.path},
      stateDirectory: state.path,
    );

    expect(status, isA<PluginSetupManagedInstallBlockedUnknown>());
    expect(processes.launches, isEmpty);
    expect(processes.agents, isEmpty);
  });

  test("a harness-only PATH entry blocks managed fallback as unknown", () async {
    File(pair.server).deleteSync();
    final managedDirectory = Directory(
      p.join(state.path, AntigravityIdentity.pluginId, AntigravityRelease.registryPackageVersion),
    )..createSync(recursive: true);
    _writePair(directory: managedDirectory);

    final status = await descriptor(http: null).inspectSetup(
      config: config(server: null),
      processes: processes,
      environment: {"PATH": runtime.path},
      stateDirectory: state.path,
    );

    expect(status, isA<PluginSetupManagedInstallBlockedUnknown>());
    expect(processes.launches, isEmpty);
    expect(processes.agents, isEmpty);
  });

  test("an unsafe PATH build label remains local and blocks managed fallback", () async {
    final managedDirectory = Directory(
      p.join(state.path, AntigravityIdentity.pluginId, AntigravityRelease.registryPackageVersion),
    )..createSync(recursive: true);
    _writePair(directory: managedDirectory);
    processes = _Processes(
      serverPath: pair.server,
      initialize: _initialize(),
      respondToInitialize: true,
      versionOutput: "Build label: private@example.com\n",
    );

    final status = await descriptor(http: null).inspectSetup(
      config: config(server: null),
      processes: processes,
      environment: {"PATH": runtime.path},
      stateDirectory: state.path,
    );

    expect(status, isA<PluginSetupManagedInstallBlockedUnknown>());
    expect(status.runtimeVersion, isNull);
    expect(status.actionHint, isNot(contains("private@example.com")));
    expect(processes.launches.single.executable, pair.server);
    expect(processes.agents, isEmpty);
  });

  test("a hanging setup version command uses the short probe budget", () async {
    final versionExit = Completer<int>();
    processes = _Processes(
      serverPath: pair.server,
      initialize: _initialize(),
      respondToInitialize: true,
      versionExit: versionExit,
    );
    final elapsed = Stopwatch()..start();

    final status =
        await descriptorWithTimeout(
          http: null,
          timeout: const Duration(seconds: 5),
          versionProbeTimeout: const Duration(milliseconds: 20),
        ).inspectSetup(
          config: config(server: pair.server),
          processes: processes,
          environment: const {},
          stateDirectory: state.path,
        );

    expect(status, isA<PluginSetupUnknown>());
    expect(elapsed.elapsed, lessThan(const Duration(seconds: 1)));
    expect(versionExit.isCompleted, isTrue);
    expect(processes.agents, isEmpty);
  });

  test("managed pair is validated only after PATH absence and blocks install on ambiguous probe failure", () async {
    final managedDirectory = Directory(
      p.join(state.path, AntigravityIdentity.pluginId, AntigravityRelease.registryPackageVersion),
    )..createSync(recursive: true);
    _writePair(directory: managedDirectory);
    expect(
      await descriptor(http: null).inspectSetup(
        config: config(server: null),
        processes: processes,
        environment: const {"PATH": "/definitely/missing"},
        stateDirectory: state.path,
      ),
      isA<PluginSetupAuthenticationRequired>(),
    );
    expect(processes.launches.single.arguments, const ["--version"]);
    expect(processes.agents, isEmpty);

    final versionExit = Completer<int>();
    processes = _Processes(
      serverPath: pair.server,
      initialize: _initialize(),
      respondToInitialize: true,
      versionExit: versionExit,
    );
    final failedSetup =
        await descriptorWithTimeout(
          http: null,
          timeout: const Duration(seconds: 5),
          versionProbeTimeout: const Duration(milliseconds: 20),
        ).inspectSetup(
          config: config(server: null),
          processes: processes,
          environment: const {"PATH": "/definitely/missing"},
          stateDirectory: state.path,
        );
    expect(failedSetup, isA<PluginSetupManagedInstallBlockedUnknown>());
    expect(failedSetup.actionHint, isNot(contains("Reinstall")));
    expect(versionExit.isCompleted, isTrue);
    expect(processes.agents, isEmpty);
  });

  test("managed install is advertised only for supported targets without an explicit override", () async {
    final candidate = descriptor(http: null);
    expect(
      candidate.managementCapabilities(config: config(server: null)),
      contains(PluginControlCapability.install),
    );
    expect(
      candidate.managementCapabilities(config: config(server: pair.server)),
      isNot(contains(PluginControlCapability.install)),
    );
    final missing = await candidate.inspectSetup(
      config: config(server: null),
      processes: processes,
      environment: const {"PATH": "/definitely/missing"},
      stateDirectory: state.path,
    );
    expect(missing, isA<PluginSetupRuntimeMissing>());
    expect(
      (missing as PluginSetupRuntimeMissing).actionHint,
      allOf(
        contains("proprietary"),
        contains("https://antigravity.google/terms"),
        contains("https://antigravity.google/docs/"),
      ),
    );

    final superseded = Directory(p.join(state.path, AntigravityIdentity.pluginId, "0.9.0"))
      ..createSync(recursive: true);
    expect(
      await candidate.needsManagedRuntimeUpgrade(
        config: config(server: null),
        processes: processes,
        environment: const {"PATH": "/definitely/missing"},
        stateDirectory: state.path,
      ),
      isTrue,
    );
    expect(
      await candidate.needsManagedRuntimeUpgrade(
        config: config(server: null),
        processes: processes,
        environment: {"PATH": runtime.path},
        stateDirectory: state.path,
      ),
      isFalse,
    );
    expect(
      await candidate.needsManagedRuntimeUpgrade(
        config: config(server: pair.server),
        processes: processes,
        environment: const {"PATH": "/definitely/missing"},
        stateDirectory: state.path,
      ),
      isFalse,
    );
    superseded.deleteSync(recursive: true);

    final macX64 = AntigravityPluginDescriptor(
      target: const PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.x64),
      callbackHttpClientFactory: unexpectedHttpClient,
      runtimeDownloadHttpClientFactory: () => throw StateError("Runtime download was not expected"),
      versionProbeTimeout: const Duration(seconds: 10),
    );
    expect(
      macX64.managementCapabilities(config: config(server: null)),
      contains(PluginControlCapability.install),
    );
    expect(
      macX64.managementCapabilities(config: config(server: pair.server)),
      isNot(contains(PluginControlCapability.install)),
    );
  });

  test("a broken PATH server symlink blocks managed startup upgrade", () async {
    if (Platform.isWindows) return;
    Directory(p.join(state.path, AntigravityIdentity.pluginId, "0.9.0")).createSync(recursive: true);
    final brokenPath = Directory(p.join(state.path, "broken-path"))..createSync();
    Link(p.join(brokenPath.path, AntigravityRelease.posixServerFileName))
        .createSync(p.join(brokenPath.path, "missing-target"));

    expect(
      await descriptor(http: null).needsManagedRuntimeUpgrade(
        config: config(server: null),
        processes: processes,
        environment: {"PATH": brokenPath.path},
        stateDirectory: state.path,
      ),
      isFalse,
    );

    final managedDirectory = Directory(
      p.join(state.path, AntigravityIdentity.pluginId, AntigravityRelease.registryPackageVersion),
    )..createSync(recursive: true);
    _writePair(directory: managedDirectory);
    final setup = await descriptor(http: null).inspectSetup(
      config: config(server: null),
      processes: processes,
      environment: {"PATH": brokenPath.path},
      stateDirectory: state.path,
    );
    expect(setup, isA<PluginSetupManagedInstallBlockedUnknown>());
    expect(processes.launches, isEmpty);
  });

  test("invalid managed pair retains both disclosure URLs before installation", () async {
    final managed = Directory(
      p.join(state.path, AntigravityIdentity.pluginId, AntigravityRelease.registryPackageVersion),
    )..createSync(recursive: true);
    final invalidPair = _writePair(directory: managed);
    File(invalidPair.harness).deleteSync();
    Directory(invalidPair.harness).createSync();
    final status = await descriptor(http: null).inspectSetup(
      config: config(server: null),
      processes: processes,
      environment: const {"PATH": "/definitely/missing"},
      stateDirectory: state.path,
    );
    expect(status, isA<PluginSetupUnavailable>());
    expect(
      (status as PluginSetupUnavailable).actionHint,
      allOf(
        contains("proprietary"),
        contains("https://antigravity.google/terms"),
        contains("https://antigravity.google/docs/"),
      ),
    );
    expect(processes.launches, isEmpty);
    expect(store.scopes, isEmpty);
  });

  test("managed install revalidates pair-aware PATH authority before mutating state", () async {
    final obsolete = Directory(p.join(state.path, AntigravityIdentity.pluginId, "0.9.0"))..createSync(recursive: true);
    final download = _DownloadHttp(failure: StateError("download must not start"));
    final candidate = AntigravityPluginDescriptor(
      target: _target,
      callbackHttpClientFactory: unexpectedHttpClient,
      runtimeDownloadHttpClientFactory: () => download,
      versionProbeTimeout: const Duration(seconds: 10),
    );

    final progress = await candidate
        .installRuntime(
          config: config(server: null),
          processes: processes,
          environment: {"PATH": runtime.path},
          stateDirectory: state.path,
          startAborted: StartAbortSignal.never,
          runtimeInUse: RuntimeInUseSignal.never,
        )
        .toList();

    expect(progress, [isA<ProvisionResolving>(), isA<ProvisionFailed>()]);
    expect(obsolete.existsSync(), isTrue);
    expect(download.requests, isZero);
    expect(download.closed, isTrue);
    expect(processes.launches, isEmpty);
  });

  test("explicit override prevents download and managed download failures stay plugin-local", () async {
    final blocked = await descriptor(http: null)
        .installRuntime(
          config: config(server: pair.server),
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
    final candidate = AntigravityPluginDescriptor(
      target: _target,
      callbackHttpClientFactory: unexpectedHttpClient,
      runtimeDownloadHttpClientFactory: () => download,
      versionProbeTimeout: const Duration(seconds: 10),
    );
    final progress = await candidate
        .installRuntime(
          config: config(server: null),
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
    expect(download.closed, isTrue);
  });

  for (final failure in [
    (name: "missing", run: () async => throw const ProcessException("unzip", ["-Z", "-h"], "not found")),
    (name: "no ZipInfo", run: () async => _HelperProcess(status: 2)),
    (name: "timeout", run: () async => throw TimeoutException("synthetic extractor timeout")),
  ]) {
    test("Linux extractor ${failure.name} fails before download or state writes", () async {
      final zip = _ZipProcesses(preflight: failure.run);
      final candidate = AntigravityPluginDescriptor(
        target: const PlatformTarget(os: PlatformOs.linux, arch: PlatformArch.x64),
        callbackHttpClientFactory: unexpectedHttpClient,
        runtimeDownloadHttpClientFactory: () => throw StateError("Download must not be created"),
        versionProbeTimeout: const Duration(seconds: 10),
      );
      final progress = await candidate
          .installRuntime(
            config: config(server: null),
            processes: zip,
            environment: const {"PATH": "/synthetic/bin"},
            stateDirectory: state.path,
            startAborted: StartAbortSignal.never,
            runtimeInUse: RuntimeInUseSignal.never,
          )
          .toList();
      expect((progress.single as ProvisionFailed).message, contains("Info-ZIP unzip with ZipInfo"));
      expect(zip.calls, 1);
      expect(state.listSync(), isEmpty);
    });
  }

  for (final abortBefore in [true, false]) {
    test("Linux install observes abort ${abortBefore ? 'before' : 'after'} extractor preflight", () async {
      final abort = StartAbortController();
      if (abortBefore) abort.abort();
      final zip = _ZipProcesses(
        preflight: () async {
          abort.abort();
          return _HelperProcess(status: 0);
        },
      );
      final candidate = AntigravityPluginDescriptor(
        target: const PlatformTarget(os: PlatformOs.linux, arch: PlatformArch.x64),
        callbackHttpClientFactory: unexpectedHttpClient,
        runtimeDownloadHttpClientFactory: () => throw StateError("Download must not be created"),
        versionProbeTimeout: const Duration(seconds: 10),
      );
      await expectLater(
        candidate
            .installRuntime(
              config: config(server: null),
              processes: zip,
              environment: const {"PATH": "/synthetic/bin"},
              stateDirectory: state.path,
              startAborted: abort.signal,
              runtimeInUse: RuntimeInUseSignal.never,
            )
            .toList(),
        throwsA(isA<PluginStartAbortedException>()),
      );
      expect(zip.calls, abortBefore ? 0 : 1);
      expect(state.listSync(), isEmpty);
    });
  }

  test("Linux extractor success precedes download-client creation", () async {
    final zip = _ZipProcesses(preflight: () async => _HelperProcess(status: 0));
    final download = _DownloadHttp(failure: http.ClientException("synthetic download failure"));
    final candidate = AntigravityPluginDescriptor(
      target: const PlatformTarget(os: PlatformOs.linux, arch: PlatformArch.x64),
      callbackHttpClientFactory: unexpectedHttpClient,
      runtimeDownloadHttpClientFactory: () {
        expect(zip.calls, 1);
        return download;
      },
      versionProbeTimeout: const Duration(seconds: 10),
    );
    final progress = await candidate
        .installRuntime(
          config: config(server: null),
          processes: zip,
          environment: const {"PATH": "/synthetic/bin"},
          stateDirectory: state.path,
          startAborted: StartAbortSignal.never,
          runtimeInUse: RuntimeInUseSignal.never,
        )
        .toList();
    expect(progress.first, isA<ProvisionResolving>());
    expect(progress.last, isA<ProvisionFailed>());
    expect(download.closed, isTrue);
  });

  test("prepare, probe and live process share the isolated environment and existing lifecycle owner", () async {
    final token = File(p.join(state.path, "profile", "antigravity-acp", "acp_token.json"));
    token.parent.createSync(recursive: true);
    token.writeAsStringSync("presence only");
    final candidate = descriptor(http: null);
    final host = _Host(
      config: config(server: pair.server),
      stateDirectory: state.path,
      environment: {"PATH": "/usr/bin:/bin", "GOOGLE_API_KEY": "ambient-secret"},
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
    }
    final live = processes.launches.last;
    expect(live.executable, pair.server);
    expect(live.arguments, isEmpty);
    expect(live.workingDirectory, "/synthetic/worktree");
    expect(live.environment[AntigravityRelease.harnessPathEnvironmentKey], pair.harness);
    expect(live.environment["GEMINI_HOME"], p.join(state.path, "profile"));
    expect(store.writes["settings.json"], '{"auth":{"type":"oauth-personal"}}\n');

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

  test("source browser invocation uses the running entrypoint without opening a browser", () async {
    final http = _Http();
    final candidate = AntigravityPluginDescriptor(
      target: _target,
      launchDirectory: "/synthetic/worktree",
      callbackHttpClientFactory: () => http,
      runtimeDownloadHttpClientFactory: () => throw StateError("Runtime download was not expected"),
      operationTimeout: const Duration(seconds: 2),
      versionProbeTimeout: const Duration(seconds: 10),
      connectBudget: const Duration(seconds: 2),
    );
    final operation = candidate.authenticate(
      target: const PluginAuthenticationTarget.computer(),
      config: config(server: pair.server),
      processes: processes,
      environment: const {"GOOGLE_API_KEY": "ambient"},
      stateDirectory: state.path,
      store: store,
      aborted: StartAbortSignal.never,
    );
    expect(await operation.events.toList(), [isA<PluginAuthenticationCompleted>()]);
    final expectedPrefix = [
      if (Platform.packageConfig case final config?) "--packages=${Uri.parse(config).toFilePath()}",
      Platform.script.toFilePath(),
    ];
    expect(processes.launches.first.executable, Platform.resolvedExecutable);
    expect(processes.launches.first.arguments, [
      ...expectedPrefix,
      BrowserNoop.argument,
      AntigravityProfileService.browserPreflightUrl,
    ]);
    expect(http.closed, isTrue);
    expect(processes.launches.every((launch) => !launch.includeParentEnvironment), isTrue);
    expect(processes.launches.every((launch) => !launch.environment.containsKey("GOOGLE_API_KEY")), isTrue);
  });

  test("probe timeout is logged and settles provisioning as best-effort failure", () async {
    processes = _Processes(serverPath: pair.server, initialize: _initialize(), respondToInitialize: false);
    final host = _Host(
      config: config(server: pair.server),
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
          http: null,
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
      config: config(server: null),
      stateDirectory: state.path,
      environment: const {"PATH": "/definitely/missing"},
      processes: processes,
      store: store,
      startAborted: StartAbortSignal.never,
    );

    await expectLater(
      descriptor(http: null).start(host),
      throwsA(
        isA<PluginStartException>().having(
          (error) => error.userFacingReason,
          "userFacingReason",
          startsWith("Sesori could not find the Antigravity runtime."),
        ),
      ),
    );
  });

  test("initial abort prevents preparation and runtime launch", () async {
    final abort = StartAbortController()..abort();
    final host = _Host(
      config: config(server: pair.server),
      stateDirectory: state.path,
      environment: const {},
      processes: processes,
      store: store,
      startAborted: abort.signal,
    );
    await expectLater(
      descriptor(http: null).ensureRuntime(host: host).toList(),
      throwsA(isA<PluginStartAbortedException>()),
    );
    expect(processes.launches, isEmpty);
    expect(store.scopes, isEmpty);
  });

  test("authentication is browser-only, uses the supplied root store, and aborted attempts clean up", () async {
    final http = _Http();
    final abort = StartAbortController()..abort();
    final candidate = descriptor(http: http);
    expect(
      candidate.managementCapabilities(config: config(server: pair.server)),
      allOf(
        contains(PluginControlCapability.authentication),
        isNot(contains(PluginControlCapability.install)),
      ),
    );
    final operation = candidate.authenticate(
      target: const PluginAuthenticationTarget.computer(),
      config: config(server: pair.server),
      processes: processes,
      environment: const {"GOOGLE_API_KEY": "ambient"},
      stateDirectory: state.path,
      store: store,
      aborted: abort.signal,
    );
    expect(operation, isA<PluginAuthenticationBrowserOperation>());
    await expectLater(operation.events.toList(), throwsA(isA<PluginStartAbortedException>()));
    expect(http.closed, isTrue);
    expect(processes.launches, isEmpty);
    expect(store.scopes, ["profile", "antigravity-acp"]);
  });
}
