import "dart:async";
import "dart:convert";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:hermes_plugin/hermes_plugin.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/memory_host_json_store.dart";

/// No Hermes profile: the descriptor tests never read a real `~/.hermes`.
Map<String, String> _noProfileEnvironment() => const {"HOME": "/nonexistent/hermes-descriptor-test-home"};

final _descriptor = HermesPluginDescriptor(profileEnvironment: _noProfileEnvironment, probed: HermesProbedVersion());

Map<String, String> _environmentWithHermesShim() {
  final pathDirectory = Directory.systemTemp.createTempSync("hermes-path-shim");
  addTearDown(() {
    if (pathDirectory.existsSync()) pathDirectory.deleteSync(recursive: true);
  });
  File("${pathDirectory.path}${Platform.pathSeparator}hermes").writeAsStringSync("shim");
  File("${pathDirectory.path}${Platform.pathSeparator}hermes.CMD").writeAsStringSync("shim");
  return {"PATH": pathDirectory.path, "PATHEXT": ".CMD;.EXE"};
}

void main() {
  group("HermesPluginDescriptor", () {
    const stateDirectory = "/state";
    const config = PluginConfig(
      values: {
        HermesPluginDescriptor.binOption: HermesBinary.defaultBinary,
      },
    );

    test("pins the identity and harness facts", () {
      expect(_descriptor.id, "hermes");
      expect(_descriptor.displayName, "Hermes Agent");
      expect(_descriptor.projectOwnership, PluginProjectOwnership.bridgeDerived);
      expect(_descriptor.sessionOptionsScope, PluginSessionOptionsScope.plugin);
      expect(
        _descriptor.supportsPromptAttachments,
        isTrue,
        reason: "Hermes advertises prompt image support",
      );
      expect(_descriptor.namesCommandInvocations, isTrue);
      expect(_descriptor.replaysHistoryDuringTurn, isFalse);
      expect(
        _descriptor.mcpCapabilities,
        isEmpty,
        reason: "Hermes has no MCP management, so a dormant Hermes must not read as merely inactive",
      );
      expect(_descriptor.mcpScopes, isEmpty);
      expect(HermesPluginDescriptor.minVersion, "0.20.0");
      expect(HermesPluginDescriptor.targetVersion, "1.1.2");
    });

    test("declares only the binary option and no install capability", () {
      final descriptor = _descriptor;
      expect(descriptor.options, hasLength(1));
      expect(descriptor.options.single.name, HermesPluginDescriptor.binOption);
      expect(
        descriptor.managementCapabilities(config: config),
        isNot(contains(PluginControlCapability.install)),
        reason: "Hermes installs itself; the bridge never manages its runtime",
      );
    });

    test("ensureRuntime resolves a supported PATH adapter", () async {
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("hermes-acp v0.20.4\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
        ],
        servesAcp: false,
      );

      final events = await _descriptor
          .ensureRuntime(
            host: _StartPluginHost(
              processes: processes,
              config: config,
              provisionedRuntimePath: null,
              environment: const {"HOME": "/tmp"},
              sesoriMcp: null,
            ),
          )
          .toList();

      expect(
        events,
        [isA<ProvisionReady>().having((event) => event.binaryPath, "binaryPath", HermesBinary.defaultBinary)],
      );
      expect(processes.spawnedArguments, [
        const ["acp", "--version"],
      ]);
    });

    test("ensureRuntime revalidates an explicit binary override", () async {
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("0.20.4\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
        ],
        servesAcp: false,
      );

      final events = await _descriptor
          .ensureRuntime(
            host: _StartPluginHost(
              processes: processes,
              config: const PluginConfig(
                values: {HermesPluginDescriptor.binOption: "/custom/hermes"},
              ),
              provisionedRuntimePath: null,
              environment: const {"HOME": "/tmp"},
              sesoriMcp: null,
            ),
          )
          .toList();

      expect(
        events,
        [isA<ProvisionReady>().having((event) => event.binaryPath, "binaryPath", "/custom/hermes")],
      );
      expect(processes.spawnedExecutables, ["/custom/hermes"]);
      expect(processes.spawnedArguments, [
        const ["acp", "--version"],
      ]);
    });

    test("reports ready after version and status probes", () async {
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("0.20.4\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 2,
            stdoutBytes: utf8.encode("Model: deepseek-v4-flash\nProvider: OpenCode Go\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
        ],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(
        result,
        const PluginSetupReady.versioned(
          runtimeVersion: "0.20.4",
          newerRuntimeVersion: HermesPluginDescriptor.targetVersion,
        ),
      );
      expect(processes.spawnedExecutables, ["hermes", "hermes"]);
      expect(processes.spawnedArguments, [
        const ["acp", "--version"],
        const ["status"],
      ]);
    });

    for (final (version, newer) in const [
      ("0.20.0", HermesPluginDescriptor.targetVersion),
      (HermesPluginDescriptor.targetVersion, null),
      ("99.0.0", null),
      ("unreadable", null),
    ]) {
      test("$version without a model hears of ${newer ?? "nothing"}", () async {
        final result = await _descriptor.inspectSetup(
          config: config,
          processes: _ProbeProcessService(
            spawnError: null,
            processSequence: [
              for (final (index, output) in ["$version\n", "Model: (not set)\nProvider: Auto\n"].indexed)
                _ProbeProcess(
                  pid: index + 1,
                  stdoutBytes: utf8.encode(output),
                  stderrBytes: const [],
                  exitCode: Future<int>.value(0),
                ),
            ],
            servesAcp: false,
          ),
          environment: const <String, String>{},
          stateDirectory: stateDirectory,
        );

        expect(result.newerRuntimeVersion, newer);
      });
    }

    test("probes status without letting Hermes finish a pending source update", () async {
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("0.21.5+2453.gd0288be\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 2,
            stdoutBytes: utf8.encode("Model: deepseek-v4-flash\nProvider: OpenCode Go\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
        ],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const {"HERMES_HOME": "/scratch/hermes-home"},
        stateDirectory: stateDirectory,
      );

      expect(
        result,
        const PluginSetupReady.versioned(
          runtimeVersion: "0.21.5+2453.gd0288be",
          newerRuntimeVersion: HermesPluginDescriptor.targetVersion,
        ),
      );
      expect(processes.spawnedArguments[1], const ["status"]);
      // Without this policy a pending self-update rebuilds Hermes' products in
      // front of `hermes status`, which outlives the probe timeout.
      expect(processes.spawnedEnvironments[1], const {
        "HERMES_HOME": "/scratch/hermes-home",
        "HERMES_DISABLE_LAZY_INSTALLS": "1",
      });
    });

    test("reports runtime missing when the PATH command cannot spawn", () async {
      final pathDirectory = await Directory.systemTemp.createTemp("hermes-missing-path");
      addTearDown(() async {
        await pathDirectory.delete(recursive: true);
      });
      final processes = _ProbeProcessService(
        spawnError: const ProcessException("hermes", [], "No such file", 2),
        processSequence: const [],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: {"PATH": pathDirectory.path},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupRuntimeMissing>());
      expect(
        (result as PluginSetupRuntimeMissing).actionHint,
        contains("Install Hermes Agent"),
      );
    });

    test("uses PATH presence rather than localized shell output to classify failures", () async {
      final pathDirectory = await Directory.systemTemp.createTemp("hermes-shell-path");
      addTearDown(() async {
        await pathDirectory.delete(recursive: true);
      });
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: const [],
            stderrBytes: utf8.encode("localized command error\n"),
            exitCode: Future<int>.value(1),
          ),
        ],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: {"PATH": pathDirectory.path},
        stateDirectory: stateDirectory,
      );
      expect(result, isA<PluginSetupRuntimeMissing>());

      File("${pathDirectory.path}${Platform.pathSeparator}hermes").writeAsStringSync("shim");
      File("${pathDirectory.path}${Platform.pathSeparator}hermes.CMD").writeAsStringSync("shim");
      final ambiguous = await _descriptor.inspectSetup(
        config: config,
        processes: _ProbeProcessService(
          spawnError: null,
          processSequence: [
            _ProbeProcess(
              pid: 2,
              stdoutBytes: const [],
              stderrBytes: utf8.encode("dependency: command not found\n"),
              exitCode: Future<int>.value(1),
            ),
          ],
          servesAcp: false,
        ),
        environment: {"PATH": pathDirectory.path, "PATHEXT": ".CMD;.EXE"},
        stateDirectory: stateDirectory,
      );
      expect(ambiguous, isA<PluginSetupUnknown>());
    });

    test("reports unknown when the host process seam fails for a non-spawn reason", () async {
      final processes = _ProbeProcessService(
        spawnError: StateError("host process seam unavailable"),
        processSequence: const [],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(
        result,
        isA<PluginSetupUnknown>(),
        reason: "a non-ENOENT spawn failure is not proof of a missing runtime",
      );
    });

    test("reports a PATH runtime outdated with an update hint for a pre-ACP install", () async {
      final environment = _environmentWithHermesShim();
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode(""),
            stderrBytes: utf8.encode("Usage: hermes ...\ninvalid choice: 'acp'\n"),
            exitCode: Future<int>.value(2),
          ),
        ],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: environment,
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupRuntimeOutdated>());
      expect(
        (result as PluginSetupRuntimeOutdated).actionHint,
        contains("Update the global Hermes Agent"),
        reason: "the binary exists but predates the acp subcommand",
      );
    });

    test("reports unknown for an unrelated ACP command failure", () async {
      final environment = _environmentWithHermesShim();
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: const [],
            stderrBytes: utf8.encode("ACP dependency: command not found\n"),
            exitCode: Future<int>.value(1),
          ),
        ],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: environment,
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnknown>());
    });

    test("reports a PATH runtime outdated when Hermes Agent is below the supported floor", () async {
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("0.19.0\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
        ],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupRuntimeOutdated>());
      expect(result.runtimeVersion, "0.19.0");
    });

    test("an outdated explicit binary points back to the configured path", () async {
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("0.19.0\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
        ],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: const PluginConfig(values: {HermesPluginDescriptor.binOption: "/custom/hermes"}),
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnavailable>());
      expect((result as PluginSetupUnavailable).actionHint, contains("configured Hermes CLI path"));
    });

    test("reports unknown when the version output is unrecognized", () async {
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("not-a-version\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
        ],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnknown>());
    });

    test("reports authentication required when no model is configured", () async {
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("0.20.4\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 2,
            stdoutBytes: utf8.encode("Model: (not set)\nProvider: none\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
        ],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupAuthenticationRequired>());
      expect(result.runtimeVersion, "0.20.4");
    });

    test("reports authentication required when a model has no provider", () async {
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("0.20.4\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 2,
            stdoutBytes: utf8.encode("Model: deepseek-v4-flash\nProvider: none\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
        ],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupAuthenticationRequired>());
      expect(result.runtimeVersion, "0.20.4");
    });

    test("reports unknown when the status command exits nonzero", () async {
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("0.20.4\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 2,
            stdoutBytes: utf8.encode("Model: deepseek-v4-flash\nProvider: OpenCode Go\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(1),
          ),
        ],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnknown>());
      expect(result.runtimeVersion, "0.20.4");
    });

    test("uses an explicit --hermes-bin override for every probe", () async {
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("0.20.4\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 2,
            stdoutBytes: utf8.encode("Model: gpt-5.4\nProvider: openai\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
        ],
        servesAcp: false,
      );

      final result = await _descriptor.inspectSetup(
        config: const PluginConfig(values: {HermesPluginDescriptor.binOption: "/custom/hermes"}),
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(
        result,
        const PluginSetupReady.versioned(
          runtimeVersion: "0.20.4",
          newerRuntimeVersion: HermesPluginDescriptor.targetVersion,
        ),
      );
      expect(processes.spawnedExecutables, ["/custom/hermes", "/custom/hermes"]);
    });

    test("start discovers models before the user creates a session", () async {
      final descriptor = _descriptor;
      final processes = _ProbeProcessService(
        spawnError: null,
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("hermes-acp v1.0.0\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 2,
            stdoutBytes: utf8.encode("Model: DeepSeek-V4-Flash\nProvider: OpenCode Go\n"),
            stderrBytes: const [],
            exitCode: Future<int>.value(0),
          ),
        ],
        servesAcp: true,
      );

      final plugin = await descriptor.start(
        _StartPluginHost(
          processes: processes,
          config: config,
          provisionedRuntimePath: "/resolved/hermes",
          environment: _emptyHome(),
          sesoriMcp: _RecordingSesoriMcp(),
        ),
      );

      final discovery = await plugin.api.getSessionOptions(
        projectId: "/repo",
        discoveryMode: PluginSessionOptionsDiscoveryMode.reuse,
      );
      final options = (discovery as PluginSessionOptionsDiscoveryObserved).options;
      final provider = options.providers.providers.single;
      expect(provider.id, "opencode-go");
      expect(provider.name, "OpenCode Go");
      expect(provider.defaultModelID, "opencode-go:deepseek-v4-flash");
      expect(
        provider.models.map((model) => model.id),
        ["opencode-go:gpt-5", "opencode-go:deepseek-v4-flash"],
      );

      expect(processes.spawnedExecutables, [
        "/resolved/hermes",
        "/resolved/hermes",
        "/resolved/hermes",
        "/resolved/hermes",
        "/resolved/hermes",
        "/resolved/hermes",
      ]);
      expect(processes.spawnedArguments, [
        const ["acp", "--version"],
        const ["status"],
        const ["acp"],
        const ["gateway", "attach", "--json"],
        const ["acp"],
        const ["sessions", "delete", "catalog-session", "--yes"],
      ]);
      // Only the status probe skips a pending Hermes source update; the agent
      // launch still runs it so the update eventually finishes.
      expect(processes.spawnedEnvironments[1]?["HERMES_DISABLE_LAZY_INSTALLS"], "1");
      expect(processes.spawnedEnvironments[2]?.containsKey("HERMES_DISABLE_LAZY_INSTALLS"), isNot(isTrue));

      await plugin.shutdown(budget: null);
      expect(processes.gracefulSignals, [101, 100]);
      // Stopping a Hermes process or a command that takes too long leaves the
      // shared gateway running: the user's own turns run there too.
      for (final lifetime in processes.lifetimes) {
        expect(
          lifetime,
          isA<ProcessEndsWithBridge>().having((it) => it.sharedHelperArguments, "sharedHelperArguments", {
            "--idle-exit",
          }),
        );
      }
    });

    for (final (version, canAttach) in [("0.23.0", false), (HermesPluginDescriptor.gatewayAttachMinVersion, true)]) {
      test("start says once whether Hermes $version can stop a deleted session's turn: $canAttach", () async {
        final processes = _ProbeProcessService(
          spawnError: null,
          processSequence: [
            for (final output in ["hermes-acp v$version\n", "Model: DeepSeek-V4-Flash\nProvider: OpenCode Go\n"])
              _ProbeProcess(
                pid: 1,
                stdoutBytes: utf8.encode(output),
                stderrBytes: const [],
                exitCode: Future<int>.value(0),
              ),
          ],
          servesAcp: true,
        );
        final logs = BufferingStdout();
        final previousLevel = Log.level;
        Log.level = LogLevel.info;
        addTearDown(() => Log.level = previousLevel);
        await IOOverrides.runZoned(() async {
          final plugin = await _descriptor.start(
            _StartPluginHost(
              processes: processes,
              config: config,
              provisionedRuntimePath: "/resolved/hermes",
              environment: _emptyHome(),
              sesoriMcp: _RecordingSesoriMcp(),
            ),
          );
          await plugin.shutdown(budget: null);
        }, stderr: () => logs);
        expect("can't be stopped on its shared gateway".allMatches(logs.text), hasLength(canAttach ? 0 : 1));
      });
    }

    group("Sesori's tools", () {
      Future<BridgePlugin> startHermes({
        required String version,
        required Map<String, String> environment,
        required _RecordingSesoriMcp sesoriMcp,
      }) async {
        final processes = _ProbeProcessService(
          spawnError: null,
          processSequence: [
            _ProbeProcess(
              pid: 1,
              stdoutBytes: utf8.encode("hermes-acp v$version\n"),
              stderrBytes: const [],
              exitCode: Future<int>.value(0),
            ),
            _ProbeProcess(
              pid: 2,
              stdoutBytes: utf8.encode("Model: DeepSeek-V4-Flash\nProvider: OpenCode Go\n"),
              stderrBytes: const [],
              exitCode: Future<int>.value(0),
            ),
          ],
          servesAcp: true,
        );
        final plugin = await _descriptor.start(
          _StartPluginHost(
            processes: processes,
            config: config,
            provisionedRuntimePath: "/resolved/hermes",
            environment: environment,
            sesoriMcp: sesoriMcp,
          ),
        );
        addTearDown(() => plugin.shutdown(budget: null));
        return plugin;
      }

      test("a Hermes older than ${HermesPluginDescriptor.sesoriToolsMinVersion} never gets them", () async {
        final sesoriMcp = _RecordingSesoriMcp();
        final plugin = await startHermes(version: "0.22.2", environment: _emptyHome(), sesoriMcp: sesoriMcp);

        expect((plugin.api as SesoriToolsPluginApi).carriesSesoriTools, isFalse);
        expect(sesoriMcp.reads, 0, reason: "no session may carry the server");
      });

      test("a profile without MCP servers of its own gets them, and loses them once it adds one", () async {
        final (:home, :environment) = _emptyHomeAt();
        final sesoriMcp = _RecordingSesoriMcp();
        final plugin = await startHermes(version: "1.0.0", environment: environment, sesoriMcp: sesoriMcp);
        final api = plugin.api as SesoriToolsPluginApi;

        expect(api.carriesSesoriTools, isTrue);

        _writeConfig(
          home: home,
          yaml: "mcp_servers:\n  github:\n    url: https://example.invalid/mcp\n",
        );
        expect(api.carriesSesoriTools, isFalse, reason: "a server added while Hermes runs closes the gate");

        _writeConfig(home: home, yaml: "mcp_servers: {}\n");
        expect(api.carriesSesoriTools, isTrue, reason: "removing it opens the gate again");
      });

      test("a profile with its own MCP servers gets them only from the release that keeps those working", () async {
        final (:home, :environment) = _emptyHomeAt();
        _writeConfig(home: home, yaml: "mcp_servers:\n  github:\n    url: https://example.invalid/mcp\n");

        for (final (version, carries) in [("1.0.7", false), ("1.0.8", true)]) {
          final plugin = await startHermes(
            version: version,
            environment: environment,
            sesoriMcp: _RecordingSesoriMcp(),
          );
          expect((plugin.api as SesoriToolsPluginApi).carriesSesoriTools, carries, reason: "Hermes $version");
        }
      });

      /// Runs the setup check, as the bridge does for every enabled plugin at
      /// startup, so [descriptor] knows Hermes [version].
      Future<void> probe({required HermesPluginDescriptor descriptor, required String version}) async {
        final processes = _ProbeProcessService(
          spawnError: null,
          processSequence: [
            _ProbeProcess(
              pid: 1,
              stdoutBytes: utf8.encode("hermes-acp v$version\n"),
              stderrBytes: const [],
              exitCode: Future<int>.value(0),
            ),
            _ProbeProcess(
              pid: 2,
              stdoutBytes: utf8.encode("Model: deepseek-v4-flash\nProvider: OpenCode Go\n"),
              stderrBytes: const [],
              exitCode: Future<int>.value(0),
            ),
          ],
          servesAcp: false,
        );
        await descriptor.inspectSetup(
          config: config,
          processes: processes,
          environment: const <String, String>{},
          stateDirectory: stateDirectory,
        );
      }

      test("while Hermes is not running, only a probed release that supports them gets on the list", () async {
        final (home: _, :environment) = _emptyHomeAt();
        final descriptor = HermesPluginDescriptor(profileEnvironment: () => environment, probed: HermesProbedVersion());
        expect(descriptor.injectsSesoriTools, isFalse, reason: "an unprobed install has no known version");

        await probe(descriptor: descriptor, version: "0.22.2");
        expect(descriptor.injectsSesoriTools, isFalse, reason: "older than the Sesori tools minimum");

        await probe(descriptor: descriptor, version: HermesPluginDescriptor.sesoriToolsMinVersion);
        expect(descriptor.injectsSesoriTools, isTrue);
      });

      test("while Hermes is not running, a profile with its own MCP servers keeps it off the list", () async {
        final (:home, :environment) = _emptyHomeAt();
        final descriptor = HermesPluginDescriptor(profileEnvironment: () => environment, probed: HermesProbedVersion());
        await probe(descriptor: descriptor, version: "1.0.0");
        expect(descriptor.injectsSesoriTools, isTrue);

        _writeConfig(home: home, yaml: "mcp_servers:\n  local:\n    command: echo-server\n");
        expect(descriptor.injectsSesoriTools, isFalse);
      });
    });
  });
}

/// A HOME with an empty `.hermes` profile, deleted after the test.
({String home, Map<String, String> environment}) _emptyHomeAt() {
  final home = Directory.systemTemp.createTempSync("hermes-descriptor-home");
  addTearDown(() => home.deleteSync(recursive: true));
  Directory("${home.path}/.hermes").createSync();
  return (home: home.path, environment: {"HOME": home.path});
}

Map<String, String> _emptyHome() => _emptyHomeAt().environment;

void _writeConfig({required String home, required String yaml}) =>
    File("$home/.hermes/config.yaml").writeAsStringSync(yaml);

class _RecordingSesoriMcp() implements SesoriMcpAccess {
  int reads = 0;

  @override
  SesoriMcpLaunch? mint() => throw StateError("Only a session the user starts mints a token");

  @override
  void bind({required SesoriMcpLaunch launch, required String backendSessionId}) =>
      throw StateError("Only a session the user starts binds a token");

  @override
  bool connected({required SesoriMcpLaunch launch}) => false;

  @override
  void resetConnection({required SesoriMcpLaunch launch}) {}

  @override
  SesoriSkillBundle? get skillBundle => null;
}

class _StartPluginHost({
  @override required final HostProcessService processes,
  @override required final PluginConfig config,
  @override required final String? provisionedRuntimePath,
  @override required final Map<String, String> environment,
  required final _RecordingSesoriMcp? _sesoriMcp,
}) implements PluginHost {
  @override
  SesoriMcpAccess get sesoriMcp {
    final sesoriMcp = _sesoriMcp;
    if (sesoriMcp == null) throw StateError("This start must not read Sesori's MCP access");
    sesoriMcp.reads += 1;
    return sesoriMcp;
  }

  @override
  final MemoryHostJsonStore store = MemoryHostJsonStore();

  @override
  ServerClock get clock => const ServerClock();

  @override
  StartAbortSignal get startAborted => StartAbortSignal.never;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A [HostProcessService] that either throws on [spawn] (to simulate ENOENT)
/// or returns canned [_ProbeProcess]es in order. Records the spawn arguments.
class _ProbeProcessService({
  required final Object? spawnError,
  required final List<_ProbeProcess> processSequence,
  required final bool servesAcp,
}) implements HostProcessService {
  int _nextProcess = 0;
  final Map<int, _AcpProcess> _acpProcesses = {};
  int _nextAcpPid = 100;
  final List<String> spawnedExecutables = <String>[];
  final List<List<String>> spawnedArguments = <List<String>>[];
  final List<Map<String, String>?> spawnedEnvironments = <Map<String, String>?>[];
  final List<int> gracefulSignals = <int>[];
  final List<ProcessLifetime> lifetimes = <ProcessLifetime>[];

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
    lifetimes.add(lifetime);
    final error = spawnError;
    if (error != null) {
      throw error;
    }
    if (servesAcp && arguments.length == 1 && arguments.single == "acp") {
      final process = _AcpProcess(pid: _nextAcpPid++);
      _acpProcesses[process.pid] = process;
      return process;
    }
    if (servesAcp && arguments.length == 4 && arguments[0] == "sessions" && arguments[1] == "delete") {
      return _ProbeProcess(
        pid: 200,
        stdoutBytes: utf8.encode("Deleted ${arguments[2]}\n"),
        stderrBytes: const [],
        exitCode: Future<int>.value(0),
      );
    }
    if (_nextProcess < processSequence.length) {
      return processSequence[_nextProcess++];
    }
    throw StateError("No canned process remains");
  }

  @override
  Future<ProcessIdentity?> inspect({required int pid}) async => null;

  @override
  Future<SignalResult> signalGraceful({required int pid}) async {
    gracefulSignals.add(pid);
    _acpProcesses[pid]?.exit(-15);
    return _signal(
      pid: pid,
      requestedSignal: ShutdownSignal.graceful,
      deliveredSignal: ProcessSignal.sigterm,
    );
  }

  @override
  Future<SignalResult> signalForce({required int pid}) async {
    _acpProcesses[pid]?.exit(-9);
    return _signal(
      pid: pid,
      requestedSignal: ShutdownSignal.force,
      deliveredSignal: ProcessSignal.sigkill,
    );
  }

  SignalResult _signal({
    required int pid,
    required ShutdownSignal requestedSignal,
    required ProcessSignal deliveredSignal,
  }) => SignalResult(
    pid: pid,
    requestedSignal: requestedSignal,
    deliveredSignal: deliveredSignal,
    wasRequested: true,
    attemptedAt: DateTime.utc(2026, 6, 1),
  );
}

/// A canned [SpawnedProcess] with fixed stdout/stderr payloads and a
/// caller-supplied [exitCode] future.
class _ProbeProcess({
  @override required final int pid,
  required final List<int> _stdoutBytes,
  required final List<int> _stderrBytes,
  required final Future<int> _exitCode,
}) implements SpawnedProcess {
  @override
  Future<int> get exitCode => _exitCode;

  @override
  Stream<List<int>> get stdout => Stream<List<int>>.value(_stdoutBytes);

  @override
  Stream<List<int>> get stderr => Stream<List<int>>.value(_stderrBytes);

  @override
  IOSink get stdin => throw UnimplementedError();

  @override
  ProcessIdentity get identity => throw UnimplementedError();
}

class _AcpProcess({@override required final int pid}) implements SpawnedProcess {
  this {
    stdin = IOSink(_InputSink(onLine: _handleLine));
  }

  final StreamController<List<int>> _stdout = StreamController<List<int>>();
  final Completer<int> _exit = Completer<int>();

  @override
  late final IOSink stdin;

  void _handleLine(String line) {
    final frame = jsonDecode(line) as Map<String, dynamic>;
    if (frame["method"] == AcpMethods.authenticate) {
      _stdout.add(
        utf8.encode(
          "${jsonEncode({"jsonrpc": "2.0", "id": frame["id"], "result": <String, dynamic>{}})}\n",
        ),
      );
      return;
    }
    if (frame["method"] == AcpMethods.sessionNew) {
      _stdout.add(
        utf8.encode(
          "${jsonEncode({
            "jsonrpc": "2.0",
            "id": frame["id"],
            "result": {
              "sessionId": "catalog-session",
              "models": {
                "currentModelId": "opencode-go:deepseek-v4-flash",
                "availableModels": [
                  {
                    "modelId": "opencode-go:deepseek-v4-flash",
                    "name": "OpenCode Go · deepseek-v4-flash",
                    "description": "Provider: OpenCode Go • current",
                  },
                  {
                    "modelId": "opencode-go:gpt-5",
                    "name": "OpenCode Go · GPT-5",
                    "description": "Provider: OpenCode Go",
                  },
                ],
              },
            },
          })}\n",
        ),
      );
      return;
    }
    if (frame["method"] != AcpMethods.initialize) return;
    _stdout.add(
      utf8.encode(
        "${jsonEncode({
          "jsonrpc": "2.0",
          "id": frame["id"],
          "result": {
            "protocolVersion": 1,
            "agentCapabilities": <String, dynamic>{},
            "authMethods": [
              {
                "id": "opencode-go",
                "name": "Configured provider",
              },
              {
                "type": "terminal",
                "id": "hermes-setup",
                "name": "Configure Hermes provider",
              },
            ],
          },
        })}\n",
      ),
    );
  }

  void exit(int code) {
    if (!_exit.isCompleted) _exit.complete(code);
    if (!_stdout.isClosed) unawaited(_stdout.close());
  }

  @override
  Future<int> get exitCode => _exit.future;

  @override
  ProcessIdentity get identity => throw UnimplementedError();

  @override
  Stream<List<int>> get stderr => const Stream.empty();

  @override
  Stream<List<int>> get stdout => _stdout.stream;
}

class _InputSink({required final void Function(String line) onLine}) implements StreamConsumer<List<int>> {
  final StringBuffer _buffer = StringBuffer();

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final bytes in stream) {
      _buffer.write(utf8.decode(bytes));
      final lines = _buffer.toString().split("\n");
      _buffer
        ..clear()
        ..write(lines.removeLast());
      lines.where((line) => line.isNotEmpty).forEach(onLine);
    }
  }

  @override
  Future<void> close() async {}
}
