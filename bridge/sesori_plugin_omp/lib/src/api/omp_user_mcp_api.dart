import "dart:convert";
import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:yaml/yaml.dart";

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
/// tools' configs are skipped.
final class OmpUserMcpApi({
  /// Null when the environment names no home directory.
  required final String? _homeDirectory,

  /// Sesori's state directory for this plugin; the overlay is written here.
  required final String _stateDirectory,
}) {
  /// `--config` arguments naming every server in the user's
  /// `~/.omp/agent/mcp.json`, or none when that file has no servers.
  ///
  /// OMP lets an overlay's `mcp.acpServers` replace the user's own list, so
  /// the overlay carries the union: the user's entries first, then ours.
  Future<List<String>> overlayArguments() async {
    final home = _homeDirectory;
    if (home == null) return const [];
    final agentDirectory = p.join(home, ".omp", "agent");
    try {
      final names = await _userServerNames(file: File(p.join(agentDirectory, "mcp.json")));
      if (names.isEmpty) return const [];
      final own = await _userAcpServers(file: File(p.join(agentDirectory, "config.yml")));
      final overlay = File(p.join(_stateDirectory, "omp-acp-mcp.yml"));
      await overlay.parent.create(recursive: true);
      final settings = OmpConfigOverlay(mcp: OmpMcpOverlaySettings(acpServers: {...own, ...names}.toList()));
      await overlay.writeAsString(jsonEncode(settings.toJson()), flush: true);
      return ["--config", overlay.path];
    } on Object catch (error, stack) {
      Log.w(
        "[${OmpPluginIdentity.id}] could not read the user's omp config; starting without their MCP servers",
        error,
        stack,
      );
      return const [];
    }
  }

  Future<List<String>> _userServerNames({required File file}) async {
    if (!file.existsSync()) return const [];
    final json = jsonDecode(await file.readAsString());
    return OmpUserMcpConfigDto.fromJson(json as Map<String, dynamic>).mcpServers?.keys.toList() ?? const [];
  }

  /// The user's own `mcp.acpServers` from their global `config.yml`.
  Future<List<String>> _userAcpServers({required File file}) async {
    if (!file.existsSync()) return const [];
    final yaml = loadYaml(await file.readAsString());
    if (yaml is! Map) return const [];
    return OmpUserSettingsDto.fromJson(Map<String, dynamic>.from(yaml)).mcp?.acpServers ?? const [];
  }
}
