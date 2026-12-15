import "dart:io" as io;

import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show resolveUserHomeDirectory;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "models/claude_global_config_dto.dart";

/// Reads Claude Code's global config: `$CLAUDE_CONFIG_DIR/.claude.json`, else
/// `<home>/.claude.json`.
class const ClaudeGlobalConfigApi() {
  /// The config, or null when there is none or no home resolves.
  Future<ClaudeGlobalConfigDto?> read({required Map<String, String> environment}) async {
    final explicit = environment["CLAUDE_CONFIG_DIR"];
    final directory = explicit != null && explicit.isNotEmpty
        ? explicit
        : resolveUserHomeDirectory(environment: environment);
    if (directory == null) return null;
    final file = io.File(p.join(directory, ".claude.json"));
    if (!file.existsSync()) return null;
    return ClaudeGlobalConfigDto.fromJson(jsonDecodeMap(await file.readAsString()));
  }
}
