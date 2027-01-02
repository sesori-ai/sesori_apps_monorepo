import "dart:async";
import "dart:convert";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:cursor_plugin/cursor_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/memory_host_json_store.dart";

void main() {
  group("CursorPluginDescriptor.needsManagedRuntimeUpgrade", () {
    const config = PluginConfig(
      values: {
        CursorPluginDescriptor.binOption: "cursor-agent",
        CursorPluginDescriptor.apiEndpointOption: null,
      },
    );
    late Directory stateDir;

    setUp(() async {
      stateDir = await Directory.systemTemp.createTemp("cursor-upgrade");
    });

    tearDown(() async {
      if (stateDir.existsSync()) await stateDir.delete(recursive: true);
    });

    void installedVersion(String version) {
      Directory(p.join(stateDir.path, const CursorRuntimeManifest().runtimeId, version)).createSync(recursive: true);
    }

    test("repairs an incomplete pinned directory", () async {
      installedVersion(const CursorRuntimeManifest().bundledVersion.raw);

      expect(
        await const CursorPluginDescriptor().needsManagedRuntimeUpgrade(
          config: config,
          processes: _ProbeProcessService(
            spawnError: const ProcessException("cursor-agent", ["--version"], "missing", 2),
          ),
          environment: const {"PATH": "/definitely/missing"},
          stateDirectory: stateDir.path,
        ),
        isTrue,
      );
    });

    test("asks for an upgrade when a superseded version exists and PATH is absent", () async {
      installedVersion("2026.07.20-abc1234");

      expect(
        await const CursorPluginDescriptor().needsManagedRuntimeUpgrade(
          config: config,
          processes: _ProbeProcessService(
            spawnError: const ProcessException("cursor-agent", ["--version"], "missing", 2),
          ),
          environment: const {"PATH": "/definitely/missing"},
          stateDirectory: stateDir.path,
        ),
        isTrue,
      );
    });

    test("upgrades a different managed build from the bundled calendar day", () async {
      final bundled = const CursorRuntimeManifest().bundledVersion.raw;
      installedVersion("${bundled.substring(0, 10)}-different");

      expect(
        await const CursorPluginDescriptor().needsManagedRuntimeUpgrade(
          config: config,
          processes: _ProbeProcessService(
            spawnError: const ProcessException("cursor-agent", ["--version"], "missing", 2),
          ),
          environment: const {"PATH": "/definitely/missing"},
          stateDirectory: stateDir.path,
        ),
        isTrue,
      );
    });

    test("declines with an explicit binary override", () async {
      installedVersion("2026.07.20-abc1234");

      expect(
        await const CursorPluginDescriptor().needsManagedRuntimeUpgrade(
          config: const PluginConfig(values: {"bin": "/custom/cursor-agent", "api-endpoint": null}),
          processes: _ProbeProcessService(
            spawnError: const ProcessException("cursor-agent", ["--version"], "missing", 2),
          ),
          environment: const {"PATH": "/definitely/missing"},
          stateDirectory: stateDir.path,
        ),
        isFalse,
      );
    });
  });

  group("CursorPluginDescriptor.inspectSetup", () {
    const stateDirectory = "/state";
    const config = PluginConfig(
      values: {
        CursorPluginDescriptor.binOption: "cursor-agent",
        CursorPluginDescriptor.apiEndpointOption: null,
      },
    );

    test("pins the compatibility floor and the managed runtime build", () {
      expect(CursorPluginDescriptor.minVersion, "2026.09.23");
      // The managed runtime is the pinned build the manifest installs; the
      // floor above only gates a pre-installed CLI.
      expect(const CursorRuntimeManifest().bundledVersion.raw, "2026.12.29-c9d2c23");
    });

    test("advertises install without an explicit binary override", () {
      const descriptor = CursorPluginDescriptor();
      final capabilities = descriptor.managementCapabilities(config: config);

      expect(capabilities, contains(PluginControlCapability.install));
    });

    test("explicit binary overrides disable install", () {
      const explicit = PluginConfig(values: {"bin": "/custom/cursor-agent", "api-endpoint": null});
      const descriptor = CursorPluginDescriptor();
      final capabilities = descriptor.managementCapabilities(config: explicit);

      expect(capabilities, isNot(contains(PluginControlCapability.install)));
    });

    test("declares plugin-scoped session options", () {
      expect(const CursorPluginDescriptor().sessionOptionsScope, PluginSessionOptionsScope.plugin);
    });

    test("declares support for prompt attachments", () {
      expect(const CursorPluginDescriptor().supportsPromptAttachments, isTrue);
    });

    test("defers history imports while a turn runs", () {
      expect(const CursorPluginDescriptor().replaysHistoryDuringTurn, isFalse);
    });

    test("reports ready after version and read-only authentication probes", () async {
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("2026.09.23-86fc751\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 2,
            stdoutBytes: utf8.encode("Authenticated\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result = await const CursorPluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(
        result,
        const PluginSetupReady.versioned(
          runtimeVersion: "2026.09.23-86fc751",
          newerRuntimeVersion: CursorRuntimeManifest.targetVersion,
        ),
      );
      expect(processes.spawnedExecutables, ["cursor-agent", "cursor-agent"]);
      expect(processes.spawnedArguments, [
        const ["--version"],
        const ["status"],
      ]);
    });

    test("a cursor-agent that is Grok Build now says how to go on", () async {
      final result = await const CursorPluginDescriptor().inspectSetup(
        config: config,
        processes: _ProbeProcessService(
          processSequence: [
            _ProbeProcess(
              pid: 1,
              stdoutBytes: utf8.encode("grok 2.0.25 (d45bc0d81417, public 1.0.116) [unified]\n"),
              exitCode: Future<int>.value(0),
            ),
          ],
        ),
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(
        result,
        isA<PluginSetupUnknown>().having((s) => s.actionHint, "actionHint", contains("use Grok Build in Sesori")),
      );
    });

    test("bounds captured version output during setup inspection", () async {
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 3,
            stdoutBytes: utf8.encode("${List.filled(64 * 1024, "x").join()} 2026.09.23-86fc751"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 4,
            stdoutBytes: utf8.encode("missing"),
            exitCode: Future<int>.value(1),
          ),
        ],
      );

      final result = await const CursorPluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnknown>());
      expect(processes.spawnedArguments, [
        const ["--version"],
      ]);
    });

    test("logs the successful runtime probe at the probe boundary", () async {
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 10,
            stdoutBytes: utf8.encode("2026.09.23-86fc751\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 11,
            stdoutBytes: utf8.encode("Authenticated\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );
      final stderrLines = <String>[];
      final previousLogLevel = Log.level;
      try {
        Log.level = LogLevel.debug;
        await IOOverrides.runZoned(
          () async {
            const descriptor = CursorPluginDescriptor();
            expect(
              await descriptor.inspectSetup(
                config: config,
                processes: processes,
                environment: const <String, String>{},
                stateDirectory: stateDirectory,
              ),
              const PluginSetupReady.versioned(
                runtimeVersion: "2026.09.23-86fc751",
                newerRuntimeVersion: CursorRuntimeManifest.targetVersion,
              ),
            );
          },
          stderr: () => CapturingStdout(lines: stderrLines),
        );
      } finally {
        Log.level = previousLogLevel;
      }

      expect(
        stderrLines.where((line) => line.contains("[cursor] available:")),
        hasLength(1),
      );
      expect(processes.spawnedArguments, [
        const ["--version"],
        const ["status"],
      ]);
    });

    test("reports a non-provisionable missing runtime", () async {
      final processes = _ProbeProcessService(
        spawnError: const ProcessException("cursor-agent", ["--version"], "missing", 2),
      );

      final result = await const CursorPluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const {"PATH": "/definitely/missing"},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupRuntimeMissing>());
    });

    test("reports the managed runtime version selected after PATH is missing", () async {
      const manifest = CursorRuntimeManifest();
      final managedBinaryPath = manifest.managedBinaryPath(
        stateDirectory: stateDirectory,
        version: manifest.bundledVersion,
      );
      final processes = _ProbeProcessService(
        spawnOutcomes: [
          const ProcessException("cursor-agent", ["--version"], "missing", 2),
          _ProbeProcess(
            pid: 7,
            stdoutBytes: utf8.encode("${manifest.bundledVersion}\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 8,
            stdoutBytes: utf8.encode("Authenticated\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result = await const CursorPluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const {"PATH": "/definitely/missing"},
        stateDirectory: stateDirectory,
      );

      expect(
        result,
        PluginSetupReady.versioned(runtimeVersion: manifest.bundledVersion.raw, newerRuntimeVersion: null),
      );
      expect(processes.spawnedExecutables, ["cursor-agent", managedBinaryPath, managedBinaryPath]);
    });

    test("an outdated PATH CLI is authoritative and never leaks version probe text", () async {
      // A discovered PATH command blocks managed fallback even when its
      // reported version is too old. The previous floor is now below the
      // native sub-agent minimum.
      final processes = _ProbeProcessService(
        spawnOutcomes: [
          _ProbeProcess(
            pid: 12,
            stdoutBytes: utf8.encode("2026.07.16 account-secret-output\n"),
            exitCode: Future<int>.value(0),
          ),
          const ProcessException("managed-cursor-agent", ["--version"], "missing", 2),
        ],
      );

      final result = await const CursorPluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupRuntimeOutdated>());
      expect(result.runtimeVersion, "2026.07.16");
      expect(result.actionHint, isNot(contains("account-secret-output")));
      expect(processes.spawnedArguments, [
        const ["--version"],
      ]);
    });

    test("an outdated explicitly configured CLI stays unavailable", () async {
      final processes = _ProbeProcessService(
        process: _ProbeProcess(
          pid: 12,
          stdoutBytes: utf8.encode("2025.01.01\n"),
          exitCode: Future<int>.value(0),
        ),
      );

      final result = await const CursorPluginDescriptor().inspectSetup(
        config: const PluginConfig(values: {"bin": "/custom/cursor-agent", "api-endpoint": null}),
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnavailable>());
      expect(result.actionHint, contains("Update it and restart the bridge"));
    });

    test("reports unknown for an exit-zero unrecognized version", () async {
      final processes = _ProbeProcessService(
        process: _ProbeProcess(
          pid: 13,
          stdoutBytes: utf8.encode("future-version-format\n"),
          exitCode: Future<int>.value(0),
        ),
      );

      final result = await const CursorPluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnknown>());
    });

    test("reports unknown when '--version' exits non-zero", () async {
      final processes = _ProbeProcessService(
        process: _ProbeProcess(pid: 14, stdoutBytes: const <int>[], exitCode: Future<int>.value(1)),
      );

      final result = await const CursorPluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnknown>());
    });

    test("reports unknown and force-kills a hung version probe", () async {
      final processes = _ProbeProcessService(
        process: _ProbeProcess(pid: 15, stdoutBytes: const <int>[], exitCode: Completer<int>().future),
      );
      const descriptor = CursorPluginDescriptor(versionProbeTimeout: Duration(milliseconds: 20));

      final result = await descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnknown>());
      // The authoritative PATH probe is force-killed without trying managed fallback.
      expect(processes.forceSignals, equals(<int>[15]));
    });

    test("reports authentication required without starting a login flow", () async {
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 3,
            stdoutBytes: utf8.encode("2026.09.23\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 4,
            stdoutBytes: utf8.encode("Not authenticated\n"),
            exitCode: Future<int>.value(1),
          ),
        ],
      );

      final result = await const CursorPluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(
        result,
        isA<PluginSetupAuthenticationRequired>().having(
          (setup) => setup.actionHint,
          "actionHint",
          contains("`cursor-agent login`"),
        ),
      );
      expect(result.runtimeVersion, "2026.09.23");
      expect(processes.spawnedArguments, [
        const ["--version"],
        const ["status"],
      ]);
      expect(processes.spawnedArguments.expand((arguments) => arguments), isNot(contains("login")));
    });

    test("reports unknown without exposing ambiguous status output", () async {
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 5,
            stdoutBytes: utf8.encode("2026.09.23\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 6,
            stdoutBytes: utf8.encode("account-secret-output\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result = await const CursorPluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnknown>());
      expect(result.runtimeVersion, "2026.09.23");
      expect(result.actionHint, isNot(contains("account-secret-output")));
    });
  });

  group("CursorPluginDescriptor.authenticate", () {
    test("offers the link and runs Cursor's login without a browser on the computer", () async {
      const descriptor = CursorPluginDescriptor();
      const config = PluginConfig(values: {"bin": "cursor-agent", "api-endpoint": null});
      expect(
        descriptor.managementCapabilities(config: config),
        allOf(
          contains(PluginControlCapability.linkAuthentication),
          isNot(contains(PluginControlCapability.authentication)),
        ),
      );
      final stateDirectory = await Directory.systemTemp.createTemp("cursor-login");
      addTearDown(() => stateDirectory.delete(recursive: true));
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(pid: 1, stdoutBytes: utf8.encode("2026.09.23\n"), exitCode: Future<int>.value(0)),
          _ProbeProcess(
            pid: 2,
            stdoutBytes: utf8.encode("Open a browser and navigate to this link: https://cursor.com/made-up?mode=login"),
            exitCode: Future<int>.delayed(const Duration(milliseconds: 1500), () => 0),
          ),
        ],
      );

      final events = await descriptor
          .authenticate(
            target: const PluginAuthenticationTarget.computer(),
            acceptsBrowserReturn: false,
            config: config,
            processes: processes,
            environment: const {},
            stateDirectory: stateDirectory.path,
            store: const _UnusedStore(),
            aborted: StartAbortSignal.never,
          )
          .events
          .toList();

      expect(events, [
        isA<PluginAuthenticationLinkChallenge>()
            .having((event) => event.authorizationUri.toString(), "link", "https://cursor.com/made-up?mode=login")
            .having((event) => event.matchingCode, "code", isNull)
            .having((event) => event.showsHost, "showsHost", isFalse),
        isA<PluginAuthenticationCompleted>(),
      ]);
      expect(processes.spawnedArguments, [
        const ["--version"],
        const ["login"],
      ]);
      expect(processes.spawnedEnvironments.last, {"NO_OPEN_BROWSER": "1"});
    });
  });

  group("CursorPluginDescriptor.start", () {
    test("a hung status check holds up the start of Cursor for 5 seconds only", () async {
      final started = StateError("Cursor was started");
      final processes = _ProbeProcessService(
        spawnOutcomes: [
          _ProbeProcess(pid: 1, stdoutBytes: const [], exitCode: Completer<int>().future),
          started,
        ],
      );
      final factories = <AcpProcessFactory>[];
      final descriptor = CursorPluginDescriptor(
        buildPlugin:
            ({
              required String binaryPath,
              required String launchDirectory,
              required String? apiEndpoint,
              required AcpProcessFactory processFactory,
              required CursorSessionCleanupService sessionCleanupService,
              required CursorWorkspaceTrustService workspaceTrust,
              required SesoriMcpAccess? sesoriMcp,
            }) {
              factories.add(processFactory);
              throw StateError("stop after the handoff");
            },
      );
      await expectLater(descriptor.start(_StartPluginHost(processes: processes)), throwsStateError);

      final waited = Stopwatch()..start();
      await expectLater(
        factories.single(CursorBinary.launchSpec(binary: "cursor-agent", cwd: "/tmp", apiEndpoint: null)),
        throwsA(same(started)),
      );
      expect(waited.elapsed, lessThan(const Duration(seconds: 8)));
      expect(processes.spawnedArguments, [
        const ["status"],
        const ["acp"],
      ]);
    });

    test("asks Cursor's status before it starts Cursor, and only a clear no stops the start", () async {
      _ProbeProcess status(String text) =>
          _ProbeProcess(pid: 1, stdoutBytes: utf8.encode("$text\n"), exitCode: Future<int>.value(0));
      const acp = ["acp"];
      const ask = ["status"];
      final started = StateError("Cursor was started");
      final processes = _ProbeProcessService(
        spawnOutcomes: [status("Not logged in"), status("Something new"), started, started],
      );
      final factories = <AcpProcessFactory>[];
      final descriptor = CursorPluginDescriptor(
        buildPlugin:
            ({
              required String binaryPath,
              required String launchDirectory,
              required String? apiEndpoint,
              required AcpProcessFactory processFactory,
              required CursorSessionCleanupService sessionCleanupService,
              required CursorWorkspaceTrustService workspaceTrust,
              required SesoriMcpAccess? sesoriMcp,
            }) {
              factories.add(processFactory);
              throw StateError("stop after the handoff");
            },
      );
      await expectLater(descriptor.start(_StartPluginHost(processes: processes)), throwsStateError);
      Future<void> connect() =>
          factories.single(CursorBinary.launchSpec(binary: "cursor-agent", cwd: "/tmp", apiEndpoint: null));

      await expectLater(
        connect(),
        throwsA(
          isA<PluginAuthenticationRequiredException>().having(
            (error) => error.actionHint,
            "actionHint",
            contains("login"),
          ),
        ),
      );
      expect(processes.spawnedArguments, [ask]);

      await expectLater(connect(), throwsA(same(started)));
      expect(processes.spawnedArguments, [ask, ask, acp]);

      // The next start soon after doesn't ask again.
      await expectLater(connect(), throwsA(same(started)));
      expect(processes.spawnedArguments, [ask, ask, acp, acp]);
    });

    test("hands Sesori's MCP server to the plugin", () async {
      SesoriMcpAccess? handed;
      final descriptor = CursorPluginDescriptor(
        buildPlugin:
            ({
              required String binaryPath,
              required String launchDirectory,
              required String? apiEndpoint,
              required AcpProcessFactory processFactory,
              required CursorSessionCleanupService sessionCleanupService,
              required CursorWorkspaceTrustService workspaceTrust,
              required CursorSesoriServerNameRepository sesoriServerNames,
              required SesoriMcpAccess? sesoriMcp,
            }) {
              handed = sesoriMcp;
              throw StateError("stop after the handoff");
            },
      );
      final host = _StartPluginHost(processes: _ProbeProcessService(spawnError: StateError("no spawn expected")));

      expect(descriptor.injectsSesoriTools, isTrue);
      await expectLater(descriptor.start(host), throwsStateError);
      expect(handed, same(host.sesoriMcp));
    });

    for (final (bin, expected) in [
      ("bin/cursor-agent", p.absolute("bin/cursor-agent")),
      ("my-cursor-agent", "my-cursor-agent"),
    ]) {
      test("hands --cursor-bin $bin to the plugin as $expected", () async {
        String? handed;
        final descriptor = CursorPluginDescriptor(
          buildPlugin:
              ({
                required String binaryPath,
                required String launchDirectory,
                required String? apiEndpoint,
                required AcpProcessFactory processFactory,
                required CursorSessionCleanupService sessionCleanupService,
                required CursorWorkspaceTrustService workspaceTrust,
                required CursorSesoriServerNameRepository sesoriServerNames,
                required SesoriMcpAccess? sesoriMcp,
              }) {
                handed = binaryPath;
                throw StateError("stop after the handoff");
              },
        );
        final host = _StartPluginHost(
          processes: _ProbeProcessService(spawnError: StateError("no spawn expected")),
          bin: bin,
        );

        await expectLater(descriptor.start(host), throwsStateError);
        expect(handed, expected);
      });
    }

    test("does not probe persisted sessions before startup reconciliation", () async {
      final spawnedAcpProcesses = <FakeAcpProcess>[];
      final handledFrameIds = <FakeAcpProcess, Set<Object?>>{};
      var responding = true;
      final descriptor = CursorPluginDescriptor(
        buildPlugin:
            ({
              required String binaryPath,
              required String launchDirectory,
              required String? apiEndpoint,
              required AcpProcessFactory processFactory,
              required CursorSessionCleanupService sessionCleanupService,
              required CursorWorkspaceTrustService workspaceTrust,
              required CursorSesoriServerNameRepository sesoriServerNames,
              required SesoriMcpAccess? sesoriMcp,
            }) {
              return CursorPlugin(
                binaryPath: binaryPath,
                launchDirectory: launchDirectory,
                apiEndpoint: apiEndpoint,
                sesoriMcp: sesoriMcp,
                processFactory: (_) async {
                  final process = FakeAcpProcess();
                  spawnedAcpProcesses.add(process);
                  return process;
                },
                sessionCleanupService: sessionCleanupService,
                workspaceTrust: workspaceTrust,
                sesoriServerNames: sesoriServerNames,
              );
            },
      );
      final responsePump = () async {
        while (responding) {
          for (final process in spawnedAcpProcesses) {
            for (final frame in process.written) {
              final id = frame["id"];
              final processFrameIds = handledFrameIds.putIfAbsent(
                process,
                () => <Object?>{},
              );
              if (id == null || !processFrameIds.add(id)) continue;
              switch (frame["method"]) {
                case "initialize":
                  process.emit({
                    "jsonrpc": "2.0",
                    "id": id,
                    "result": const {
                      "protocolVersion": 1,
                      "agentCapabilities": <String, dynamic>{},
                      "authMethods": <Object?>[],
                    },
                  });
                case "cursor/list_available_models":
                  process.emit({
                    "jsonrpc": "2.0",
                    "id": id,
                    "result": const {"models": <Object?>[]},
                  });
              }
            }
          }
          await Future<void>.delayed(Duration.zero);
        }
      }();

      final plugin = await descriptor.start(
        _StartPluginHost(
          processes: _ProbeProcessService(
            spawnError: StateError("injected plugin must own the test process"),
          ),
        ),
      );
      responding = false;
      await responsePump;

      expect(
        spawnedAcpProcesses,
        hasLength(1),
        reason: "descriptor startup must only initialize the live ACP process",
      );

      await plugin.shutdown(budget: null);
      for (final process in spawnedAcpProcesses) {
        await process.close();
      }
    });
  });
}

class const _UnusedStore() implements HostJsonStore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StartPluginHost({@override required final HostProcessService processes, final String bin = "cursor-agent"})
    implements PluginHost {
  @override
  final SesoriMcpAccess sesoriMcp = RecordingSesoriMcpAccess(enabled: true);

  @override
  final HostJsonStore store = MemoryHostJsonStore();

  @override
  PluginConfig get config => PluginConfig(
    values: {
      CursorPluginDescriptor.binOption: bin,
      CursorPluginDescriptor.apiEndpointOption: null,
    },
  );

  @override
  Map<String, String> get environment => const {"HOME": "/tmp"};

  @override
  String? get provisionedRuntimePath => null;

  @override
  ServerClock get clock => const ServerClock();

  @override
  StartAbortSignal get startAborted => StartAbortSignal.never;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A [HostProcessService] that either throws on [spawn] (to simulate ENOENT) or
/// returns a single canned [_ProbeProcess]. Records the spawn arguments and any
/// force-kill it is asked to deliver.
class _ProbeProcessService({
  final Object? spawnError,
  final _ProbeProcess? process,
  final List<_ProbeProcess>? _processSequence,
  final List<Object>? _spawnOutcomes,
}) implements HostProcessService {
  /// Per-spawn outcomes, each either a [_ProbeProcess] to return or an error
  /// to throw — for probes that fall back from PATH to the managed runtime.
  int _nextOutcome = 0;
  int _nextProcess = 0;
  final List<String> spawnedExecutables = <String>[];
  final List<List<String>> spawnedArguments = <List<String>>[];
  final List<Map<String, String>?> spawnedEnvironments = [];
  final List<int> forceSignals = <int>[];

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
    spawnedExecutables.add(executable);
    spawnedArguments.add(List<String>.from(arguments));
    spawnedEnvironments.add(environment);
    final outcomes = _spawnOutcomes;
    if (outcomes != null) {
      final outcome = outcomes[_nextOutcome++];
      if (outcome is SpawnedProcess) return outcome;
      throw outcome;
    }
    final error = spawnError;
    if (error != null) {
      throw error;
    }
    final processSequence = _processSequence;
    if (processSequence != null) {
      return processSequence[_nextProcess++];
    }
    return process ?? fail("no fake process was configured");
  }

  @override
  Future<ProcessIdentity?> inspect({required int pid}) async => null;

  @override
  Future<SignalResult> signalGraceful({required int pid}) async => _signal(pid);

  @override
  Future<SignalResult> signalForce({required int pid}) async {
    forceSignals.add(pid);
    return _signal(pid);
  }

  SignalResult _signal(int pid) => SignalResult(
    pid: pid,
    requestedSignal: ShutdownSignal.force,
    deliveredSignal: ProcessSignal.sigkill,
    wasRequested: true,
    attemptedAt: DateTime.utc(2026, 6, 1),
  );
}

/// A canned [SpawnedProcess] with a fixed stdout payload and a caller-supplied
/// [exitCode] future (which may never complete, to simulate a hang).
class _ProbeProcess({
  @override required final int pid,
  required final List<int> _stdoutBytes,
  required final Future<int> _exitCode,
}) implements SpawnedProcess {
  @override
  Future<int> get exitCode => _exitCode;

  @override
  Stream<List<int>> get stdout => Stream<List<int>>.value(_stdoutBytes);

  @override
  Stream<List<int>> get stderr => const Stream<List<int>>.empty();

  @override
  IOSink get stdin => throw UnimplementedError();

  @override
  ProcessIdentity get identity => throw UnimplementedError();
}
