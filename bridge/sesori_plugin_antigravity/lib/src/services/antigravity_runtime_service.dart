import "dart:async";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../foundation/antigravity_identity.dart";
import "../foundation/antigravity_release.dart";
import "../models/antigravity_runtime_binary.dart";
import "../models/antigravity_runtime_resolution.dart";
import "../repositories/antigravity_runtime_repository.dart";

/// Owns Antigravity runtime precedence, exact contract policy, and sequencing.
///
/// An explicit binary is authoritative; otherwise only the Sesori-managed copy
/// is used. PATH is never consulted: `antigravity` there is usually the IDE
/// launcher, and Google's own CLI install updates itself away from the pin.
class AntigravityRuntimeService({required final AntigravityRuntimeRepository _runtimeRepository}) {
  /// Selects an existing binary without spawning or probing it.
  AntigravityRuntimeCandidateResult inspect({
    required String? explicitBinaryPath,
    required String managedBinaryPath,
    required PlatformTarget target,
  }) {
    if (explicitBinaryPath != null) {
      return _runtimeRepository.inspectBinary(
        source: AntigravityRuntimeSource.explicit,
        path: explicitBinaryPath,
        target: target,
      );
    }
    return _runtimeRepository.inspectBinary(
      source: AntigravityRuntimeSource.managed,
      path: managedBinaryPath,
      target: target,
    );
  }

  Future<AntigravityRuntimeResolution> resolve({
    required String? explicitBinaryPath,
    required String managedBinaryPath,
    required String geminiHome,
    required Map<String, String> probeEnvironment,
    required PlatformTarget target,
    required Duration timeout,
    required StartAbortSignal abortSignal,
  }) async {
    _throwIfAborted(abortSignal: abortSignal);
    final candidate = inspect(
      explicitBinaryPath: explicitBinaryPath,
      managedBinaryPath: managedBinaryPath,
      target: target,
    );
    return await _resolveCandidate(
      candidate: candidate,
      geminiHome: geminiHome,
      probeEnvironment: probeEnvironment,
      workingDirectory: null,
      timeout: timeout,
      abortSignal: abortSignal,
    );
  }

  /// Inspects and initialize-validates a staged managed binary without
  /// selecting an existing installation.
  Future<AntigravityRuntimeResolution> validateManagedCandidate({
    required String binaryPath,
    required String geminiHome,
    required Map<String, String> probeEnvironment,
    required String workingDirectory,
    required PlatformTarget target,
    required Duration timeout,
    required StartAbortSignal abortSignal,
  }) async {
    _throwIfAborted(abortSignal: abortSignal);
    final candidate = _runtimeRepository.inspectBinary(
      source: AntigravityRuntimeSource.managed,
      path: binaryPath,
      target: target,
    );
    return await _resolveCandidate(
      candidate: candidate,
      geminiHome: geminiHome,
      probeEnvironment: probeEnvironment,
      workingDirectory: workingDirectory,
      timeout: timeout,
      abortSignal: abortSignal,
    );
  }

  Future<AntigravityRuntimeResolution> validateBinary({
    required AntigravityRuntimeSource source,
    required AntigravityRuntimeBinary binary,
    required String geminiHome,
    required Map<String, String> probeEnvironment,
    required String? workingDirectory,
    required Duration timeout,
    required StartAbortSignal abortSignal,
  }) async {
    _throwIfAborted(abortSignal: abortSignal);
    final result = await _runtimeRepository.probe(
      source: source,
      binary: binary,
      geminiHome: geminiHome,
      environment: probeEnvironment,
      workingDirectory: workingDirectory,
      timeout: timeout,
      abortSignal: abortSignal,
    );
    _throwIfAborted(abortSignal: abortSignal);
    return switch (result) {
      AntigravityRuntimeProbeCompleted(:final source, :final binary, :final snapshot) => _validateSnapshot(
        source: source,
        binary: binary,
        snapshot: snapshot,
      ),
      AntigravityRuntimeProbeBoundaryFailed(:final source, :final binary, :final cause, :final stackTrace) =>
        AntigravityRuntimeProbeFailed(source: source, binary: binary, cause: cause, stackTrace: stackTrace),
    };
  }

  Future<AntigravityRuntimeResolution> _resolveCandidate({
    required AntigravityRuntimeCandidateResult candidate,
    required String geminiHome,
    required Map<String, String> probeEnvironment,
    required String? workingDirectory,
    required Duration timeout,
    required StartAbortSignal abortSignal,
  }) async {
    _throwIfAborted(abortSignal: abortSignal);
    switch (candidate) {
      case AntigravityRuntimeCandidateFound(:final source, :final binary):
        return await validateBinary(
          source: source,
          binary: binary,
          geminiHome: geminiHome,
          probeEnvironment: probeEnvironment,
          workingDirectory: workingDirectory,
          timeout: timeout,
          abortSignal: abortSignal,
        );
      case AntigravityRuntimeCandidateMissing(:final source):
        return AntigravityRuntimeMissing(source: source);
      case AntigravityRuntimeCandidateRejected(:final source):
        return AntigravityRuntimeBinaryRejected(source: source);
      case AntigravityRuntimeCandidateStorageFailed(:final source, :final cause, :final stackTrace):
        return AntigravityRuntimeStorageFailed(source: source, cause: cause, stackTrace: stackTrace);
    }
  }

  AntigravityRuntimeResolution _validateSnapshot({
    required AntigravityRuntimeSource source,
    required AntigravityRuntimeBinary binary,
    required AntigravityRuntimeProbeSnapshot snapshot,
  }) {
    final violations = <AntigravityRuntimeContractViolation>[
      if (snapshot.protocolVersion != AntigravityRelease.protocolVersion)
        AntigravityRuntimeContractViolation.protocolVersion,
      if (snapshot.agentName != AntigravityIdentity.upstreamAgentName) AntigravityRuntimeContractViolation.agentName,
      if (!switch (snapshot.agentVersion) {
        final SemanticVersion version => AntigravityRelease.isPinnedAgentVersion(version: version),
        null => false,
      })
        AntigravityRuntimeContractViolation.agentVersion,
      if (!snapshot.loadsSessions) AntigravityRuntimeContractViolation.loadSession,
      if (!snapshot.listsSessions) AntigravityRuntimeContractViolation.listSessions,
      if (!snapshot.resumesSessions) AntigravityRuntimeContractViolation.resumeSession,
      if (!snapshot.logsOutAuthentication) AntigravityRuntimeContractViolation.authLogout,
      if (!snapshot.authenticationMethodIds.contains(AntigravityRelease.personalOauthMethodId))
        AntigravityRuntimeContractViolation.personalOauth,
    ];
    if (violations.isNotEmpty) {
      return AntigravityRuntimeContractRejected(source: source, binary: binary, violations: violations);
    }
    return AntigravityRuntimeSelected(
      source: source,
      binary: binary,
      contract: AntigravityRuntimeContract(
        version: AntigravityRelease.agentVersion,
        listsSessions: snapshot.listsSessions,
      ),
    );
  }

  void _throwIfAborted({required StartAbortSignal abortSignal}) {
    if (abortSignal.isAborted) throw const PluginStartAbortedException();
  }
}
