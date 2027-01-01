import "dart:async";
import "dart:convert";
import "dart:io";

import "package:path/path.dart" as p;
import "package:pi_plugin/pi_plugin.dart";
import "package:pi_plugin/src/api/pi_rpc_startup_extension.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/fake_sesori_mcp_access.dart";

void main() {
  group("PiPluginDescriptor.needsManagedRuntimeUpgrade", () {
    late Directory stateDir;

    setUp(() async {
      stateDir = await Directory.systemTemp.createTemp("pi-upgrade");
    });

    tearDown(() async {
      if (stateDir.existsSync()) await stateDir.delete(recursive: true);
    });

    void installedVersion(String version) {
      Directory(p.join(stateDir.path, const PiRuntimeManifest().runtimeId, version)).createSync(recursive: true);
    }

    test("repairs an incomplete pinned directory", () async {
      installedVersion(const PiRuntimeManifest().bundledVersion.raw);

      expect(
        await PiPluginDescriptor.production().needsManagedRuntimeUpgrade(
          config: const PluginConfig(values: {PiPluginDescriptor.binOption: null}),
          processes: _Processes(spawnError: const ProcessException("pi", ["--version"], "missing", 2)),
          environment: const {"PATH": "/definitely/missing"},
          stateDirectory: stateDir.path,
        ),
        isTrue,
      );
    });

    test("asks for an upgrade when a superseded version exists and PATH is absent", () async {
      installedVersion("0.99.2");

      expect(
        await PiPluginDescriptor.production().needsManagedRuntimeUpgrade(
          config: const PluginConfig(values: {PiPluginDescriptor.binOption: null}),
          processes: _Processes(spawnError: const ProcessException("pi", ["--version"], "missing", 2)),
          environment: const {"PATH": "/definitely/missing"},
          stateDirectory: stateDir.path,
        ),
        isTrue,
      );
    });

    test("declines with an explicit binary override", () async {
      installedVersion("0.99.2");

      expect(
        await PiPluginDescriptor.production().needsManagedRuntimeUpgrade(
          config: const PluginConfig(values: {PiPluginDescriptor.binOption: "/custom/pi"}),
          processes: _Processes(spawnError: const ProcessException("pi", ["--version"], "missing", 2)),
          environment: const {"PATH": "/definitely/missing"},
          stateDirectory: stateDir.path,
        ),
        isFalse,
      );
    });
  });

  group("PiPluginDescriptor setup", () {
    test("declares Pi capabilities without registering it", () {
      final descriptor = PiPluginDescriptor.production();
      const config = PluginConfig(values: {PiPluginDescriptor.binOption: null});

      expect(descriptor.id, "pi");
      expect(descriptor.displayName, "Pi");
      expect(descriptor.projectOwnership, PluginProjectOwnership.bridgeDerived);
      expect(descriptor.sessionOptionsScope, PluginSessionOptionsScope.project);
      expect(descriptor.supportsPromptAttachments, isTrue);
      expect(descriptor.namesCommandInvocations, isTrue);
      expect(descriptor.injectsSesoriTools, isTrue);
      expect(descriptor.residencyPolicy(config: config), PluginResidencyPolicy.resident);
      expect(
        descriptor.managementCapabilities(config: config),
        contains(PluginControlCapability.idleTimeout),
      );
      expect(descriptor.options.single.name, "bin");
      expect((descriptor.options.single as PluginValueOption).defaultsTo, isNull);
    });

    test("ensureRuntime prefers a supported PATH binary", () async {
      final processes = _Processes(outputs: const [_Output(stdout: "0.99.0\n", exitCode: 0)]);
      final events = await PiPluginDescriptor.production().ensureRuntime(host: _Host(processes: processes)).toList();

      expect((events.last as ProvisionReady).binaryPath, "pi");
      expect(processes.executables, ["pi"]);
    });

    test("ensureRuntime blocks on an outdated PATH binary", () async {
      final processes = _Processes(outputs: const [_Output(stdout: "0.98.2\n", exitCode: 0)]);
      final events = await PiPluginDescriptor.production().ensureRuntime(host: _Host(processes: processes)).toList();

      expect(events.last, isA<ProvisionFailed>());
      expect(processes.executables, ["pi"]);
    });

    test("inspectSetup reports a usable model listing as ready and preserves the environment", () async {
      final processes = _Processes(
        outputs: const [
          _Output(stdout: "pi 0.99.2\n", exitCode: 0),
          _Output(stdout: "provider      model\nopenai-codex  gpt-5.4\n", exitCode: 0),
        ],
      );
      final result = await PiPluginDescriptor.production().inspectSetup(
        config: const PluginConfig(values: {PiPluginDescriptor.binOption: "pi"}),
        processes: processes,
        environment: const {"PI_CODING_AGENT_DIR": "/profile"},
        stateDirectory: "/state",
      );

      expect(
        result,
        const PluginSetupReady.versioned(
          runtimeVersion: "0.99.2",
          newerRuntimeVersion: PiRuntimeManifest.targetVersion,
        ),
      );
      expect(processes.arguments, [
        const ["--version"],
        const ["--list-models"],
      ]);
      expect(processes.environments, everyElement(const {"PI_CODING_AGENT_DIR": "/profile"}));
    });

    test("inspectSetup reports an empty model listing as authentication required", () async {
      final result = await PiPluginDescriptor.production().inspectSetup(
        config: const PluginConfig(values: {PiPluginDescriptor.binOption: "pi"}),
        processes: _Processes(
          outputs: const [
            _Output(stdout: "pi 0.99.2\n", exitCode: 0),
            _Output(stdout: "${PiRpcClient.noModelsDiagnosticPrefix}\n  docs/providers.md\n", exitCode: 0),
          ],
        ),
        environment: const {},
        stateDirectory: "/state",
      );

      expect(
        result,
        isA<PluginSetupAuthenticationRequired>().having((s) => s.runtimeVersion, "runtimeVersion", "0.99.2"),
      );
    });

    test("inspectSetup cannot determine setup when the model listing exits non-zero", () async {
      final result = await PiPluginDescriptor.production().inspectSetup(
        config: const PluginConfig(values: {PiPluginDescriptor.binOption: "pi"}),
        processes: _Processes(
          outputs: const [
            _Output(stdout: "pi 0.99.2\n", exitCode: 0),
            _Output(stdout: "unreadable catalog\n", exitCode: 2),
          ],
        ),
        environment: const {},
        stateDirectory: "/state",
      );

      expect(result, isA<PluginSetupUnknown>());
    });

    test("inspectSetup trusts the no-models diagnostic over a non-zero listing exit", () async {
      final result = await PiPluginDescriptor.production().inspectSetup(
        config: const PluginConfig(values: {PiPluginDescriptor.binOption: "pi"}),
        processes: _Processes(
          outputs: const [
            _Output(stdout: "pi 0.99.2\n", exitCode: 0),
            _Output(stdout: "${PiRpcClient.noModelsDiagnosticPrefix}\n", exitCode: 1),
          ],
        ),
        environment: const {},
        stateDirectory: "/state",
      );

      expect(result, isA<PluginSetupAuthenticationRequired>());
    });

    test("inspectSetup cannot determine setup when the model listing fails to run", () async {
      final result = await PiPluginDescriptor.production().inspectSetup(
        config: const PluginConfig(values: {PiPluginDescriptor.binOption: "pi"}),
        processes: _Processes(
          outputs: const [_Output(stdout: "pi 0.99.2\n", exitCode: 0)],
          spawnErrorAfter: 1,
        ),
        environment: const {},
        stateDirectory: "/state",
      );

      expect(result, isA<PluginSetupUnknown>());
    });

    test("an outdated PATH runtime blocks managed fallback", () async {
      const config = PluginConfig(values: {PiPluginDescriptor.binOption: null});
      final processes = _Processes(outputs: const [_Output(stdout: "0.98.2\n", exitCode: 0)]);

      final result = await PiPluginDescriptor.production().inspectSetup(
        config: config,
        processes: processes,
        environment: const {},
        stateDirectory: "/state",
      );

      expect(result, isA<PluginSetupRuntimeOutdated>());
      expect(result.runtimeVersion, "0.98.2");
      expect(processes.executables, ["pi"]);
    });

    test("explicit binary is authoritative and classifies setup failures", () async {
      const config = PluginConfig(values: {PiPluginDescriptor.binOption: "/custom/pi"});
      final descriptor = PiPluginDescriptor.production();
      final capabilities = descriptor.managementCapabilities(config: config);
      expect(capabilities, isNot(contains(PluginControlCapability.install)));
      expect(
        await descriptor
            .ensureRuntime(
              host: _Host(processes: _Processes(), config: config),
            )
            .toList(),
        isEmpty,
      );

      final missing = await descriptor.inspectSetup(
        config: config,
        processes: _Processes(spawnError: const ProcessException("/custom/pi", ["--version"], "missing", 2)),
        environment: const {},
        stateDirectory: "/state",
      );
      final outdated = await descriptor.inspectSetup(
        config: config,
        processes: _Processes(outputs: const [_Output(stdout: "0.98.2\n", exitCode: 0)]),
        environment: const {},
        stateDirectory: "/state",
      );
      final unknown = await descriptor.inspectSetup(
        config: config,
        processes: _Processes(outputs: const [_Output(stdout: "future\n", exitCode: 0)]),
        environment: const {},
        stateDirectory: "/state",
      );

      expect(missing, isA<PluginSetupRuntimeMissing>());
      expect(outdated, isA<PluginSetupUnavailable>());
      expect(unknown, isA<PluginSetupUnknown>());
    });

    test("an explicit PATH name remains authoritative and disables managed resolution", () async {
      const config = PluginConfig(values: {PiPluginDescriptor.binOption: "pi"});
      final descriptor = PiPluginDescriptor.production();

      expect(descriptor.managementCapabilities(config: config), isNot(contains(PluginControlCapability.install)));
      expect(
        await descriptor
            .ensureRuntime(
              host: _Host(processes: _Processes(), config: config),
            )
            .toList(),
        isEmpty,
      );
    });
  });

  group("PiPluginDescriptor lifecycle", () {
    test("starts ready with the resolved binary and separates launch overrides", () async {
      String? capturedBinaryPath;
      Map<String, String>? capturedStorageEnvironment;
      Map<String, String>? capturedProcessEnvironment;
      Duration? Function()? capturedIdleTimeoutResolver;
      SesoriMcpAccess? capturedSesoriMcp;
      final descriptor = _descriptor(
        buildPlugin:
            ({
              required binaryPath,
              required storageEnvironment,
              required processEnvironment,
              required processFactory,
              required sesoriMcp,
              required clock,
              required launchDirectory,
              required startupExitTimeout,
              required historyRpcTimeout,
              required catalogTimeout,
              required resolveIdleTimeout,
              required idleTimeoutChanges,
              required editorTimeout,
              required pathAccess,
            }) {
              capturedBinaryPath = binaryPath;
              capturedStorageEnvironment = storageEnvironment;
              capturedProcessEnvironment = processEnvironment;
              capturedIdleTimeoutResolver = resolveIdleTimeout;
              capturedSesoriMcp = sesoriMcp;
              return _plugin(
                binaryPath: binaryPath,
                storageEnvironment: storageEnvironment,
                processEnvironment: processEnvironment,
                processFactory: processFactory,
                sesoriMcp: sesoriMcp,
                clock: clock,
                launchDirectory: launchDirectory,
                startupExitTimeout: startupExitTimeout,
                historyRpcTimeout: historyRpcTimeout,
                catalogTimeout: catalogTimeout,
                resolveIdleTimeout: resolveIdleTimeout,
                idleTimeoutChanges: idleTimeoutChanges,
                editorTimeout: editorTimeout,
                pathAccess: pathAccess,
              );
            },
      );
      final host = _Host(
        processes: _Processes(),
        provisionedRuntimePath: "/managed/pi",
        pluginIdleTimeout: const Duration(minutes: 17),
      );
      final plugin = await descriptor.start(host);

      expect(capturedBinaryPath, "/managed/pi");
      expect(capturedStorageEnvironment, containsPair("HOME", "/home/test"));
      expect(capturedProcessEnvironment, isEmpty);
      expect(capturedIdleTimeoutResolver?.call(), const Duration(minutes: 17));
      expect(capturedSesoriMcp, same(host.sesoriMcp));
      expect(plugin.currentStatus, const PluginReady());
      expect(plugin.currentWorkState, PluginWorkState.idle);

      await plugin.shutdown(budget: null);
      expect(plugin.currentStatus, const PluginStopped());
    });

    test("rolls back a plugin built while start becomes aborted", () async {
      final abort = StartAbortController();
      final built = <PiPlugin>[];
      final descriptor = _descriptor(
        buildPlugin:
            ({
              required binaryPath,
              required storageEnvironment,
              required processEnvironment,
              required processFactory,
              required sesoriMcp,
              required clock,
              required launchDirectory,
              required startupExitTimeout,
              required historyRpcTimeout,
              required catalogTimeout,
              required resolveIdleTimeout,
              required editorTimeout,
              required pathAccess,
              required idleTimeoutChanges,
            }) {
              final plugin = _plugin(
                binaryPath: binaryPath,
                storageEnvironment: storageEnvironment,
                processEnvironment: processEnvironment,
                processFactory: processFactory,
                sesoriMcp: sesoriMcp,
                clock: clock,
                launchDirectory: launchDirectory,
                startupExitTimeout: startupExitTimeout,
                historyRpcTimeout: historyRpcTimeout,
                catalogTimeout: catalogTimeout,
                resolveIdleTimeout: resolveIdleTimeout,
                idleTimeoutChanges: idleTimeoutChanges,
                editorTimeout: editorTimeout,
                pathAccess: pathAccess,
              );
              built.add(plugin);
              abort.abort();
              return plugin;
            },
      );

      await expectLater(
        descriptor.start(_Host(processes: _Processes(), startAborted: abort.signal)),
        throwsA(isA<PluginStartAbortedException>()),
      );
      await expectLater(built.single.events, emitsDone);
    });

    test("host process factory launches every session with approval and managed update suppression", () async {
      final processes = _Processes(outputs: const [_Output(stdout: "", exitCode: 0)]);
      final factory = HostPiProcessFactory(processes: processes);
      final process = await factory.spawn(
        spec: PiLaunchSpec(
          binaryPath: "/managed/pi",
          workingDirectory: "/project",
          launch: const PiNoSession(),
          model: null,
          thinkingLevel: null,
          environment: const {"ANTHROPIC_API_KEY": "secret"},
        ),
      );

      expect(processes.executables, ["/managed/pi"]);
      final arguments = processes.arguments.single;
      expect(arguments.take(5), ["--mode", "rpc", "--no-session", "--approve", "--extension"]);
      final startupExtension = File(arguments.last);
      expect(await startupExtension.readAsString(), piRpcStartupExtensionSource);
      expect(processes.environments.single, {
        "ANTHROPIC_API_KEY": "secret",
        "PI_SKIP_VERSION_CHECK": "1",
      });
      process.kill(signal: ProcessSignal.sigterm);
      expect(processes.gracefulSignals, [1]);
      await factory.dispose();
      expect(startupExtension.parent.existsSync(), isFalse);
    });

    test("retries startup extension creation after a temporary filesystem failure", () async {
      final directory = await Directory.systemTemp.createTemp("pi-startup-retry-");
      addTearDown(() => directory.delete(recursive: true));
      final blockedTemp = await File(p.join(directory.path, "not-a-directory")).writeAsString("fixture");
      final processes = _Processes(outputs: const [_Output(stdout: "", exitCode: 0)]);
      final factory = HostPiProcessFactory(processes: processes);
      addTearDown(factory.dispose);
      final spec = PiLaunchSpec(
        binaryPath: "pi",
        workingDirectory: directory.path,
        launch: const PiNoSession(),
        model: null,
        thinkingLevel: null,
        environment: const {},
      );

      await IOOverrides.runZoned(
        () => expectLater(factory.spawn(spec: spec), throwsA(isA<FileSystemException>())),
        getSystemTempDirectory: () => Directory(blockedTemp.path),
      );
      expect(processes.executables, isEmpty);
      await factory.spawn(spec: spec);
      expect(processes.executables, ["pi"]);
      expect(await File(processes.arguments.single.last).readAsString(), piRpcStartupExtensionSource);
    });

    test("concurrent Pi launches share one temporary startup extension", () async {
      final processes = _Processes(
        outputs: const [
          _Output(stdout: "", exitCode: 0),
          _Output(stdout: "", exitCode: 0),
        ],
      );
      final factory = HostPiProcessFactory(processes: processes);
      addTearDown(factory.dispose);
      await Future.wait([
        for (final launch in [PiNewSession(sessionId: "new-session"), const PiNoSession()])
          factory.spawn(
            spec: PiLaunchSpec(
              binaryPath: "pi",
              workingDirectory: "/project",
              launch: launch,
              model: null,
              thinkingLevel: null,
              environment: const {},
            ),
          ),
      ]);

      expect(processes.arguments[0].last, processes.arguments[1].last);
      expect(File(processes.arguments[0].last).existsSync(), isTrue);
    });

    test("fails a spawn in a deleted session folder without reporting a spawn failure", () async {
      final existing = await Directory.systemTemp.createTemp("pi-cwd-");
      addTearDown(() => existing.delete(recursive: true));
      final missing = await Directory.systemTemp.createTemp("pi-missing-cwd-");
      await missing.delete();
      final factory = HostPiProcessFactory(
        processes: _Processes(spawnError: const ProcessException("pi", [], "No such file or directory", 2)),
      );
      final outcomes = <ProcessSpawnOutcome>[];
      final subscription = factory.events.listen(outcomes.add);
      addTearDown(() async {
        await subscription.cancel();
        await factory.dispose();
      });
      PiLaunchSpec spec({required String workingDirectory}) => PiLaunchSpec(
        binaryPath: "pi",
        workingDirectory: workingDirectory,
        launch: const PiNoSession(),
        model: null,
        thinkingLevel: null,
        environment: const {},
      );

      await expectLater(
        factory.spawn(spec: spec(workingDirectory: missing.path)),
        throwsA(
          isA<PluginWorkingDirectoryMissingException>()
              .having((error) => error.path, "path", missing.path)
              .having((error) => error.cause, "cause", isA<ProcessException>()),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(outcomes, isEmpty);

      await expectLater(factory.spawn(spec: spec(workingDirectory: existing.path)), throwsA(isA<ProcessException>()));
      await Future<void>.delayed(Duration.zero);
      expect(outcomes, [ProcessSpawnOutcome.failed]);
    });
  });

  group("PiPluginDescriptor.sessionHistoryStore", () {
    test("names the sessions folder under PI_CODING_AGENT_DIR, and nothing while it is missing", () async {
      final agentDirectory = Directory.systemTemp.createTempSync("pi-history-");
      addTearDown(() => agentDirectory.deleteSync(recursive: true));
      final environment = {"PI_CODING_AGENT_DIR": agentDirectory.path};
      const config = PluginConfig(values: {PiPluginDescriptor.binOption: null});
      final descriptor = PiPluginDescriptor.production();

      expect(await descriptor.sessionHistoryStore(config: config, environment: environment), isNull);

      final sessions = Directory(p.join(agentDirectory.path, "sessions"))..createSync();
      final store = await descriptor.sessionHistoryStore(config: config, environment: environment);
      expect(store?.path, sessions.path);
      expect(store?.layout, contains('"sessionDir" in its own .pi/settings.json'));
    });

    test("follows the sessionDir of the agent directory's settings", () async {
      final agentDirectory = Directory.systemTemp.createTempSync("pi-history-");
      addTearDown(() => agentDirectory.deleteSync(recursive: true));
      final moved = Directory(p.join(agentDirectory.path, "elsewhere"))..createSync();
      File(p.join(agentDirectory.path, "settings.json")).writeAsStringSync(jsonEncode({"sessionDir": moved.path}));
      const config = PluginConfig(values: {PiPluginDescriptor.binOption: null});

      final store = await PiPluginDescriptor.production().sessionHistoryStore(
        config: config,
        environment: {"PI_CODING_AGENT_DIR": agentDirectory.path},
      );
      expect(store?.path, moved.path);
      expect(store?.layout, contains("directly in this folder for every project"));
      expect(store?.layout, contains('header whose "cwd" names its project'));
    });

    test("a relative settings sessionDir keeps the default tree and names the per-project folder", () async {
      final agentDirectory = Directory.systemTemp.createTempSync("pi-history-");
      addTearDown(() => agentDirectory.deleteSync(recursive: true));
      final sessions = Directory(p.join(agentDirectory.path, "sessions"))..createSync();
      File(
        p.join(agentDirectory.path, "settings.json"),
      ).writeAsStringSync(jsonEncode({"sessionDir": ".pi/sessions"}));
      const config = PluginConfig(values: {PiPluginDescriptor.binOption: null});

      final store = await PiPluginDescriptor.production().sessionHistoryStore(
        config: config,
        environment: {"PI_CODING_AGENT_DIR": agentDirectory.path},
      );
      expect(store?.path, sessions.path);
      expect(store?.layout, contains("Pi's global settings sent new sessions to \".pi/sessions\" inside each project"));
      expect(store?.layout, contains('"sessionDir" in its own .pi/settings.json'));
    });

    test("a relative PI_CODING_AGENT_SESSION_DIR names itself and leaves out project overrides", () async {
      final agentDirectory = Directory.systemTemp.createTempSync("pi-history-");
      addTearDown(() => agentDirectory.deleteSync(recursive: true));
      final sessions = Directory(p.join(agentDirectory.path, "sessions"))..createSync();
      const config = PluginConfig(values: {PiPluginDescriptor.binOption: null});

      final store = await PiPluginDescriptor.production().sessionHistoryStore(
        config: config,
        environment: {"PI_CODING_AGENT_DIR": agentDirectory.path, "PI_CODING_AGENT_SESSION_DIR": "pi-sessions"},
      );
      expect(store?.path, sessions.path);
      expect(store?.layout, contains('PI_CODING_AGENT_SESSION_DIR sent new sessions to "pi-sessions"'));
      expect(store?.layout, isNot(contains("global settings")));
      expect(store?.layout, isNot(contains(".pi/settings.json")));
    });

    test("PI_CODING_AGENT_SESSION_DIR wins over the settings", () async {
      final agentDirectory = Directory.systemTemp.createTempSync("pi-history-");
      addTearDown(() => agentDirectory.deleteSync(recursive: true));
      final explicit = Directory(p.join(agentDirectory.path, "explicit"))..createSync();
      File(p.join(agentDirectory.path, "settings.json")).writeAsStringSync(jsonEncode({"sessionDir": "/nowhere"}));
      const config = PluginConfig(values: {PiPluginDescriptor.binOption: null});

      final store = await PiPluginDescriptor.production().sessionHistoryStore(
        config: config,
        environment: {"PI_CODING_AGENT_DIR": agentDirectory.path, "PI_CODING_AGENT_SESSION_DIR": explicit.path},
      );
      expect(store?.path, explicit.path);
      expect(store?.layout, contains("directly in this folder for every project"));
      expect(store?.layout, isNot(contains(".pi/settings.json")));
    });
  });
}

PiPluginDescriptor _descriptor({required PiPluginFactory buildPlugin}) => PiPluginDescriptor(
  buildPlugin: buildPlugin,
  versionProbeTimeout: const Duration(seconds: 1),
  statusDebounce: Duration.zero,
);

PiPlugin _plugin({
  required String binaryPath,
  required Map<String, String> storageEnvironment,
  required Map<String, String> processEnvironment,
  required PiProcessFactory processFactory,
  required SesoriMcpAccess sesoriMcp,
  required ServerClock clock,
  required String launchDirectory,
  required Duration startupExitTimeout,
  required Duration historyRpcTimeout,
  required Duration catalogTimeout,
  required Duration? Function() resolveIdleTimeout,
  required Stream<Duration?> idleTimeoutChanges,
  required Duration editorTimeout,
  required PathAccessGuard pathAccess,
}) => PiPlugin(
  binaryPath: binaryPath,
  storageEnvironment: storageEnvironment,
  processEnvironment: processEnvironment,
  processFactory: processFactory,
  sesoriMcp: sesoriMcp,
  clock: clock,
  launchDirectory: launchDirectory,
  startupExitTimeout: startupExitTimeout,
  historyRpcTimeout: historyRpcTimeout,
  catalogTimeout: catalogTimeout,
  resolveIdleTimeout: resolveIdleTimeout,
  idleTimeoutChanges: idleTimeoutChanges,
  editorTimeout: editorTimeout,
  pathAccess: pathAccess,
);

class _Host({
  @override required final HostProcessService processes,
  @override final PluginConfig config = const PluginConfig(values: {PiPluginDescriptor.binOption: null}),
  @override final String? provisionedRuntimePath,
  @override final Duration? pluginIdleTimeout = const Duration(minutes: 10),
  StartAbortSignal? startAborted,
}) implements PluginHost {
  @override
  final StartAbortSignal startAborted = startAborted ?? StartAbortSignal.never;
  @override
  Stream<Duration?> get pluginIdleTimeoutChanges => const Stream<Duration?>.empty();

  @override
  Map<String, String> get environment => const {"HOME": "/home/test", "PI_CODING_AGENT_DIR": "/profile"};

  @override
  ServerClock get clock => const ServerClock();

  @override
  final SesoriMcpAccess sesoriMcp = FakeSesoriMcpAccess(enabled: false);

  @override
  String get stateDirectory => "/state";

  @override
  PathAccessGuard get pathAccess => const AllPathsReadable();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class const _Output({required final String stdout, required final int exitCode});

class _Processes({
  final List<_Output> outputs = const [],
  final Object? spawnError,
  final int? spawnErrorAfter,
}) implements HostProcessService {
  final List<String> executables = [];
  final List<List<String>> arguments = [];
  final List<Map<String, String>?> environments = [];
  final List<int> gracefulSignals = [];
  int _index = 0;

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
    executables.add(executable);
    this.arguments.add(arguments);
    environments.add(environment);
    if (spawnError case final error?) throw error;
    if (_index == spawnErrorAfter) throw ProcessException(executable, arguments, "spawn failed");
    return _ProbeProcess(output: outputs[_index++]);
  }

  @override
  Future<ProcessIdentity?> inspect({required int pid}) async => null;

  @override
  Future<SignalResult> signalForce({required int pid}) async => _signal(
    pid: pid,
    signal: ShutdownSignal.force,
    delivered: ProcessSignal.sigkill,
  );

  @override
  Future<SignalResult> signalGraceful({required int pid}) async {
    gracefulSignals.add(pid);
    return _signal(pid: pid, signal: ShutdownSignal.graceful, delivered: ProcessSignal.sigterm);
  }

  SignalResult _signal({
    required int pid,
    required ShutdownSignal signal,
    required ProcessSignal delivered,
  }) => SignalResult(
    pid: pid,
    requestedSignal: signal,
    deliveredSignal: delivered,
    wasRequested: true,
    attemptedAt: DateTime.utc(2026, 8, 15),
  );
}

class _ProbeProcess({required _Output output}) implements SpawnedProcess {
  @override
  final Stream<List<int>> stdout = Stream.value(utf8.encode(output.stdout));

  @override
  final Future<int> exitCode = Future.value(output.exitCode);

  @override
  Stream<List<int>> get stderr => const Stream.empty();

  @override
  int get pid => 1;

  @override
  ProcessIdentity get identity => throw UnimplementedError();

  @override
  IOSink get stdin => IOSink(StreamController<List<int>>().sink);
}
