import "dart:async";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/antigravity_acp_api.dart";
import "../api/models/antigravity_initialize_dto.dart";
import "../builders/antigravity_launch_spec_builder.dart";
import "../models/antigravity_runtime_binary.dart";
import "../models/antigravity_runtime_resolution.dart";
import "../storage/antigravity_runtime_storage.dart";

/// Maps runtime filesystem and ACP boundaries into Antigravity domain results.
class AntigravityRuntimeRepository({
  required final AntigravityRuntimeStorage _runtimeStorage,
  required final AntigravityAcpApi _acpApi,
  required final AntigravityLaunchSpecBuilder _launchSpecBuilder,
}) {
  AntigravityRuntimeCandidateResult inspectBinary({
    required AntigravityRuntimeSource source,
    required String path,
    required PlatformTarget target,
  }) => switch (_runtimeStorage.inspectBinary(path: path, target: target)) {
    AntigravityRuntimeBinaryFound(:final binary) => AntigravityRuntimeCandidateFound(source: source, binary: binary),
    AntigravityRuntimeBinaryMissing() => AntigravityRuntimeCandidateMissing(source: source),
    AntigravityRuntimeBinaryNotAFile() => AntigravityRuntimeCandidateRejected(source: source),
    AntigravityRuntimeStorageFailure(:final cause, :final stackTrace) => AntigravityRuntimeCandidateStorageFailed(
      source: source,
      cause: cause,
      stackTrace: stackTrace,
    ),
  };

  Future<AntigravityRuntimeProbeResult> probe({
    required AntigravityRuntimeSource source,
    required AntigravityRuntimeBinary binary,
    required String geminiHome,
    required Map<String, String> environment,
    required String? workingDirectory,
    required Duration timeout,
    required StartAbortSignal abortSignal,
  }) async {
    try {
      final dto = await _acpApi.initializeOnly(
        launchSpec: _launchSpecBuilder.build(
          binary: binary,
          geminiHome: geminiHome,
          cwd: workingDirectory,
          environment: environment,
        ),
        timeout: timeout,
        abortSignal: abortSignal,
      );
      final capabilities = dto.agentCapabilities;
      return AntigravityRuntimeProbeCompleted(
        source: source,
        binary: binary,
        snapshot: AntigravityRuntimeProbeSnapshot(
          protocolVersion: dto.protocolVersion,
          agentName: dto.agentInfo?.name,
          agentVersion: switch (dto.agentInfo?.version) {
            // Only the canonical spelling counts: "1.5.029" and "1.5.0x1d" also parse as 1.5.29.
            final String version => switch (SemanticVersion.tryParse(value: version)) {
              final SemanticVersion parsed when parsed.toString() == version => parsed,
              _ => null,
            },
            null => null,
          },
          loadsSessions: capabilities?.loadSession ?? false,
          listsSessions: capabilities?.sessionCapabilities?.list ?? false,
          resumesSessions: capabilities?.sessionCapabilities?.resume ?? false,
          logsOutAuthentication: capabilities?.auth?.logout ?? false,
          authenticationMethodIds: {
            for (final method in dto.authMethods ?? const <AntigravityAuthMethodDto>[])
              if (method.id case final String id) id,
          },
        ),
      );
    } on PluginStartAbortedException {
      rethrow;
    } on TimeoutException {
      rethrow;
    } on Object catch (error, stackTrace) {
      return AntigravityRuntimeProbeBoundaryFailed(
        source: source,
        binary: binary,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }
}
