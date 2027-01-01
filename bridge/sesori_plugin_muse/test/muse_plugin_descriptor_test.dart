import "dart:convert";
import "dart:io";

import "package:muse_plugin/muse_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  const defaultConfig = PluginConfig(values: {MusePluginDescriptor.binOption: "muse"});
  const customConfig = PluginConfig(values: {MusePluginDescriptor.binOption: "/custom/muse"});

  test("declares Muse's identity and seams", () {
    final descriptor = MusePluginDescriptor.production();
    expect(descriptor.id, "muse");
    expect(descriptor.displayName, "Muse Code");
    expect(descriptor.replaysHistoryDuringTurn, isFalse);
    expect(descriptor.supportsPromptAttachments, isTrue);
    // `muse serve` admits Sesori's MCP server per session, without trusting the workspace.
    expect(descriptor.injectsSesoriTools, isTrue);
    expect(descriptor.busyPromptHandling, PluginBusyPromptHandling.stopTurn);
  });

  test("offers managed install only for automatic runtime selection", () {
    final descriptor = MusePluginDescriptor.production();
    expect(descriptor.managementCapabilities(config: defaultConfig), contains(PluginControlCapability.install));
    expect(descriptor.managementCapabilities(config: customConfig), isNot(contains(PluginControlCapability.install)));
  });

  group("needsManagedRuntimeUpgrade", () {
    late Directory stateDir;

    setUp(() async {
      stateDir = await Directory.systemTemp.createTemp("muse-upgrade");
    });

    tearDown(() async {
      if (stateDir.existsSync()) await stateDir.delete(recursive: true);
    });

    test("repairs an incomplete pinned directory", () async {
      Directory("${stateDir.path}/muse/${MuseRuntimeManifest.targetVersion}").createSync(recursive: true);

      expect(
        await MusePluginDescriptor.production().needsManagedRuntimeUpgrade(
          config: defaultConfig,
          processes: _Processes(),
          environment: const {"PATH": "/definitely/missing"},
          stateDirectory: stateDir.path,
        ),
        isTrue,
      );
    });

    test("declines with an explicit binary override", () async {
      expect(
        await MusePluginDescriptor.production().needsManagedRuntimeUpgrade(
          config: customConfig,
          processes: _Processes(),
          environment: const {"PATH": "/definitely/missing"},
          stateDirectory: stateDir.path,
        ),
        isFalse,
      );
    });
  });

  group("login check", () {
    const versionOutput = _Output(stdout: "Muse Code 1.5.5 (1.5.5-R11585.1)\n", exitCode: 0);

    Future<PluginSetupStatus> inspect(_Processes processes) => MusePluginDescriptor.production().inspectSetup(
      config: defaultConfig,
      processes: processes,
      environment: const {},
      stateDirectory: "/state",
    );

    test("reports a logged-out PATH runtime as needing `muse login`", () async {
      final processes = _Processes(
        outputs: const [
          versionOutput,
          _Output(stdout: "", stderr: "muse usage: not logged in: run `muse login` first\n", exitCode: 1),
        ],
      );

      final result = await inspect(processes);

      expect(result, isA<PluginSetupAuthenticationRequired>());
      expect(result.runtimeVersion, "1.5.5");
      expect(result.actionHint, contains("muse login"));
      expect(processes.arguments.last, ["usage", "--json"]);
    });

    test("reports a logged-in PATH runtime ready", () async {
      final result = await inspect(
        _Processes(
          outputs: const [
            versionOutput,
            _Output(stdout: '{"plan":"free"}\n', exitCode: 0),
          ],
        ),
      );

      expect(result, const PluginSetupReady.versioned(runtimeVersion: "1.5.5", newerRuntimeVersion: null));
    });

    test("keeps setup ready when the login probe fails for another reason", () async {
      final result = await inspect(
        _Processes(
          outputs: const [
            versionOutput,
            _Output(stdout: "", stderr: "network unreachable\n", exitCode: 1),
          ],
        ),
      );

      expect(result, const PluginSetupReady.versioned(runtimeVersion: "1.5.5", newerRuntimeVersion: null));
    });

    test("reports setup unknown when the login probe cannot run", () async {
      final result = await inspect(_Processes(outputs: const [versionOutput]));

      expect(result, isA<PluginSetupUnknown>());
      expect(result.runtimeVersion, "1.5.5");
    });
  });

  test("reports an outdated PATH runtime without falling back to managed", () async {
    final processes = _Processes(outputs: const [_Output(stdout: "Muse Code 1.4.27 (1.4.27-R10500.1)\n", exitCode: 0)]);
    final result = await MusePluginDescriptor.production().inspectSetup(
      config: defaultConfig,
      processes: processes,
      environment: const {},
      stateDirectory: "/state",
    );

    expect(result, isA<PluginSetupRuntimeOutdated>());
    expect(result.runtimeVersion, "1.4.27");
    expect(processes.executables, ["muse"]);
  });

  test("reports a missing runtime with the managed install hint", () async {
    final result = await MusePluginDescriptor.production().inspectSetup(
      config: defaultConfig,
      processes: _Processes(),
      environment: const {"PATH": "/definitely/missing"},
      stateDirectory: "/definitely/missing/state",
    );

    expect(result, isA<PluginSetupRuntimeMissing>());
  });

  test("does not launch when runtime provisioning rejected every candidate", () async {
    await expectLater(
      MusePluginDescriptor.production().start(const _Host(provisionedRuntimePath: null)),
      throwsA(isA<PluginStartException>()),
    );
  });

  test("an aborted managed install stops before process or network work", () async {
    final controller = StartAbortController()..abort();
    await expectLater(
      MusePluginDescriptor.production()
          .installRuntime(
            config: defaultConfig,
            processes: _Processes(),
            environment: const {},
            stateDirectory: "/state",
            startAborted: controller.signal,
            runtimeInUse: RuntimeInUseSignal.never,
          )
          .toList(),
      throwsA(isA<PluginStartAbortedException>()),
    );
  });
}

class const _Host({@override required final String? provisionedRuntimePath}) implements PluginHost {
  @override
  StartAbortSignal get startAborted => StartAbortSignal.never;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class const _Output({required final String stdout, required final int exitCode, final String stderr = ""});

class _Processes({final List<_Output> outputs = const []}) implements HostProcessService {
  final List<String> executables = [];
  final List<List<String>> arguments = [];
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
    if (_index >= outputs.length) throw ProcessException(executable, arguments, "missing", 2);
    return _ProbeProcess(output: outputs[_index++]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ProbeProcess({required _Output output}) implements SpawnedProcess {
  @override
  final Stream<List<int>> stdout = Stream.value(utf8.encode(output.stdout));

  @override
  final Stream<List<int>> stderr = Stream.value(utf8.encode(output.stderr));

  @override
  final Future<int> exitCode = Future.value(output.exitCode);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
