import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:antigravity_plugin/antigravity_plugin.dart";
import "package:antigravity_plugin/src/api/models/antigravity_version_dto.dart";
import "package:antigravity_plugin/src/models/antigravity_runtime_version.dart";
import "package:antigravity_plugin/src/repositories/antigravity_runtime_version_repository.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/unused_host_processes.dart";

class const _UnusedCommands() implements CommandExecutor {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _VersionApi({required final Future<AntigravityVersionDto> Function() outcome}) extends AntigravityAcpApi {
  this
    : super(
        commands: const _UnusedCommands(),
        processes: const UnusedHostProcesses(),
        processFactory: (_) async => throw UnimplementedError(),
        stderrInterceptor: AcpOutputInterceptor(maxLineBytes: 1, consumeLine: ({required line}) => false),
      );

  @override
  Future<AntigravityVersionDto> version({
    required String binaryPath,
    required Map<String, String> environment,
    required Duration timeout,
  }) => outcome();
}

void main() {
  const source = AntigravityRuntimeSource.explicit;

  Future<AntigravityRuntimeVersionProbeResult> probe({
    required Future<AntigravityVersionDto> Function() outcome,
  }) => AntigravityRuntimeVersionRepository(api: _VersionApi(outcome: outcome)).probe(
    source: source,
    binaryPath: "/runtime/antigravity",
    environment: const {},
    timeout: const Duration(seconds: 1),
  );

  test("maps a usable API DTO into a runtime-domain success", () async {
    final result = await probe(
      outcome: () async => const AntigravityVersionDto(exitCode: 0, version: AntigravityRelease.agentVersion),
    );

    expect(
      result,
      isA<AntigravityRuntimeVersionProbeSucceeded>()
          .having((success) => success.source, "source", source)
          .having((success) => success.version.toString(), "version", AntigravityRelease.agentVersion),
    );
  });

  test("maps the printed version to a typed value that orders numerically", () async {
    final result = await probe(outcome: () async => const AntigravityVersionDto(exitCode: 0, version: "1.5.29"));

    expect(result, isA<AntigravityRuntimeVersionProbeSucceeded>());
    final version = (result as AntigravityRuntimeVersionProbeSucceeded).version;
    // As strings, "1.5.29" sorts before "1.5.3".
    expect(version.compareTo(SemanticVersion.parse(value: "1.5.3")), greaterThan(0));
    expect(version.compareTo(AntigravityRelease.pinnedAgentVersion), 0);
  });

  test("rejects non-canonical spellings that parse to the pinned version", () async {
    for (final printed in ["1.5.029", "1.5.0x1d"]) {
      final result = await probe(outcome: () async => AntigravityVersionDto(exitCode: 0, version: printed));

      expect(result, isA<AntigravityRuntimeVersionProbeRejected>(), reason: printed);
    }
  });

  test("maps nonzero and missing-version DTOs without exposing command output", () async {
    for (final dto in const [
      AntigravityVersionDto(exitCode: 23, version: AntigravityRelease.agentVersion),
      AntigravityVersionDto(exitCode: 0, version: null),
    ]) {
      final result = await probe(outcome: () async => dto);

      expect(
        result,
        isA<AntigravityRuntimeVersionProbeRejected>()
            .having((rejected) => rejected.source, "source", source)
            .having((rejected) => rejected.exitCode, "exitCode", dto.exitCode),
      );
    }
  });

  test("logs an API failure locally and retains its cause in the domain failure", () async {
    final logs = BufferingStdout();
    final failure = StateError("synthetic version failure");
    final previousLevel = Log.level;
    late AntigravityRuntimeVersionProbeResult result;
    try {
      Log.level = LogLevel.debug;
      await IOOverrides.runZoned(
        () async => result = await probe(outcome: () async => throw failure),
        stderr: () => logs,
      );
    } finally {
      Log.level = previousLevel;
    }

    expect(
      result,
      isA<AntigravityRuntimeVersionProbeFailed>()
          .having((failed) => failed.source, "source", source)
          .having((failed) => failed.cause, "cause", same(failure))
          .having((failed) => failed.stackTrace.toString(), "stackTrace", isNotEmpty),
    );
    expect(logs.text, contains("synthetic version failure"));
    expect(logs.text, contains("/runtime/antigravity"));
  });
}
