import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show CommandExecutor;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

/// Looks for the policy an organization stores for Claude Code in the Windows
/// registry, without reading it.
class ClaudeWindowsPolicyApi({required final CommandExecutor _commandExecutor}) {
  /// True when there is one, or when the check itself fails. `reg` exits 1 both
  /// for a missing value and for one it may not read, so a denied read counts
  /// as no policy.
  Future<bool> mayHavePolicy() async {
    for (final root in const ["HKLM", "HKCU"]) {
      final key = "$root\\SOFTWARE\\Policies\\ClaudeCode";
      try {
        final result = await _commandExecutor.run(
          executable: "reg",
          arguments: ["query", key, "/v", "Settings", "/reg:64"],
          workingDirectory: null,
          environment: null,
          timeout: const Duration(seconds: 5),
        );
        if (result.exitCode == 0) return true;
        if (result.exitCode != 1) {
          Log.w("[claude] `reg query $key` exited ${result.exitCode}: ${result.stderr.trim()}");
          return true;
        }
      } on Object catch (error, stackTrace) {
        Log.w("[claude] `reg query $key` failed", error, stackTrace);
        return true;
      }
    }
    return false;
  }
}
