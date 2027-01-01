import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../foundation/antigravity_release.dart";
import "../models/antigravity_profile.dart";
import "../models/antigravity_runtime_resolution.dart";
import "../models/antigravity_runtime_version.dart";
import "../repositories/antigravity_runtime_version_repository.dart";
import "antigravity_profile_inspection_service.dart";
import "antigravity_runtime_service.dart";

/// Combines bounded runtime validation with read-only isolated-profile inspection.
class AntigravitySetupService({
  required final AntigravityRuntimeService _runtime,
  required final AntigravityRuntimeVersionRepository _runtimeVersions,
  required final AntigravityProfileInspectionService _profile,
}) {
  static const _undetermined = "Antigravity setup could not be determined. Check the local runtime and retry.";

  Future<PluginSetupStatus> inspect({
    required String? explicitBinaryPath,
    required String managedBinaryPath,
    required Map<String, String> probeEnvironment,
    required PlatformTarget target,
    required String geminiHome,
    required bool managedInstallAvailable,
    required Duration timeout,
  }) async {
    final runtime = _runtime.inspect(
      explicitBinaryPath: explicitBinaryPath,
      managedBinaryPath: managedBinaryPath,
      target: target,
    );
    switch (runtime) {
      case AntigravityRuntimeCandidateFound(:final source, :final binary):
        return await _inspectFoundRuntime(
          source: source,
          binaryPath: binary.path,
          probeEnvironment: probeEnvironment,
          geminiHome: geminiHome,
          managedInstallAvailable: managedInstallAvailable,
          timeout: timeout,
        );
      case AntigravityRuntimeCandidateMissing(:final source):
        return PluginSetupRuntimeMissing(
          actionHint: source == AntigravityRuntimeSource.explicit
              ? "Fix the configured Antigravity runtime, then restart the bridge."
              : managedInstallAvailable
              ? "Install Google's official proprietary Antigravity runtime from Sesori after reviewing Google's "
                    "terms (https://antigravity.google/terms) and documentation (https://antigravity.google/docs/), "
                    "or configure the official binary locally."
              : "Configure the official Antigravity CLI binary, then retry setup detection.",
        );
      case AntigravityRuntimeCandidateRejected(:final source):
        return _invalidRuntime(source: source, managedInstallAvailable: managedInstallAvailable);
      case AntigravityRuntimeCandidateStorageFailed(:final source, :final cause, :final stackTrace):
        Log.w("[antigravity] setup runtime inspection failed", cause, stackTrace);
        return switch (source) {
          AntigravityRuntimeSource.managed => const PluginSetupManagedInstallBlockedUnknown(
            actionHint: _undetermined,
            runtimeVersion: null,
          ),
          AntigravityRuntimeSource.explicit => const PluginSetupUnknown(actionHint: _undetermined),
        };
    }
  }

  Future<PluginSetupStatus> _inspectFoundRuntime({
    required AntigravityRuntimeSource source,
    required String binaryPath,
    required Map<String, String> probeEnvironment,
    required String geminiHome,
    required bool managedInstallAvailable,
    required Duration timeout,
  }) async {
    final probe = await _runtimeVersions.probe(
      source: source,
      binaryPath: binaryPath,
      environment: probeEnvironment,
      timeout: timeout,
    );
    return switch (probe) {
      AntigravityRuntimeVersionProbeSucceeded(:final version)
          when AntigravityRelease.isPinnedAgentVersion(version: version) =>
        _inspectProfile(
          source: source,
          geminiHome: geminiHome,
          runtimeVersion: version.toString(),
        ),
      AntigravityRuntimeVersionProbeSucceeded() || AntigravityRuntimeVersionProbeRejected() => _invalidRuntime(
        source: source,
        managedInstallAvailable: managedInstallAvailable,
      ),
      AntigravityRuntimeVersionProbeFailed() => switch (source) {
        AntigravityRuntimeSource.managed => const PluginSetupManagedInstallBlockedUnknown(
          actionHint: "The managed Antigravity runtime could not be verified. Restart the bridge and retry.",
          runtimeVersion: null,
        ),
        AntigravityRuntimeSource.explicit => const PluginSetupUnknown(actionHint: _undetermined),
      },
    };
  }

  PluginSetupStatus _inspectProfile({
    required AntigravityRuntimeSource source,
    required String geminiHome,
    required String runtimeVersion,
  }) {
    try {
      return switch (_profile.inspect(geminiHome: geminiHome)) {
        AntigravityAuthenticationHint.tokenPresent => PluginSetupReady.versioned(
          runtimeVersion: runtimeVersion,
          newerRuntimeVersion: null,
        ),
        AntigravityAuthenticationHint.authenticationRequired => PluginSetupAuthenticationRequired.versioned(
          actionHint: "Log in from Sesori.",
          runtimeVersion: runtimeVersion,
          newerRuntimeVersion: null,
        ),
      };
    } on Object catch (error, stackTrace) {
      Log.w("[antigravity] setup profile inspection failed", error, stackTrace);
      const actionHint = "Antigravity setup could not be determined. Check the isolated profile and retry.";
      return switch (source) {
        AntigravityRuntimeSource.managed => PluginSetupManagedInstallBlockedUnknown(
          actionHint: actionHint,
          runtimeVersion: runtimeVersion,
        ),
        AntigravityRuntimeSource.explicit => PluginSetupUnknown.versioned(
          actionHint: actionHint,
          runtimeVersion: runtimeVersion,
        ),
      };
    }
  }

  PluginSetupStatus _invalidRuntime({
    required AntigravityRuntimeSource source,
    required bool managedInstallAvailable,
  }) => PluginSetupUnavailable(
    actionHint: switch (source) {
      AntigravityRuntimeSource.explicit =>
        "The configured Antigravity runtime is not version ${AntigravityRelease.agentVersion}. Fix it, then restart "
            "the bridge.",
      AntigravityRuntimeSource.managed when managedInstallAvailable =>
        "The managed Antigravity runtime is invalid. Reinstall Google's official proprietary runtime after "
            "reviewing Google's terms (https://antigravity.google/terms) and documentation "
            "(https://antigravity.google/docs/).",
      AntigravityRuntimeSource.managed => "The managed Antigravity runtime is invalid.",
    },
  );
}
