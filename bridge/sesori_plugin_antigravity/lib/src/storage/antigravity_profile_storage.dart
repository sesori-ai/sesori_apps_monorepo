import "dart:io";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";

import "../foundation/antigravity_authentication_budget.dart";

/// File/process boundary for the isolated profile. Composition must configure
/// the injected host command executor with includeParentEnvironment: false.
class AntigravityProfileStorage({
  required final String geminiHome,
  required final CommandExecutor _commands,
  required final PlatformTarget _target,
}) {
  Future<void> prepareDirectories({
    required AntigravityAuthenticationBudget budget,
    required Map<String, String> environment,
  }) async {
    budget.remaining;
    await Directory(geminiHome).create(recursive: true);
    budget.remaining;
    if (_target.os != PlatformOs.windows) {
      final result = await _commands.run(
        executable: "chmod",
        arguments: ["700", geminiHome],
        workingDirectory: null,
        environment: environment,
        timeout: budget.remaining,
      );
      budget.remaining;
      if (result.exitCode != 0) {
        throw FileSystemException("Cannot make Antigravity profile private: ${result.stderr}", geminiHome);
      }
    }
  }
}
