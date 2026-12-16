import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";

import "antigravity_runtime_resolution.dart";

sealed class const AntigravityRuntimeVersionProbeResult();

final class const AntigravityRuntimeVersionProbeSucceeded({
  required final AntigravityRuntimeSource source,
  required final SemanticVersion version,
}) extends AntigravityRuntimeVersionProbeResult;

final class const AntigravityRuntimeVersionProbeRejected({
  required final AntigravityRuntimeSource source,
  required final int exitCode,
}) extends AntigravityRuntimeVersionProbeResult;

final class const AntigravityRuntimeVersionProbeFailed({
  required final AntigravityRuntimeSource source,
  required final Object cause,
  required final StackTrace stackTrace,
}) extends AntigravityRuntimeVersionProbeResult;
