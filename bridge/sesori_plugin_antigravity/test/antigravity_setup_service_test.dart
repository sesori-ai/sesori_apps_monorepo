import "package:antigravity_plugin/antigravity_plugin.dart";
import "package:antigravity_plugin/src/models/antigravity_runtime_version.dart";
import "package:antigravity_plugin/src/repositories/antigravity_runtime_version_repository.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

class const _FoundRuntime({required final AntigravityRuntimeSource source}) implements AntigravityRuntimeService {
  @override
  AntigravityRuntimeCandidateResult inspect({
    required String? explicitBinaryPath,
    required String managedBinaryPath,
    required PlatformTarget target,
  }) => AntigravityRuntimeCandidateFound(
    source: source,
    binary: AntigravityRuntimeBinary(path: "/runtime/antigravity", target: target),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class const _ReportedVersion({required final String version}) implements AntigravityRuntimeVersionRepository {
  @override
  Future<AntigravityRuntimeVersionProbeResult> probe({
    required AntigravityRuntimeSource source,
    required String binaryPath,
    required Map<String, String> environment,
    required Duration timeout,
  }) async => AntigravityRuntimeVersionProbeSucceeded(
    source: source,
    version: SemanticVersion.parse(value: version),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class const _Profile({required final AntigravityAuthenticationHint hint})
    implements AntigravityProfileInspectionService {
  @override
  AntigravityAuthenticationHint inspect({required String geminiHome}) => hint;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class const _ThrowingProfile() implements AntigravityProfileInspectionService {
  @override
  AntigravityAuthenticationHint inspect({required String geminiHome}) => throw StateError("profile unavailable");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<PluginSetupStatus> _inspect({
  required AntigravityRuntimeSource source,
  required String version,
  required AntigravityProfileInspectionService profile,
}) =>
    AntigravitySetupService(
      runtime: _FoundRuntime(source: source),
      runtimeVersions: _ReportedVersion(version: version),
      profile: profile,
    ).inspect(
      explicitBinaryPath: source == AntigravityRuntimeSource.explicit ? "/runtime/antigravity" : null,
      managedBinaryPath: "/managed/antigravity",
      probeEnvironment: const {},
      target: const PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64),
      geminiHome: "/profile",
      managedInstallAvailable: source == AntigravityRuntimeSource.managed,
      timeout: const Duration(seconds: 1),
    );

void main() {
  test("the exact pinned version with a stored token is ready", () async {
    final setup = await _inspect(
      source: AntigravityRuntimeSource.managed,
      version: AntigravityRelease.agentVersion,
      profile: const _Profile(hint: AntigravityAuthenticationHint.tokenPresent),
    );

    expect(setup, isA<PluginSetupReady>());
    expect(setup.runtimeVersion, AntigravityRelease.agentVersion);
  });

  test("a missing token asks to log in from Sesori", () async {
    final setup = await _inspect(
      source: AntigravityRuntimeSource.managed,
      version: AntigravityRelease.agentVersion,
      profile: const _Profile(hint: AntigravityAuthenticationHint.authenticationRequired),
    );

    expect(setup, isA<PluginSetupAuthenticationRequired>());
    expect(setup.actionHint, "Log in from Sesori.");
    expect(setup.runtimeVersion, AntigravityRelease.agentVersion);
  });

  test("any other version is unavailable", () async {
    for (final version in ["1.5.3", "1.5.30", "1.5.29-rc.1", "${AntigravityRelease.agentVersion}+local"]) {
      final setup = await _inspect(
        source: AntigravityRuntimeSource.explicit,
        version: version,
        profile: const _Profile(hint: AntigravityAuthenticationHint.tokenPresent),
      );

      expect(setup, isA<PluginSetupUnavailable>(), reason: version);
      expect(setup.actionHint, contains("not version ${AntigravityRelease.agentVersion}"));
    }
  });

  test("retains a verified runtime version when profile inspection fails", () async {
    final managed = await _inspect(
      source: AntigravityRuntimeSource.managed,
      version: AntigravityRelease.agentVersion,
      profile: const _ThrowingProfile(),
    );
    expect(managed, isA<PluginSetupManagedInstallBlockedUnknown>());
    expect(managed.runtimeVersion, AntigravityRelease.agentVersion);

    final explicit = await _inspect(
      source: AntigravityRuntimeSource.explicit,
      version: AntigravityRelease.agentVersion,
      profile: const _ThrowingProfile(),
    );
    expect(explicit, isA<PluginSetupUnknown>());
    expect(explicit.runtimeVersion, AntigravityRelease.agentVersion);
  });
}
