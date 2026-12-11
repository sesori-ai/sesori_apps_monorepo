import "dart:convert";
import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../models/omp_user_mcp_models.dart";
import "../omp_identity.dart";

/// Loads the user's own MCP servers into Sesori's `omp acp` sessions.
///
/// `omp acp` skips on-disk MCP discovery on purpose: the ACP host owns MCP
/// through `session/new` `mcpServers`. OMP's opt-in is `mcp.acpServers`, so
/// this names the user's servers in a `--config` overlay and OMP loads them
/// with its own rules, instead of Sesori translating each entry.
///
/// ponytail: only the default profile's user file is read. Named profiles,
/// `PI_CONFIG_DIR` / `PI_CODING_AGENT_DIR`, project `.omp/mcp.json` and other
/// tools' configs are skipped, and a user's own `mcp.acpServers` is replaced
/// by this overlay rather than merged.
final class OmpUserMcpApi({
  /// Null when the environment names no home directory.
  required final String? _homeDirectory,

  /// Sesori's state directory for this plugin; the overlay is written here.
  required final String _stateDirectory,
}) {
  /// `--config` arguments naming every server in the user's
  /// `~/.omp/agent/mcp.json`, or none when that file has no servers.
  Future<List<String>> overlayArguments() async {
    final names = await _userServerNames();
    if (names.isEmpty) return const [];
    final overlay = File(p.join(_stateDirectory, "omp-acp-mcp.yml"));
    await overlay.parent.create(recursive: true);
    final settings = OmpConfigOverlay(mcp: OmpMcpOverlaySettings(acpServers: names));
    await overlay.writeAsString(jsonEncode(settings.toJson()), flush: true);
    return ["--config", overlay.path];
  }

  Future<List<String>> _userServerNames() async {
    final home = _homeDirectory;
    if (home == null) return const [];
    final file = File(p.join(home, ".omp", "agent", "mcp.json"));
    try {
      if (!file.existsSync()) return const [];
      final json = jsonDecode(await file.readAsString());
      if (json is! Map<String, dynamic>) return const [];
      return OmpUserMcpConfigDto.fromJson(json).mcpServers?.keys.toList() ?? const [];
    } on Object catch (error, stack) {
      Log.w(
        "[${OmpPluginIdentity.id}] could not read ${file.path}; starting without the user's MCP servers",
        error,
        stack,
      );
      return const [];
    }
  }
}
