import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/antigravity_acp_api.dart";
import "../models/antigravity_runtime_resolution.dart";
import "../models/antigravity_runtime_version.dart";

/// Maps inert Antigravity CLI inspection into runtime-domain results.
class AntigravityRuntimeVersionRepository({required final AntigravityAcpApi _api}) {
  Future<AntigravityRuntimeVersionProbeResult> probe({
    required AntigravityRuntimeSource source,
    required String binaryPath,
    required Map<String, String> environment,
    required Duration timeout,
  }) async {
    try {
      final dto = await _api.version(binaryPath: binaryPath, environment: environment, timeout: timeout);
      final printed = dto.version;
      final parsed = printed == null ? null : SemanticVersion.tryParse(value: printed);
      // Only the canonical spelling counts: "1.5.029" and "1.5.0x1d" also parse as 1.5.29.
      final version = parsed?.toString() == printed ? parsed : null;
      if (dto.exitCode == 0 && version != null) {
        return AntigravityRuntimeVersionProbeSucceeded(source: source, version: version);
      }
      Log.w("[antigravity] runtime version probe returned no usable version (exit ${dto.exitCode})");
      return AntigravityRuntimeVersionProbeRejected(source: source, exitCode: dto.exitCode);
    } on Object catch (error, stackTrace) {
      Log.w('[antigravity] runtime version probe failed for "$binaryPath"', error, stackTrace);
      return AntigravityRuntimeVersionProbeFailed(source: source, cause: error, stackTrace: stackTrace);
    }
  }
}
