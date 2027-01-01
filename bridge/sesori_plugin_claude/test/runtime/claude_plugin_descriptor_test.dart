import "dart:async";
import "dart:convert";
import "dart:io";

import "package:claude_plugin/claude_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show HostProcessCommandExecutor;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "../support/fake_claude_process.dart";
import "../support/fake_sesori_mcp_access.dart";
import "../support/memory_host_json_store.dart";

void main() {
  const config = PluginConfig(values: {ClaudePluginDescriptor.binOption: "claude"});

  group("Claude added accounts", () {
    const accountId = "account-a";
    const token = "sk-ant-oat01-account-token";

    ClaudeAccountTokenRepository tokens({required _ProcessService processes, required HostJsonStore store}) =>
        ClaudeAccountTokenRepository(
          accountId: accountId,
          statusApi: ClaudeAuthStatusApi(
            executor: HostProcessCommandExecutor(
              processes: processes,
              runInShell: false,
              includeParentEnvironment: true,
              maxCapturedOutputCharactersPerStream: null,
            ),
            binaryPath: "claude",
            environment: const {"HOME": "/Users/test"},
          ),
          storage: ClaudeAccountTokenStorage(store: store),
        );

    test("stores a token owner-only once Claude Code reports it would use it", () async {
      final store = _RestrictedStore();
      final processes = _ProcessService([
        _ProbeProcess(stdoutText: '{"loggedIn":true,"authMethod":"oauth_token"}', exitCode: Future.value(0)),
      ]);

      await tokens(processes: processes, store: store).save(token: token);

      expect(processes.arguments.single, ["auth", "status"]);
      expect(processes.environments.single, containsPair("CLAUDE_CODE_OAUTH_TOKEN", token));
      expect(store.restrictedNames, ["account-token-$accountId"]);
      expect(await ClaudeAccountTokenStorage(store: store).read(accountId: accountId), token);
    });

    test("stores nothing when another credential would take precedence", () async {
      final store = _RestrictedStore();
      final processes = _ProcessService([
        _ProbeProcess(stdoutText: '{"loggedIn":true,"authMethod":"api_key"}', exitCode: Future.value(0)),
      ]);

      await expectLater(
        tokens(processes: processes, store: store).save(token: token),
        throwsA(isA<ClaudeAccountOverriddenException>()),
      );
      expect(store.files, isEmpty);
    });

    test("forgetting an account deletes its token", () async {
      final store = _RestrictedStore();
      await ClaudeAccountTokenStorage(store: store).write(accountId: accountId, token: token);

      await const ClaudePluginDescriptor().forgetAccount(accountId: accountId, store: store, stateDirectory: "/state");

      expect(store.files, isEmpty);
    });
  });

  group("ClaudePluginDescriptor.installRuntime", () {
    late Directory home;
    late Directory pathDirectory;
    late Map<String, String> environment;

    setUp(() async {
      home = await Directory.systemTemp.createTemp("claude-home");
      pathDirectory = await Directory.systemTemp.createTemp("claude-install-path");
      environment = {"HOME": home.path, "USERPROFILE": home.path, "PATH": pathDirectory.path};
    });
    tearDown(() async {
      await home.delete(recursive: true);
      await pathDirectory.delete(recursive: true);
    });

    String installClaude() {
      final binary = File(
        [home.path, ".local", "bin", if (Platform.isWindows) "claude.exe" else "claude"].join(Platform.pathSeparator),
      )..createSync(recursive: true);
      return binary.path;
    }

    Stream<RuntimeProvisionProgress> install({
      required _ProcessService processes,
      StartAbortSignal? startAborted,
    }) => const ClaudePluginDescriptor().installRuntime(
      config: config,
      processes: processes,
      environment: environment,
      stateDirectory: "/state",
      startAborted: startAborted ?? StartAbortSignal.never,
      runtimeInUse: RuntimeInUseSignal.never,
    );

    test("runs Anthropic's installer and finds what it installed outside PATH", () async {
      final binary = installClaude();
      final processes = _ProcessService([_ProbeProcess(stdoutText: "done\n", exitCode: Future.value(0))]);

      final events = await install(processes: processes).toList();

      expect(events.first, isA<ProvisionDownloading>());
      expect(events.last, isA<ProvisionReady>().having((event) => event.binaryPath, "binaryPath", binary));
      expect(processes.arguments.single.last, contains("https://claude.ai/install."));
    });

    test("fails when the installer fails or can't run", () async {
      for (final outcome in [
        _ProbeProcess(stdoutText: "offline\n", exitCode: Future.value(6)),
        const ProcessException("bash", [], "missing", 2),
      ]) {
        final events = await install(processes: _ProcessService([outcome])).toList();
        expect(events.last, isA<ProvisionFailed>());
      }
    });

    test("stops with the bridge", () async {
      await expectLater(
        install(processes: _ProcessService([]), startAborted: _AlwaysAbortedSignal()),
        emitsInOrder([isA<ProvisionDownloading>(), emitsError(isA<PluginStartAbortedException>())]),
      );
    });

    test("setup finds the installed copy, and a claude on PATH wins over it", () async {
      final binary = installClaude();
      Future<String> checked() async {
        final processes = _ProcessService([
          _ProbeProcess(stdoutText: "2.1.237 (Claude Code)\n", exitCode: Future.value(0)),
          _ProbeProcess(stdoutText: '{"loggedIn":false}', exitCode: Future.value(1)),
        ]);
        final status = await const ClaudePluginDescriptor().inspectSetup(
          config: config,
          processes: processes,
          environment: environment,
          stateDirectory: "/state",
        );
        expect(status, isNot(isA<PluginSetupRuntimeMissing>()));
        return processes.executables.first;
      }

      expect(await checked(), binary);
      File("${pathDirectory.path}${Platform.pathSeparator}claude").writeAsStringSync("shim");
      File("${pathDirectory.path}${Platform.pathSeparator}claude.EXE").writeAsStringSync("shim");
      expect(await checked(), "claude");
    });
  });

  group("ClaudePluginDescriptor.inspectSetup", () {
    test("declares the Claude plugin contract and bare bin option", () {
      const descriptor = ClaudePluginDescriptor();
      expect(descriptor.id, "claude");
      expect(descriptor.displayName, "Claude Code");
      expect(descriptor.projectOwnership, PluginProjectOwnership.bridgeDerived);
      expect(descriptor.sessionOptionsScope, PluginSessionOptionsScope.project);
      expect(descriptor.supportsPromptAttachments, isTrue);
      expect(descriptor.namesCommandInvocations, isTrue);
      expect(descriptor.mcpCapabilities, {PluginMcpCapability.management, PluginMcpCapability.authentication});
      expect(descriptor.mcpScopes, {PluginMcpScopeKind.session}, reason: "Claude answers MCP only for a live session");
      expect(descriptor.injectsSesoriTools, isTrue);
      expect(descriptor.options.single.name, "bin");
      expect(ClaudePluginDescriptor.minVersion, "2.1.221");
      expect(ClaudePluginDescriptor.targetVersion, "2.1.358");
      expect(descriptor.managementCapabilities(config: config), contains(PluginControlCapability.authentication));
      const explicit = PluginConfig(values: {ClaudePluginDescriptor.binOption: "/custom/claude"});
      expect(descriptor.managementCapabilities(config: explicit), contains(PluginControlCapability.authentication));
      expect(descriptor.managementCapabilities(config: config), contains(PluginControlCapability.install));
      expect(
        descriptor.managementCapabilities(config: explicit),
        isNot(contains(PluginControlCapability.install)),
        reason: "an explicit binary is the user's own",
      );
      // Each session's CLI reads the computer's login when it spawns, so no restart is needed.
      expect(descriptor.managementCapabilities(config: config), contains(PluginControlCapability.signInAgain));
      expect(descriptor.restartsAfterSignInAgain, isFalse);
      expect(
        descriptor.managementCapabilities(config: config).contains(PluginControlCapability.accounts),
        Platform.isMacOS || Platform.isLinux,
        reason: "setup-token needs the host terminal, which exists only on macOS and Linux",
      );
      expect(descriptor.accountDefaultName, PluginAccountDefaultName.numbered);
      expect(descriptor.accountRemovalNotice, PluginAccountRemovalNotice.claudeAiSignInStaysActive);
    });

    test("reports ready after ordered version and typed auth probes", () async {
      final processes = _ProcessService([
        _ProbeProcess(stdoutText: "2.1.237 (Claude Code)\n", exitCode: Future.value(0)),
        _ProbeProcess(
          stdoutText: jsonEncode({
            "loggedIn": true,
            "email": "private@example.com",
            "orgName": "Private Org",
          }),
          exitCode: Future.value(0),
        ),
      ]);

      final status = await const ClaudePluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const {"PATH": "/bin"},
        stateDirectory: "/state",
      );

      expect(
        status,
        const PluginSetupReady.versioned(
          runtimeVersion: "2.1.237",
          newerRuntimeVersion: ClaudePluginDescriptor.targetVersion,
        ),
      );
      expect(processes.arguments, [
        const ["--version"],
        const ["auth", "status"],
      ]);
      expect(processes.environments, [
        const {"PATH": "/bin"},
        const {"PATH": "/bin"},
      ]);
    });

    for (final (version, newer) in const [
      ("2.1.221", ClaudePluginDescriptor.targetVersion),
      (ClaudePluginDescriptor.targetVersion, null),
      ("99.0.0", null),
      ("unreadable", null),
    ]) {
      test("a signed-out $version hears of ${newer ?? "nothing"}", () async {
        final status = await const ClaudePluginDescriptor().inspectSetup(
          config: config,
          processes: _ProcessService([
            _ProbeProcess(stdoutText: "$version (Claude Code)\n", exitCode: Future.value(0)),
            _ProbeProcess(stdoutText: jsonEncode({"loggedIn": false}), exitCode: Future.value(0)),
          ]),
          environment: const {"PATH": "/bin"},
          stateDirectory: "/state",
        );

        expect(status.newerRuntimeVersion, newer);
      });
    }

    test("reports runtime missing when the PATH command cannot spawn", () async {
      final pathDirectory = await Directory.systemTemp.createTemp("claude-missing-path");
      addTearDown(() async {
        await pathDirectory.delete(recursive: true);
      });
      final status = await const ClaudePluginDescriptor().inspectSetup(
        config: config,
        processes: _ProcessService([
          const ProcessException("claude", ["--version"], "missing", 2),
        ]),
        environment: {"PATH": pathDirectory.path},
        stateDirectory: "/state",
      );

      // Installing from Sesori is all there is to do, so there is no hint.
      expect(status, const PluginSetupRuntimeMissing(actionHint: null));
    });

    test("uses PATH presence rather than shell text to classify failures", () async {
      final pathDirectory = await Directory.systemTemp.createTemp("claude-shell-path");
      addTearDown(() async {
        await pathDirectory.delete(recursive: true);
      });
      final missing = await const ClaudePluginDescriptor().inspectSetup(
        config: config,
        processes: _ProcessService([
          _ProbeProcess(stdoutText: "localized command error\n", exitCode: Future.value(1)),
        ]),
        environment: {"PATH": pathDirectory.path},
        stateDirectory: "/state",
      );
      File("${pathDirectory.path}${Platform.pathSeparator}claude").writeAsStringSync("shim");
      File("${pathDirectory.path}${Platform.pathSeparator}claude.CMD").writeAsStringSync("shim");
      final ambiguous = await const ClaudePluginDescriptor().inspectSetup(
        config: config,
        processes: _ProcessService([
          _ProbeProcess(stdoutText: "dependency: command not found\n", exitCode: Future.value(1)),
        ]),
        environment: {"PATH": pathDirectory.path, "PATHEXT": ".CMD;.EXE"},
        stateDirectory: "/state",
      );

      expect(missing, const PluginSetupRuntimeMissing(actionHint: null));
      _expectNonReady<PluginSetupUnknown>(ambiguous);
    });

    test("reports an ambiguous spawn failure as unknown rather than missing", () async {
      final status = await const ClaudePluginDescriptor().inspectSetup(
        config: config,
        processes: _ProcessService([
          const ProcessException("claude", ["--version"], "permission denied", 13),
        ]),
        environment: const {},
        stateDirectory: "/state",
      );

      _expectNonReady<PluginSetupUnknown>(status);
    });

    test("reports a PATH runtime outdated and skips auth", () async {
      final processes = _ProcessService([
        _ProbeProcess(stdoutText: "2.1.220 (Claude Code)\n", exitCode: Future.value(0)),
      ]);

      final status = await const ClaudePluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const {},
        stateDirectory: "/state",
      );

      _expectNonReady<PluginSetupRuntimeOutdated>(status);
      expect(status.runtimeVersion, "2.1.220");
      expect(processes.arguments, [
        const ["--version"],
      ]);
    });

    test("keeps an outdated explicit binary unavailable", () async {
      final status = await const ClaudePluginDescriptor().inspectSetup(
        config: const PluginConfig(values: {ClaudePluginDescriptor.binOption: "/custom/claude"}),
        processes: _ProcessService([
          _ProbeProcess(stdoutText: "2.1.220 (Claude Code)\n", exitCode: Future.value(0)),
        ]),
        environment: const {},
        stateDirectory: "/state",
      );

      _expectNonReady<PluginSetupUnavailable>(status);
    });

    test("reports authentication required from loggedIn false only", () async {
      final processes = _ProcessService([
        _ProbeProcess(stdoutText: "2.1.237 (Claude Code)\n", exitCode: Future.value(0)),
        _ProbeProcess(
          stdoutText: '{"loggedIn":false,"email":"private@example.com"}',
          exitCode: Future.value(1),
        ),
      ]);

      final status = await const ClaudePluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const {},
        stateDirectory: "/state",
      );

      _expectNonReady<PluginSetupAuthenticationRequired>(status);
      expect(status.runtimeVersion, "2.1.237");
      expect(status.actionHint, isNot(contains("private@example.com")));
    });

    test("requires authentication when logged out even behind a gateway base URL", () async {
      final configDirectory = await Directory.systemTemp.createTemp("claude-config");
      addTearDown(() => configDirectory.delete(recursive: true));
      File("${configDirectory.path}${Platform.pathSeparator}settings.json").writeAsStringSync(
        jsonEncode({
          "env": {"ANTHROPIC_BASE_URL": "https://gateway.example.com/anthropic"},
        }),
      );

      final status = await const ClaudePluginDescriptor().inspectSetup(
        config: config,
        processes: _ProcessService([
          _ProbeProcess(stdoutText: "2.1.319 (Claude Code)\n", exitCode: Future.value(0)),
          _ProbeProcess(
            stdoutText: jsonEncode({"loggedIn": false, "authMethod": "none", "apiProvider": "firstParty"}),
            exitCode: Future.value(1),
          ),
        ]),
        environment: {"CLAUDE_CONFIG_DIR": configDirectory.path, "ANTHROPIC_BASE_URL": "http://127.0.0.1:8080"},
        stateDirectory: "/state",
      );

      _expectNonReady<PluginSetupAuthenticationRequired>(status);
    });

    test("reports unknown for malformed auth without exposing its payload", () async {
      final processes = _ProcessService([
        _ProbeProcess(stdoutText: "2.1.237 (Claude Code)\n", exitCode: Future.value(0)),
        _ProbeProcess(stdoutText: "private-account-output", exitCode: Future.value(0)),
      ]);

      final status = await const ClaudePluginDescriptor().inspectSetup(
        config: config,
        processes: processes,
        environment: const {},
        stateDirectory: "/state",
      );

      _expectNonReady<PluginSetupUnknown>(status);
      expect(status.runtimeVersion, "2.1.237");
      expect(status.actionHint, isNot(contains("private-account-output")));
    });

    test("bounds a hung version probe and force-kills it", () async {
      final process = _ProbeProcess(stdoutText: "", exitCode: Completer<int>().future);
      final processes = _ProcessService([process]);

      final status =
          await const ClaudePluginDescriptor(
            probeTimeout: Duration(milliseconds: 10),
          ).inspectSetup(
            config: config,
            processes: processes,
            environment: const {},
            stateDirectory: "/state",
          );

      _expectNonReady<PluginSetupUnknown>(status);
      expect(processes.forceSignaledPids, [process.pid]);
    });
  });

  group("ClaudePluginDescriptor.start", () {
    test("rejects an entry abort without constructing a plugin", () async {
      var constructed = false;
      final descriptor = ClaudePluginDescriptor(
        buildBridgePlugin:
            ({
              required plugin,
              required sessions,
              required processFactory,
              required clock,
              required statusDebounce,
            }) {
              constructed = true;
              return ClaudeBridgePlugin(
                plugin: plugin,
                sessions: sessions,
                processFactory: processFactory,
                clock: clock,
                statusDebounce: statusDebounce,
              );
            },
      );

      await expectLater(
        descriptor.start(_PluginHost(startAborted: _AlwaysAbortedSignal(), processes: _ProcessService([]))),
        throwsA(isA<PluginStartAbortedException>()),
      );
      expect(constructed, isFalse);
    });

    test("rolls back through shutdown on a post-construction abort", () async {
      ClaudeBridgePlugin? constructed;
      final descriptor = ClaudePluginDescriptor(
        buildBridgePlugin:
            ({
              required plugin,
              required sessions,
              required processFactory,
              required clock,
              required statusDebounce,
            }) {
              return constructed = ClaudeBridgePlugin(
                plugin: plugin,
                sessions: sessions,
                processFactory: processFactory,
                clock: clock,
                statusDebounce: statusDebounce,
              );
            },
      );

      await expectLater(
        descriptor.start(_PluginHost(startAborted: _AbortOnSecondCheck(), processes: _ProcessService([]))),
        throwsA(isA<PluginStartAbortedException>()),
      );
      expect(constructed?.currentStatus, const PluginStopped());
    });

    test("uses host spawning, degrades on spawn failure, and readies on retry", () async {
      final liveProcess = _ProbeProcess(
        stdoutText: "",
        exitCode: Completer<int>().future,
        keepStdoutOpen: true,
      );
      final processes = _ProcessService([
        const ProcessException("claude", [], "missing", 2),
        liveProcess,
      ])..answerClaudeInitialize = true;
      final plugin = await const ClaudePluginDescriptor(
        statusDebounce: Duration.zero,
      ).start(_PluginHost(startAborted: StartAbortSignal.never, processes: processes));
      addTearDown(() async {
        await plugin.shutdown(budget: null);
        await liveProcess.close();
      });

      expect(plugin.currentStatus, const PluginReady());
      await expectLater(
        plugin.api.getSessionOptions(
          projectId: Directory.systemTemp.path,
          discoveryMode: PluginSessionOptionsDiscoveryMode.reuse,
        ),
        throwsA(isA<ProcessException>()),
      );
      await _pump();
      expect(plugin.currentStatus, isA<PluginDegraded>());
      final degraded = plugin.currentStatus as PluginDegraded;
      expect(degraded.recoverable, isTrue);
      expect(degraded.userActionHint, isNotEmpty);

      await plugin.api.getSessionOptions(
        projectId: Directory.systemTemp.path,
        discoveryMode: PluginSessionOptionsDiscoveryMode.reuse,
      );
      expect(plugin.currentStatus, const PluginReady());
      expect(processes.runInShellValues, [Platform.isWindows, Platform.isWindows]);
      expect(processes.workingDirectories, everyElement(Directory.systemTemp.path));
      expect(processes.environments, everyElement(containsPair("HOME", "/Users/test")));

      liveProcess.completeExit(1);
      await _pump();
      expect(plugin.currentStatus, const PluginReady());
      expect(plugin.describe().details, {"transport": "claude-stream-json"});
    });

    test("fails a spawn in a deleted session folder without reporting a spawn failure", () async {
      final directory = await Directory.systemTemp.createTemp("claude-missing-cwd-");
      await directory.delete();
      final factory = HostClaudeProcessFactory(
        processes: _ProcessService([const ProcessException("claude", [], "No such file or directory", 2)]),
        environment: const {},
      );
      final outcomes = <ProcessSpawnOutcome>[];
      final subscription = factory.events.listen(outcomes.add);
      addTearDown(() async {
        await subscription.cancel();
        await factory.dispose();
      });

      await expectLater(
        factory.spawn(
          ClaudeProcessLaunch(
            binaryPath: "claude",
            arguments: const [],
            workingDirectory: directory.path,
            environment: const {},
          ),
        ),
        throwsA(
          isA<PluginWorkingDirectoryMissingException>()
              .having((error) => error.path, "path", directory.path)
              .having((error) => error.cause, "cause", isA<ProcessException>()),
        ),
      );
      await _pump();
      expect(outcomes, isEmpty);
    });
  });

  group("ClaudePluginDescriptor.authenticate", () {
    test("runs the configured binary's login in the state directory with the browser suppressed", () async {
      const url = "https://claude.com/cai/oauth/authorize?state=private-state";
      final login = _ProbeProcess(stdoutText: "visit: $url\n", exitCode: Completer<int>().future);
      final processes = _ProcessService([login]);

      final operation = const ClaudePluginDescriptor().authenticate(
        acceptsBrowserReturn: false,
        target: const PluginAuthenticationTarget.computer(),
        config: const PluginConfig(values: {ClaudePluginDescriptor.binOption: "/custom/claude"}),
        processes: processes,
        environment: const {"HOME": "/Users/test", "BROWSER": "firefox"},
        stateDirectory: "/state",
        store: const _UnusedStore(),
        aborted: StartAbortSignal.never,
      );
      final events = StreamIterator(operation.events);

      expect(await events.moveNext(), isTrue);
      expect(
        events.current,
        isA<PluginAuthenticationPastedCodeChallenge>().having(
          (challenge) => challenge.authorizationUri,
          "uri",
          Uri.parse(url),
        ),
      );
      login.completeExit(0);
      expect(await events.moveNext(), isTrue);
      expect(events.current, isA<PluginAuthenticationCompleted>());
      expect(await events.moveNext(), isFalse);

      expect(processes.executables, ["/custom/claude"]);
      expect(processes.arguments, [
        ["auth", "login", "--claudeai"],
      ]);
      expect(processes.workingDirectories, ["/state"]);
      expect(processes.includeParentEnvironmentValues, [isTrue]);
      expect(processes.environments, [
        {"HOME": "/Users/test", "BROWSER": "true"},
      ]);
    });

    test("signs in through the browser when the app passes the return on", testOn: "mac-os || linux", () async {
      const page =
          "https://claude.com/cai/oauth/authorize?redirect_uri=http%3A%2F%2Flocalhost%3A50123%2Fcallback&state=private-state";
      final state = await Directory.systemTemp.createTemp("claude-descriptor");
      addTearDown(() => state.delete(recursive: true));
      final login = _ProbeProcess(stdoutText: "visit: https://claude.com/code\n", exitCode: Completer<int>().future);
      final processes = _ProcessService([_ProbeProcess(stdoutText: "", exitCode: Future.value(0)), login]);

      final operation = const ClaudePluginDescriptor().authenticate(
        acceptsBrowserReturn: true,
        target: const PluginAuthenticationTarget.computer(),
        config: const PluginConfig(values: {ClaudePluginDescriptor.binOption: "/custom/claude"}),
        processes: processes,
        environment: const {"HOME": "/Users/test", "BROWSER": "firefox"},
        stateDirectory: state.path,
        store: const _UnusedStore(),
        aborted: StartAbortSignal.never,
      );
      final events = StreamIterator(operation.events);
      final first = events.moveNext();
      while (processes.executables.length < 2) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      final script = "${state.path}/claude-sign-in-browser.sh";
      expect(processes.executables, ["chmod", "/custom/claude"]);
      expect(processes.arguments.first, ["700", script]);
      expect(processes.environments.last, containsPair("BROWSER", script));
      await Process.run("bash", [script, page], environment: processes.environments.last);

      expect(await first, isTrue);
      expect(
        events.current,
        isA<PluginAuthenticationBrowserChallenge>()
            .having((it) => it.authorizationUri, "page", Uri.parse(page))
            .having((it) => it.expectedCallbackUri, "return", Uri.parse("http://localhost:50123/callback")),
      );
      login.completeExit(0);
      expect(await events.moveNext(), isTrue);
      expect(events.current, isA<PluginAuthenticationCompleted>());
      expect(await events.moveNext(), isFalse);
    });
  });
}

void _expectNonReady<T extends PluginSetupStatus>(PluginSetupStatus status) {
  expect(status, isA<T>());
  expect(status, isNot(isA<PluginSetupNotInspected>()));
  expect(status.actionHint, isNotEmpty);
}

Future<void> _pump() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

final class _PluginHost({
  @override required final StartAbortSignal startAborted,
  @override required final HostProcessService processes,
}) implements PluginHost {
  @override
  PluginConfig get config => const PluginConfig(values: {ClaudePluginDescriptor.binOption: "claude"});

  @override
  Map<String, String> get environment => const {
    "CLAUDE_CONFIG_DIR": "/tmp/claude-descriptor-test",
    "HOME": "/Users/test",
  };

  @override
  String get stateDirectory => Directory.systemTemp.path;

  @override
  HostJsonStore get store => const _UnusedStore();

  @override
  ServerClock get clock => const ServerClock();
  @override
  SesoriMcpAccess get sesoriMcp => FakeSesoriMcpAccess();
  @override
  Stream<Duration?> get pluginIdleTimeoutChanges => const Stream<Duration?>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _AlwaysAbortedSignal() implements StartAbortSignal {
  @override
  bool get isAborted => true;

  @override
  Future<void> get whenAborted => Future.value();
}

final class _AbortOnSecondCheck() implements StartAbortSignal {
  int checks = 0;

  @override
  bool get isAborted => ++checks >= 2;

  @override
  Future<void> get whenAborted => Completer<void>().future;
}

final class const _UnusedStore() implements HostJsonStore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _ProcessService(final List<Object> _outcomes) implements HostProcessService {
  final List<String> executables = [];
  final List<List<String>> arguments = [];
  final List<bool> includeParentEnvironmentValues = [];
  final List<Map<String, String>?> environments = [];
  final List<bool> runInShellValues = [];
  final List<String?> workingDirectories = [];
  final List<int> forceSignaledPids = [];
  bool answerClaudeInitialize = false;
  var _index = 0;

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
    this.arguments.add(List.unmodifiable(arguments));
    includeParentEnvironmentValues.add(includeParentEnvironment);
    environments.add(environment == null ? null : Map.unmodifiable(environment));
    runInShellValues.add(runInShell);
    workingDirectories.add(workingDirectory);
    final outcome = _outcomes[_index++];
    if (outcome is! SpawnedProcess) throw outcome;
    if (answerClaudeInitialize && outcome is _ProbeProcess) {
      unawaited(outcome.answerInitialize());
    }
    return outcome;
  }

  @override
  Future<ProcessIdentity?> inspect({required int pid}) async => null;

  @override
  Future<SignalResult> signalGraceful({required int pid}) async {
    final outcome = _outcomes.whereType<_ProbeProcess>().where((process) => process.pid == pid).firstOrNull;
    outcome?.completeExit(-15);
    return _signal(pid);
  }

  @override
  Future<SignalResult> signalForce({required int pid}) async {
    forceSignaledPids.add(pid);
    final outcome = _outcomes.whereType<_ProbeProcess>().where((process) => process.pid == pid).firstOrNull;
    outcome?.completeExit(-9);
    return _signal(pid);
  }

  SignalResult _signal(int pid) => SignalResult(
    pid: pid,
    requestedSignal: ShutdownSignal.force,
    deliveredSignal: ProcessSignal.sigkill,
    wasRequested: true,
    attemptedAt: DateTime.utc(2026, 8, 11),
  );
}

final class _ProbeProcess({
  required String stdoutText,
  required Future<int> exitCode,
  bool keepStdoutOpen = false,
}) implements SpawnedProcess {
  this : pid = _nextPid++, _stdout = StreamController<List<int>>(), _stdin = CapturingIOSink() {
    if (stdoutText.isNotEmpty) _stdout.add(utf8.encode(stdoutText));
    if (!keepStdoutOpen) unawaited(_stdout.close());
    unawaited(exitCode.then(completeExit));
  }

  static var _nextPid = 100;

  @override
  final int pid;

  final StreamController<List<int>> _stdout;
  final Completer<int> _exit = Completer<int>();
  final CapturingIOSink _stdin;

  @override
  Future<int> get exitCode => _exit.future;

  @override
  Stream<List<int>> get stdout => _stdout.stream;

  @override
  Stream<List<int>> get stderr => const Stream.empty();

  @override
  IOSink get stdin => _stdin;

  @override
  ProcessIdentity get identity => throw UnimplementedError();

  void completeExit(int code) {
    if (!_exit.isCompleted) _exit.complete(code);
  }

  Future<void> answerInitialize() async {
    for (var attempt = 0; attempt < 100; attempt++) {
      final initialize = _stdin.frames.where((frame) => frame["type"] == "control_request").firstOrNull;
      if (initialize != null) {
        final requestId = initialize.field<String>("request_id");
        _stdout.add(
          utf8.encode(
            '${jsonEncode({
              "type": "control_response",
              "response": {
                "subtype": "success",
                "request_id": requestId,
                "response": {
                  "commands": <Object?>[],
                  "models": <Object?>[],
                },
              },
            })}\n',
          ),
        );
        return;
      }
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> close() async {
    if (!_stdout.isClosed) await _stdout.close();
  }
}

final class _RestrictedStore() extends MemoryHostJsonStore {
  final List<String> restrictedNames = [];

  @override
  Future<void> writeRestricted({required String name, required String contents}) {
    restrictedNames.add(name);
    return super.writeRestricted(name: name, contents: contents);
  }
}
