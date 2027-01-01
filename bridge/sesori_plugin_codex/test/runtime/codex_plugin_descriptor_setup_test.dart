import "dart:async";
import "dart:convert";
import "dart:io";

import "package:codex_plugin/codex_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";
import "package:test/test.dart";

void main() {
  group("CodexPluginDescriptor.needsManagedRuntimeUpgrade", () {
    const descriptor = CodexPluginDescriptor(desktopAppCliCandidates: [], newerMacAppCliCandidates: []);
    const config = PluginConfig(values: {"port": null, "bin": "codex"});
    late Directory stateDir;

    setUp(() async {
      stateDir = await Directory.systemTemp.createTemp("codex-upgrade");
    });

    tearDown(() async {
      if (stateDir.existsSync()) await stateDir.delete(recursive: true);
    });

    void installedVersion(String version) {
      Directory(p.join(stateDir.path, const CodexRuntimeManifest().runtimeId, version)).createSync(recursive: true);
    }

    Future<bool> needsUpgrade({required PluginConfig candidateConfig}) => descriptor.needsManagedRuntimeUpgrade(
      config: candidateConfig,
      processes: _ProbeProcessService(spawnError: const ProcessException("codex", ["--version"], "missing", 2)),
      environment: const {"PATH": "/definitely/missing"},
      stateDirectory: stateDir.path,
    );

    test("declines without any managed runtime on disk", () async {
      expect(await needsUpgrade(candidateConfig: config), isFalse);
    });

    test("repairs an incomplete pinned directory", () async {
      installedVersion(const CodexRuntimeManifest().bundledVersion.raw);

      expect(await needsUpgrade(candidateConfig: config), isTrue);
    });

    test("asks for an upgrade when a superseded version exists and PATH is absent", () async {
      installedVersion("0.140.0");

      expect(await needsUpgrade(candidateConfig: config), isTrue);
    });

    test("declines with an explicit binary override", () async {
      installedVersion("0.140.0");

      expect(
        await needsUpgrade(candidateConfig: const PluginConfig(values: {"port": null, "bin": "/opt/codex/bin/codex"})),
        isFalse,
      );
    });
  });

  group("CodexPluginDescriptor.inspectSetup", () {
    const stateDirectory = "/state";
    const config = PluginConfig(values: {"port": null, "bin": "codex"});
    // Probes must stay deterministic regardless of what the host machine has
    // installed, so the desktop-app candidate list is injected everywhere.
    const descriptor = CodexPluginDescriptor(desktopAppCliCandidates: [], newerMacAppCliCandidates: []);

    test("declares project-scoped session options", () {
      expect(CodexPluginDescriptor.production().sessionOptionsScope, PluginSessionOptionsScope.project);
      expect(CodexPluginDescriptor.production().supportsPromptAttachments, isTrue);
      expect(CodexPluginDescriptor.production().mcpCapabilities, {
        PluginMcpCapability.management,
        PluginMcpCapability.authentication,
        PluginMcpCapability.connectorSetup,
      });
      expect(
        CodexPluginDescriptor.production().mcpScopes,
        {PluginMcpScopeKind.harness, PluginMcpScopeKind.session},
        reason: "Codex reads harness-wide and thread MCP, not projects",
      );
      expect(
        CodexPluginDescriptor.production(),
        isA<InteractivePluginAuthenticationDescriptor>(),
      );
    });

    test("advertises install without an explicit binary override", () {
      // Every CI/dev platform this test runs on has a published codex release
      // asset, so the managed install capability is advertised.
      expect(
        descriptor.managementCapabilities(config: config),
        {
          PluginControlCapability.lifecycle,
          PluginControlCapability.setupRefresh,
          PluginControlCapability.idleTimeout,
          PluginControlCapability.authentication,
          PluginControlCapability.signInAgain,
          PluginControlCapability.install,
          if (!Platform.isWindows) PluginControlCapability.accounts,
        },
      );
    });

    test("restarts its shared app-server after the computer signs in again", () {
      // A running app-server keeps the auth.json login it started with.
      expect(descriptor.restartsAfterSignInAgain, isTrue);
    });

    test("names an unnamed account by its email", () {
      expect(descriptor.accountDefaultName, PluginAccountDefaultName.accountEmail);
      expect(descriptor.accountRemovalNotice, isNull);
    });

    test("does not advertise install with an explicit binary override", () {
      expect(
        descriptor.managementCapabilities(
          config: const PluginConfig(values: {"port": null, "bin": "/opt/codex/bin/codex"}),
        ),
        {
          PluginControlCapability.lifecycle,
          PluginControlCapability.setupRefresh,
          PluginControlCapability.idleTimeout,
          PluginControlCapability.authentication,
          PluginControlCapability.signInAgain,
          if (!Platform.isWindows) PluginControlCapability.accounts,
        },
      );
    });

    test("reports ready after version and read-only authentication probes", () async {
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 1,
            stdoutBytes: utf8.encode("codex 0.148.0\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 2,
            stdoutBytes: utf8.encode("Logged in using ChatGPT\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result = await descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(
        result,
        const PluginSetupReady.versioned(
          runtimeVersion: "0.148.0",
          newerRuntimeVersion: CodexRuntimeManifest.targetVersion,
        ),
      );
      expect(processes.spawnedExecutables, ["codex", "codex"]);
      expect(processes.spawnedArguments, [
        const ["--version"],
        const ["login", "status"],
      ]);
    });

    test("reports a missing default runtime without installing", () async {
      final processes = _ProbeProcessService(
        spawnError: const ProcessException("codex", ["--version"], "missing", 2),
      );

      final result = await descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const {"PATH": "/definitely/missing"},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupRuntimeMissing>());
    });

    test("reports an outdated PATH runtime without probing managed copies", () async {
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 7,
            stdoutBytes: utf8.encode("codex-cli 0.100.0\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result = await descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupRuntimeOutdated>());
      expect(result.runtimeVersion, "0.100.0");
      expect(processes.spawnedExecutables, ["codex"]);
    });

    test("recognizes a superseded but still supported managed runtime", () async {
      final stateDir = await Directory.systemTemp.createTemp("codex-setup");
      addTearDown(() async {
        if (stateDir.existsSync()) await stateDir.delete(recursive: true);
      });
      const manifest = CodexRuntimeManifest();
      final supersededVersion = SemanticRuntimeVersion.parse(value: "0.140.0");
      Directory(p.join(stateDir.path, manifest.runtimeId, supersededVersion.raw)).createSync(recursive: true);
      final supersededPath = manifest.managedBinaryPath(stateDirectory: stateDir.path, version: supersededVersion);
      final processes = _ProbeProcessService(
        spawnOutcomes: [
          const ProcessException("codex", ["--version"], "missing", 2),
          ProcessException(
            manifest.managedBinaryPath(stateDirectory: stateDir.path, version: manifest.bundledVersion),
            const ["--version"],
            "missing",
            2,
          ),
          _ProbeProcess(
            pid: 5,
            stdoutBytes: utf8.encode("codex 0.140.0\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 6,
            stdoutBytes: utf8.encode("Logged in using ChatGPT\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result = await descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const {"PATH": "/definitely/missing"},
        stateDirectory: stateDir.path,
      );

      expect(result, const PluginSetupReady.versioned(runtimeVersion: "0.140.0", newerRuntimeVersion: null));
      expect(processes.spawnedExecutables.last, supersededPath);
    });

    test("ignores a managed runtime below the minimum supported version", () async {
      final stateDir = await Directory.systemTemp.createTemp("codex-setup");
      addTearDown(() async {
        if (stateDir.existsSync()) await stateDir.delete(recursive: true);
      });
      const manifest = CodexRuntimeManifest();
      Directory(p.join(stateDir.path, manifest.runtimeId, "0.138.0")).createSync(recursive: true);
      final processes = _ProbeProcessService(
        spawnError: const ProcessException("codex", ["--version"], "missing", 2),
      );

      final result = await descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const {"PATH": "/definitely/missing"},
        stateDirectory: stateDir.path,
      );

      expect(result, isA<PluginSetupRuntimeMissing>());
      expect(
        processes.spawnedExecutables,
        isNot(contains(contains("0.138.0"))),
        reason: "an obsolete managed version is never a selection candidate",
      );
    });

    test("recognizes and authenticates a previously installed managed runtime", () async {
      const manifest = CodexRuntimeManifest();
      final managedBinaryPath = manifest.managedBinaryPath(
        stateDirectory: stateDirectory,
        version: manifest.bundledVersion,
      );
      final processes = _ProbeProcessService(
        spawnOutcomes: [
          const ProcessException("codex", ["--version"], "missing", 2),
          _ProbeProcess(
            pid: 3,
            stdoutBytes: utf8.encode("codex ${manifest.bundledVersion}\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 4,
            stdoutBytes: utf8.encode("Logged in using ChatGPT\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result = await descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const {"PATH": "/definitely/missing"},
        stateDirectory: stateDirectory,
      );

      expect(
        result,
        PluginSetupReady.versioned(runtimeVersion: manifest.bundledVersion.raw, newerRuntimeVersion: null),
      );
      expect(processes.spawnedExecutables, ["codex", managedBinaryPath, managedBinaryPath]);
    });

    test("falls back to a desktop-app-bundled CLI when PATH is missing", () async {
      const appCli = "/Applications/ChatGPT.app/Contents/Resources/codex";
      final processes = _ProbeProcessService(
        spawnOutcomes: [
          const ProcessException("codex", ["--version"], "missing", 2),
          _ProbeProcess(
            pid: 3,
            stdoutBytes: utf8.encode("codex-cli 0.148.0\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 4,
            stdoutBytes: utf8.encode("Logged in using ChatGPT\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result =
          await const CodexPluginDescriptor(
            desktopAppCliCandidates: [appCli],
            newerMacAppCliCandidates: [],
          ).inspectSetup(
            config: config,
            processes: processes,
            environment: const {"PATH": "/definitely/missing"},
            stateDirectory: stateDirectory,
          );

      expect(
        result,
        const PluginSetupReady.versioned(
          runtimeVersion: "0.148.0",
          newerRuntimeVersion: CodexRuntimeManifest.targetVersion,
        ),
      );
      expect(processes.spawnedExecutables, ["codex", appCli, appCli]);
    });

    group("with a newer desktop app", () {
      const newerAppCli = "/Applications/ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex";
      const olderAppCli = "/Applications/Codex.app/Contents/Resources/codex";
      const missingOnPath = ProcessException("codex", ["--version"], "missing", 2);
      _ProbeProcess answers(String output) =>
          _ProbeProcess(pid: 3, stdoutBytes: utf8.encode(output), exitCode: Future<int>.value(0));
      Future<PluginSetupStatus> inspect(_ProbeProcessService processes, {required String stateDirectory}) =>
          const CodexPluginDescriptor(
            desktopAppCliCandidates: [olderAppCli],
            newerMacAppCliCandidates: [newerAppCli],
          ).inspectSetup(
            config: config,
            processes: processes,
            environment: const {"PATH": "/definitely/missing"},
            stateDirectory: stateDirectory,
          );

      test("its CLI is used when there is no other", () async {
        final processes = _ProbeProcessService(
          spawnOutcomes: [
            missingOnPath,
            const ProcessException(olderAppCli, ["--version"], "missing", 2),
            answers("codex-cli 0.177.4\n"),
            answers("Logged in using ChatGPT\n"),
          ],
        );

        expect(
          await inspect(processes, stateDirectory: stateDirectory),
          const PluginSetupReady.versioned(
            runtimeVersion: "0.177.4",
            newerRuntimeVersion: CodexRuntimeManifest.targetVersion,
          ),
        );
        expect(processes.spawnedExecutables, ["codex", olderAppCli, newerAppCli, newerAppCli]);
      });

      test("a copy Sesori installed stays in use", () async {
        const manifest = CodexRuntimeManifest();
        final state = Directory.systemTemp.createTempSync("codex-managed-copy");
        addTearDown(() => state.deleteSync(recursive: true));
        final managed = manifest.managedBinaryPath(stateDirectory: state.path, version: manifest.bundledVersion);
        File(managed).createSync(recursive: true);
        final processes = _ProbeProcessService(
          spawnOutcomes: [
            missingOnPath,
            const ProcessException(olderAppCli, ["--version"], "missing", 2),
            answers("codex-cli ${manifest.bundledVersion}\n"),
            answers("Logged in using ChatGPT\n"),
          ],
        );

        await inspect(processes, stateDirectory: state.path);

        expect(processes.spawnedExecutables, ["codex", olderAppCli, managed, managed]);
      });
    });

    test("reports an indeterminate desktop-app fallback probe", () async {
      const manifest = CodexRuntimeManifest();
      final managedBinaryPath = manifest.managedBinaryPath(
        stateDirectory: stateDirectory,
        version: manifest.bundledVersion,
      );
      const appCli = "/Applications/ChatGPT.app/Contents/Resources/codex";
      final processes = _ProbeProcessService(
        spawnOutcomes: [
          const ProcessException("codex", ["--version"], "missing", 2),
          _ProbeProcess(
            pid: 5,
            stdoutBytes: const [],
            exitCode: Future<int>.value(7),
          ),
          ProcessException(managedBinaryPath, const ["--version"], "missing", 2),
        ],
      );

      final result =
          await const CodexPluginDescriptor(
            desktopAppCliCandidates: [appCli],
            newerMacAppCliCandidates: [],
          ).inspectSetup(
            config: config,
            processes: processes,
            environment: const {"PATH": "/definitely/missing"},
            stateDirectory: stateDirectory,
          );

      expect(result, isA<PluginSetupUnknown>());
      expect(processes.spawnedExecutables, ["codex", appCli, managedBinaryPath]);
    });

    test("keeps an indeterminate PATH probe when desktop fallbacks are absent", () async {
      const manifest = CodexRuntimeManifest();
      final managedBinaryPath = manifest.managedBinaryPath(
        stateDirectory: stateDirectory,
        version: manifest.bundledVersion,
      );
      const appCli = "/Applications/ChatGPT.app/Contents/Resources/codex";
      final processes = _ProbeProcessService(
        spawnOutcomes: [
          _ProbeProcess(
            pid: 6,
            stdoutBytes: const [],
            exitCode: Future<int>.value(7),
          ),
          const ProcessException(appCli, ["--version"], "missing", 2),
          ProcessException(managedBinaryPath, const ["--version"], "missing", 2),
        ],
      );

      final result =
          await const CodexPluginDescriptor(
            desktopAppCliCandidates: [appCli],
            newerMacAppCliCandidates: [],
          ).inspectSetup(
            config: config,
            processes: processes,
            environment: const <String, String>{},
            stateDirectory: stateDirectory,
          );

      expect(result, isA<PluginSetupUnknown>());
    });

    test("skips an outdated desktop-app CLI in favor of the managed runtime", () async {
      const manifest = CodexRuntimeManifest();
      final managedBinaryPath = manifest.managedBinaryPath(
        stateDirectory: stateDirectory,
        version: manifest.bundledVersion,
      );
      const appCli = "/Applications/ChatGPT.app/Contents/Resources/codex";
      final processes = _ProbeProcessService(
        spawnOutcomes: [
          const ProcessException("codex", ["--version"], "missing", 2),
          _ProbeProcess(
            pid: 3,
            stdoutBytes: utf8.encode("codex-cli 0.100.0\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 4,
            stdoutBytes: utf8.encode("codex ${manifest.bundledVersion}\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 5,
            stdoutBytes: utf8.encode("Logged in using ChatGPT\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result =
          await const CodexPluginDescriptor(
            desktopAppCliCandidates: [appCli],
            newerMacAppCliCandidates: [],
          ).inspectSetup(
            config: config,
            processes: processes,
            environment: const {"PATH": "/definitely/missing"},
            stateDirectory: stateDirectory,
          );

      expect(
        result,
        PluginSetupReady.versioned(runtimeVersion: manifest.bundledVersion.raw, newerRuntimeVersion: null),
      );
      expect(processes.spawnedExecutables, ["codex", appCli, managedBinaryPath, managedBinaryPath]);
    });

    test("reports a missing explicitly configured runtime", () async {
      final processes = _ProbeProcessService(
        spawnError: const ProcessException("/custom/codex", ["--version"], "missing", 2),
      );

      final result = await descriptor.inspectSetup(
        config: const PluginConfig(values: {"port": null, "bin": "/custom/codex"}),
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupRuntimeMissing>());
    });

    test("an account signs in on its own home and keeps the computer's databases", () async {
      final root = Directory.systemTemp.createTempSync("codex-account-sign-in-");
      addTearDown(() => root.deleteSync(recursive: true));
      final sharedHome = Directory("${root.path}/shared")..createSync();
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(pid: 10, stdoutBytes: utf8.encode("codex 0.177.3\n"), exitCode: Future<int>.value(0)),
          // The login app-server exits at once; only its environment matters.
          _ProbeProcess(pid: 11, stdoutBytes: const [], exitCode: Future<int>.value(1)),
        ],
      );

      final events = await descriptor
          .authenticate(
            acceptsBrowserReturn: false,
            target: const PluginAuthenticationTarget.account(accountId: "a1"),
            config: const PluginConfig(values: {"port": null, "bin": "/custom/codex"}),
            processes: processes,
            environment: {"CODEX_HOME": sharedHome.path},
            stateDirectory: "${root.path}/state",
            store: const _UnusedHostJsonStore(),
            aborted: StartAbortSignal.never,
          )
          .events
          .toList();

      final accountHome = "${root.path}/state/accounts/a1/home";
      expect(events.single, isA<PluginAuthenticationFailed>());
      expect(processes.spawnedArguments.last, contains("app-server"));
      expect(processes.spawnedEnvironments.last, {"CODEX_HOME": accountHome, "CODEX_SQLITE_HOME": sharedHome.path});
      expect(Link("$accountHome/sessions").targetSync(), "${sharedHome.path}/sessions");
    }, skip: Platform.isWindows ? "Codex accounts are macOS and Linux only" : null);

    test("forgetting an account deletes its login and keeps its home", () async {
      final root = Directory.systemTemp.createTempSync("codex-account-forget-");
      addTearDown(() => root.deleteSync(recursive: true));
      final home = Directory("${root.path}/accounts/a1/home")..createSync(recursive: true);
      File("${home.path}/auth.json").writeAsStringSync("{}");

      await descriptor.forgetAccount(accountId: "a1", store: const _UnusedHostJsonStore(), stateDirectory: root.path);

      expect(File("${home.path}/auth.json").existsSync(), isFalse);
      expect(home.existsSync(), isTrue);
    });

    test("authentication preserves abort after runtime selection", () async {
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 10,
            stdoutBytes: utf8.encode("codex 0.100.0\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final operation = descriptor.authenticate(
        acceptsBrowserReturn: false,
        target: const PluginAuthenticationTarget.computer(),
        config: const PluginConfig(
          values: {"port": null, "bin": "/custom/codex"},
        ),
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
        store: const _UnusedHostJsonStore(),
        aborted: _AbortOnThirdCheck(),
      );
      expect(operation, isA<PluginAuthenticationBrowserOperation>());
      await expectLater(
        operation.events.toList(),
        throwsA(isA<PluginStartAbortedException>()),
      );
    });

    test("reports an outdated explicitly configured runtime as unavailable", () async {
      const explicitConfig = PluginConfig(
        values: {"port": null, "bin": "/custom/codex"},
      );
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 9,
            stdoutBytes: utf8.encode("codex 0.100.0\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result = await descriptor.inspectSetup(
        config: explicitConfig,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnavailable>());
      expect(
        descriptor.managementCapabilities(config: explicitConfig),
        isNot(contains(PluginControlCapability.install)),
      );
      expect(processes.spawnedExecutables, ["/custom/codex"]);
    });

    test("reports authentication required without starting a login flow", () async {
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 3,
            stdoutBytes: utf8.encode("codex 0.148.0\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 4,
            stdoutBytes: utf8.encode("Not logged in\n"),
            exitCode: Future<int>.value(1),
          ),
        ],
      );

      final result = await descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(
        result,
        const PluginSetupAuthenticationRequired.versioned(
          actionHint: "Sign in to Codex, then retry setup detection.",
          runtimeVersion: "0.148.0",
          newerRuntimeVersion: CodexRuntimeManifest.targetVersion,
        ),
      );
      expect(processes.spawnedArguments, [
        const ["--version"],
        const ["login", "status"],
      ]);
      expect(processes.spawnedArguments, isNot(contains(const ["login"])));
    });

    test("reports ready when codex has an API key configured", () async {
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 3,
            stdoutBytes: utf8.encode("codex 0.167.2\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 4,
            stdoutBytes: utf8.encode(
              "API key configured - sk-a1b2***c3d4\nAuthentication is checked when you send a request.\n",
            ),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result = await descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(
        result,
        const PluginSetupReady.versioned(
          runtimeVersion: "0.167.2",
          newerRuntimeVersion: CodexRuntimeManifest.targetVersion,
        ),
      );
    });

    test("reports unknown without exposing ambiguous authentication output", () async {
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 5,
            stdoutBytes: utf8.encode("codex 0.148.0\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 6,
            stdoutBytes: utf8.encode("account-secret-output\n"),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result = await descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnknown>());
      expect(result.runtimeVersion, "0.148.0");
      expect(result.actionHint, isNot(contains("account-secret-output")));
    });

    test("caps authentication output while continuing to classify safely", () async {
      final oversizedOutput = "${List<String>.filled(70 * 1024, "x").join()}logged in";
      final processes = _ProbeProcessService(
        processSequence: [
          _ProbeProcess(
            pid: 7,
            stdoutBytes: utf8.encode("codex 0.148.0\n"),
            exitCode: Future<int>.value(0),
          ),
          _ProbeProcess(
            pid: 8,
            stdoutBytes: utf8.encode(oversizedOutput),
            exitCode: Future<int>.value(0),
          ),
        ],
      );

      final result = await descriptor.inspectSetup(
        config: config,
        processes: processes,
        environment: const <String, String>{},
        stateDirectory: stateDirectory,
      );

      expect(result, isA<PluginSetupUnknown>());
      expect(result.runtimeVersion, "0.148.0");
    });
  });
}

class const _UnusedHostJsonStore() implements HostJsonStore {
  @override
  HostJsonStore scope({required String directoryName}) => throw UnsupportedError("Unused child store");

  @override
  Future<void> delete({required String name}) => throw UnsupportedError("unused");

  @override
  Future<void> quarantine({required String name, required String quarantinedName}) => throw UnsupportedError("unused");

  @override
  Future<String?> readRestricted({required String name}) => read(name: name);

  @override
  Future<String?> read({required String name}) => throw UnsupportedError("unused");

  @override
  Future<String?> update({
    required String name,
    required FutureOr<String?> Function(String? current) transform,
  }) => throw UnsupportedError("unused");

  @override
  Future<void> writeRestricted({required String name, required String contents}) =>
      write(name: name, contents: contents);

  @override
  Future<void> write({required String name, required String contents}) => throw UnsupportedError("unused");
}

class _ProbeProcessService({
  final Object? spawnError,
  List<_ProbeProcess>? processSequence,
  final List<Object>? _spawnOutcomes,
}) implements HostProcessService {
  final List<_ProbeProcess> _processSequence = processSequence ?? const <_ProbeProcess>[];
  final List<String> spawnedExecutables = <String>[];
  final List<List<String>> spawnedArguments = <List<String>>[];
  final List<Map<String, String>?> spawnedEnvironments = <Map<String, String>?>[];
  int _nextProcess = 0;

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
      final outcome = outcomes[_nextProcess++];
      if (outcome is SpawnedProcess) return outcome;
      throw outcome;
    }
    final error = spawnError;
    if (error != null) throw error;
    return _processSequence[_nextProcess++];
  }

  @override
  Future<ProcessIdentity?> inspect({required int pid}) async => null;

  @override
  Future<SignalResult> signalGraceful({required int pid}) async => _signal(pid);

  @override
  Future<SignalResult> signalForce({required int pid}) async => _signal(pid);

  SignalResult _signal(int pid) => SignalResult(
    pid: pid,
    requestedSignal: ShutdownSignal.force,
    deliveredSignal: ProcessSignal.sigkill,
    wasRequested: true,
    attemptedAt: DateTime.utc(2026, 7, 18),
  );
}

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

class _AbortOnThirdCheck() implements StartAbortSignal {
  int _checks = 0;

  @override
  bool get isAborted => ++_checks >= 3;

  @override
  Future<void> get whenAborted => Completer<void>().future;
}
