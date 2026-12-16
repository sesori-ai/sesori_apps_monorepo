import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:antigravity_plugin/antigravity_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/unused_host_processes.dart";

const target = PlatformTarget(os: PlatformOs.linux, arch: PlatformArch.x64);
const explicitBinary = AntigravityRuntimeBinary(path: "/explicit/antigravity", target: target);
const managedBinary = AntigravityRuntimeBinary(path: "/managed/antigravity", target: target);

AntigravityInitializeDto initializeResult({required String agentVersion}) => AntigravityInitializeDto(
  protocolVersion: 1,
  agentInfo: AntigravityAgentInfoDto(name: AntigravityIdentity.upstreamAgentName, title: null, version: agentVersion),
  agentCapabilities: const AntigravityAgentCapabilitiesDto(
    loadSession: true,
    sessionCapabilities: AntigravitySessionCapabilitiesDto(list: true, resume: true, close: true),
    auth: AntigravityAuthCapabilitiesDto(logout: true),
  ),
  authMethods: const [AntigravityAuthMethodDto(id: "oauth-personal")],
);

class _FakeStorage({required final Map<String, AntigravityRuntimeBinaryReadResult> results})
    extends AntigravityRuntimeStorage {
  final List<String> inspectedPaths = [];

  @override
  AntigravityRuntimeBinaryReadResult inspectBinary({required String path, required PlatformTarget target}) {
    inspectedPaths.add(path);
    return results[path] ?? fail("no binary result configured for $path");
  }
}

Future<AcpProcessHandle> _unimplementedFactory(AcpLaunchSpec spec) => throw UnimplementedError();

class const _UnusedCommands() implements CommandExecutor {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAcpApi({required final List<Future<AntigravityInitializeDto> Function()> outcomes})
    extends AntigravityAcpApi {
  this
    : super(
        commands: const _UnusedCommands(),
        processes: const UnusedHostProcesses(),
        processFactory: _unimplementedFactory,
        stderrInterceptor: AcpOutputInterceptor(
          maxLineBytes: 65536,
          consumeLine: const AntigravityStderrMapper().consumeLine,
        ),
      );

  final List<AcpLaunchSpec> launches = [];

  @override
  Future<AntigravityInitializeDto> initializeOnly({
    required AcpLaunchSpec launchSpec,
    required Duration timeout,
    required StartAbortSignal abortSignal,
  }) {
    launches.add(launchSpec);
    return outcomes.removeAt(0)();
  }
}

AntigravityRuntimeService _service({required _FakeStorage storage, required _FakeAcpApi api}) =>
    AntigravityRuntimeService(
      runtimeRepository: AntigravityRuntimeRepository(
        runtimeStorage: storage,
        acpApi: api,
        launchSpecBuilder: const AntigravityLaunchSpecBuilder(),
      ),
    );

Future<AntigravityRuntimeResolution> _resolve({
  required AntigravityRuntimeService service,
  required String? explicitBinaryPath,
  required StartAbortSignal abortSignal,
}) => service.resolve(
  explicitBinaryPath: explicitBinaryPath,
  managedBinaryPath: managedBinary.path,
  geminiHome: "/isolated",
  probeEnvironment: const {"AGY_CLI_DISABLE_AUTO_UPDATE": "1"},
  target: target,
  timeout: const Duration(seconds: 5),
  abortSignal: abortSignal,
);

void main() {
  test("an explicit path is authoritative and maps its storage failure", () async {
    final failure = StateError("storage failed");
    final stackTrace = StackTrace.current;
    final storage = _FakeStorage(
      results: {
        explicitBinary.path: AntigravityRuntimeStorageFailure(cause: failure, stackTrace: stackTrace),
        managedBinary.path: const AntigravityRuntimeBinaryFound(binary: managedBinary),
      },
    );
    final result = await _resolve(
      service: _service(
        storage: storage,
        api: _FakeAcpApi(outcomes: []),
      ),
      explicitBinaryPath: explicitBinary.path,
      abortSignal: StartAbortSignal.never,
    );

    expect(
      result,
      isA<AntigravityRuntimeStorageFailed>()
          .having((failed) => failed.source, "source", AntigravityRuntimeSource.explicit)
          .having((failed) => failed.cause, "cause", same(failure))
          .having((failed) => failed.stackTrace, "stackTrace", same(stackTrace)),
    );
    expect(storage.inspectedPaths, [explicitBinary.path]);
  });

  test("maps a missing binary and a non-file without probing", () async {
    final storage = _FakeStorage(
      results: const {
        "/explicit/antigravity": AntigravityRuntimeBinaryNotAFile(),
        "/managed/antigravity": AntigravityRuntimeBinaryMissing(),
      },
    );
    final api = _FakeAcpApi(outcomes: []);
    final service = _service(storage: storage, api: api);

    expect(
      await _resolve(service: service, explicitBinaryPath: explicitBinary.path, abortSignal: StartAbortSignal.never),
      isA<AntigravityRuntimeBinaryRejected>().having(
        (rejected) => rejected.source,
        "source",
        AntigravityRuntimeSource.explicit,
      ),
    );
    expect(
      await _resolve(service: service, explicitBinaryPath: null, abortSignal: StartAbortSignal.never),
      isA<AntigravityRuntimeMissing>().having((missing) => missing.source, "source", AntigravityRuntimeSource.managed),
    );
    expect(api.launches, isEmpty);
  });

  test("selects the managed binary and launches it in the isolated profile", () async {
    final storage = _FakeStorage(
      results: const {"/managed/antigravity": AntigravityRuntimeBinaryFound(binary: managedBinary)},
    );
    final api = _FakeAcpApi(
      outcomes: [() async => initializeResult(agentVersion: AntigravityRelease.agentVersion)],
    );
    final result = await _resolve(
      service: _service(storage: storage, api: api),
      explicitBinaryPath: null,
      abortSignal: StartAbortSignal.never,
    );

    expect(
      result,
      isA<AntigravityRuntimeSelected>()
          .having((selected) => selected.source, "source", AntigravityRuntimeSource.managed)
          .having((selected) => selected.binary, "binary", managedBinary)
          .having((selected) => selected.contract.version, "version", AntigravityRelease.agentVersion)
          .having((selected) => selected.contract.listsSessions, "listsSessions", isTrue),
    );
    final launch = api.launches.single;
    expect(launch.command, managedBinary.path);
    expect(launch.args, ["acp", "--process-per-session", "--gemini-dir", "/isolated"]);
    expect(launch.environment, {"AGY_CLI_DISABLE_AUTO_UPDATE": "1"});
  });

  test("preserves an explicit probe timeout as control flow", () async {
    final timeoutFailure = TimeoutException("probe timed out");
    final storage = _FakeStorage(
      results: const {"/explicit/antigravity": AntigravityRuntimeBinaryFound(binary: explicitBinary)},
    );

    await expectLater(
      _resolve(
        service: _service(
          storage: storage,
          api: _FakeAcpApi(outcomes: [() async => throw timeoutFailure]),
        ),
        explicitBinaryPath: explicitBinary.path,
        abortSignal: StartAbortSignal.never,
      ),
      throwsA(same(timeoutFailure)),
    );
  });

  test("rechecks cancellation after the probe returns", () async {
    final controller = StartAbortController();
    final storage = _FakeStorage(
      results: const {"/managed/antigravity": AntigravityRuntimeBinaryFound(binary: managedBinary)},
    );
    final api = _FakeAcpApi(
      outcomes: [
        () async {
          controller.abort();
          return initializeResult(agentVersion: AntigravityRelease.agentVersion);
        },
      ],
    );

    await expectLater(
      _resolve(
        service: _service(storage: storage, api: api),
        explicitBinaryPath: null,
        abortSignal: controller.signal,
      ),
      throwsA(isA<PluginStartAbortedException>()),
    );
  });

  test("managed candidate inspection and initialize stay in the supplied validation context", () async {
    const candidate = AntigravityRuntimeBinary(path: "/staging/candidate/antigravity", target: target);
    final storage = _FakeStorage(
      results: const {"/staging/candidate/antigravity": AntigravityRuntimeBinaryFound(binary: candidate)},
    );
    final api = _FakeAcpApi(
      outcomes: [() async => initializeResult(agentVersion: AntigravityRelease.agentVersion)],
    );

    final result = await _service(storage: storage, api: api).validateManagedCandidate(
      binaryPath: candidate.path,
      geminiHome: "/staging/validation-state",
      probeEnvironment: const {},
      workingDirectory: "/staging/validation-cwd",
      target: target,
      timeout: const Duration(seconds: 5),
      abortSignal: StartAbortSignal.never,
    );

    expect(
      result,
      isA<AntigravityRuntimeSelected>().having(
        (selected) => selected.source,
        "source",
        AntigravityRuntimeSource.managed,
      ),
    );
    expect(storage.inspectedPaths, [candidate.path]);
    expect(api.launches.single.cwd, "/staging/validation-cwd");
    expect(api.launches.single.args, ["acp", "--process-per-session", "--gemini-dir", "/staging/validation-state"]);
  });

  test("reports every exact contract violation", () async {
    const invalid = AntigravityInitializeDto(
      protocolVersion: 2,
      agentInfo: AntigravityAgentInfoDto(name: "other", title: null, version: "other"),
      agentCapabilities: AntigravityAgentCapabilitiesDto(
        loadSession: false,
        sessionCapabilities: AntigravitySessionCapabilitiesDto(list: false, resume: false, close: false),
        auth: AntigravityAuthCapabilitiesDto(logout: false),
      ),
      authMethods: [],
    );
    final result =
        await _service(
          storage: _FakeStorage(results: const {}),
          api: _FakeAcpApi(outcomes: [() async => invalid]),
        ).validateBinary(
          source: AntigravityRuntimeSource.explicit,
          binary: explicitBinary,
          geminiHome: "/isolated",
          probeEnvironment: const {},
          workingDirectory: null,
          timeout: const Duration(seconds: 5),
          abortSignal: StartAbortSignal.never,
        );

    expect(
      result,
      isA<AntigravityRuntimeContractRejected>().having(
        (rejected) => rejected.violations,
        "violations",
        AntigravityRuntimeContractViolation.values,
      ),
    );
  });

  test("rejects an initialize version other than the pinned build", () async {
    for (final version in ["1.5.3", "1.5.30", "1.5.029", "1.5.0x1d", "${AntigravityRelease.agentVersion}+local"]) {
      final result =
          await _service(
            storage: _FakeStorage(results: const {}),
            api: _FakeAcpApi(outcomes: [() async => initializeResult(agentVersion: version)]),
          ).validateBinary(
            source: AntigravityRuntimeSource.explicit,
            binary: explicitBinary,
            geminiHome: "/isolated",
            probeEnvironment: const {},
            workingDirectory: null,
            timeout: const Duration(seconds: 5),
            abortSignal: StartAbortSignal.never,
          );

      expect(
        result,
        isA<AntigravityRuntimeContractRejected>().having(
          (rejected) => rejected.violations,
          "violations",
          [AntigravityRuntimeContractViolation.agentVersion],
        ),
        reason: version,
      );
    }
  });

  test("preserves probe failures and aborts before touching boundaries", () async {
    final failure = StateError("probe failed");
    final storage = _FakeStorage(results: const {});
    final failed =
        await _service(
          storage: storage,
          api: _FakeAcpApi(outcomes: [() async => throw failure]),
        ).validateBinary(
          source: AntigravityRuntimeSource.explicit,
          binary: explicitBinary,
          geminiHome: "/isolated",
          probeEnvironment: const {},
          workingDirectory: null,
          timeout: const Duration(seconds: 5),
          abortSignal: StartAbortSignal.never,
        );
    expect(failed, isA<AntigravityRuntimeProbeFailed>().having((failed) => failed.cause, "cause", same(failure)));

    final controller = StartAbortController()..abort();
    await expectLater(
      _resolve(
        service: _service(
          storage: storage,
          api: _FakeAcpApi(outcomes: []),
        ),
        explicitBinaryPath: null,
        abortSignal: controller.signal,
      ),
      throwsA(isA<PluginStartAbortedException>()),
    );
    expect(storage.inspectedPaths, isEmpty);
  });
}
