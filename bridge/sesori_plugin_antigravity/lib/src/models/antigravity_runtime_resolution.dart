import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";

import "antigravity_runtime_binary.dart";

enum AntigravityRuntimeSource() {
  explicit,
  managed,
}

enum AntigravityRuntimeContractViolation() {
  protocolVersion,
  agentName,
  agentVersion,
  loadSession,
  listSessions,
  resumeSession,
  authLogout,
  personalOauth,
}

/// Layer-2 domain projection of an ACP initialize response.
final class AntigravityRuntimeProbeSnapshot({
  required final int? protocolVersion,
  required final String? agentName,
  required final SemanticVersion? agentVersion,
  required final bool loadsSessions,
  required final bool listsSessions,
  required final bool resumesSessions,
  required final bool logsOutAuthentication,
  required Set<String> authenticationMethodIds,
}) {
  final Set<String> authenticationMethodIds = Set<String>.unmodifiable(authenticationMethodIds);
}

/// Exact validated contract retained with a selected binary.
final class const AntigravityRuntimeContract({
  required final String version,
  required final bool listsSessions,
});

sealed class const AntigravityRuntimeCandidateResult();

final class const AntigravityRuntimeCandidateFound({
  required final AntigravityRuntimeSource source,
  required final AntigravityRuntimeBinary binary,
}) extends AntigravityRuntimeCandidateResult;

final class const AntigravityRuntimeCandidateMissing({required final AntigravityRuntimeSource source})
    extends AntigravityRuntimeCandidateResult;

/// The path exists but is not a regular file.
final class const AntigravityRuntimeCandidateRejected({required final AntigravityRuntimeSource source})
    extends AntigravityRuntimeCandidateResult;

final class const AntigravityRuntimeCandidateStorageFailed({
  required final AntigravityRuntimeSource source,
  required final Object cause,
  required final StackTrace stackTrace,
}) extends AntigravityRuntimeCandidateResult;

sealed class const AntigravityRuntimeProbeResult();

final class const AntigravityRuntimeProbeCompleted({
  required final AntigravityRuntimeSource source,
  required final AntigravityRuntimeBinary binary,
  required final AntigravityRuntimeProbeSnapshot snapshot,
}) extends AntigravityRuntimeProbeResult;

final class const AntigravityRuntimeProbeBoundaryFailed({
  required final AntigravityRuntimeSource source,
  required final AntigravityRuntimeBinary binary,
  required final Object cause,
  required final StackTrace stackTrace,
}) extends AntigravityRuntimeProbeResult;

sealed class const AntigravityRuntimeResolution();

final class const AntigravityRuntimeSelected({
  required final AntigravityRuntimeSource source,
  required final AntigravityRuntimeBinary binary,
  required final AntigravityRuntimeContract contract,
}) extends AntigravityRuntimeResolution;

final class const AntigravityRuntimeMissing({required final AntigravityRuntimeSource source})
    extends AntigravityRuntimeResolution;

final class const AntigravityRuntimeBinaryRejected({required final AntigravityRuntimeSource source})
    extends AntigravityRuntimeResolution;

final class AntigravityRuntimeContractRejected({
  required final AntigravityRuntimeSource source,
  required final AntigravityRuntimeBinary binary,
  required List<AntigravityRuntimeContractViolation> violations,
}) extends AntigravityRuntimeResolution {
  final List<AntigravityRuntimeContractViolation> violations = List<AntigravityRuntimeContractViolation>.unmodifiable(
    violations,
  );
}

final class const AntigravityRuntimeProbeFailed({
  required final AntigravityRuntimeSource source,
  required final AntigravityRuntimeBinary binary,
  required final Object cause,
  required final StackTrace stackTrace,
}) extends AntigravityRuntimeResolution;

final class const AntigravityRuntimeStorageFailed({
  required final AntigravityRuntimeSource source,
  required final Object cause,
  required final StackTrace stackTrace,
}) extends AntigravityRuntimeResolution;
