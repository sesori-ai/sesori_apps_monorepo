import "dart:convert";
import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;
import "package:yaml/yaml.dart";

import "../models/omp_user_mcp_models.dart";

/// Loads the user's own MCP servers into Sesori's `omp acp` sessions.
///
/// `omp acp` skips on-disk MCP discovery on purpose: the ACP host owns MCP
/// through `session/new` `mcpServers`. OMP's opt-in is `mcp.acpServers`, so
/// this names the user's servers in a `--config` overlay and OMP loads them
/// with its own rules, instead of Sesori translating each entry. A user who
/// set `mcp.acpServers` themselves (even to `[]`) already chose, so no
/// overlay is written and OMP uses their selection as is.
///
/// ponytail: only the default profile's user files are read. Named profiles,
/// `PI_CONFIG_DIR` / `PI_CODING_AGENT_DIR`, project `.omp/` config and other
/// tools' configs are skipped.
final class OmpUserMcpApi({
  /// Null when the environment names no home directory.
  required final String? _homeDirectory,

  /// Sesori's state directory for this plugin; the overlay is written here.
  required final String _stateDirectory,
}) {
  /// `--config` arguments naming every server in the user's
  /// `~/.omp/agent/mcp.json`, or none when there is nothing to add. Throws
  /// when a config file cannot be read or parsed, or the overlay cannot be
  /// written.
  Future<List<String>> overlayArguments() async {
    final home = _homeDirectory;
    if (home == null) return const [];
    final agentDirectory = p.join(home, ".omp", "agent");
    final settings = File(p.join(agentDirectory, "config.yml"));
    if (settings.existsSync() && _hasAcpSelection(yaml: loadYaml(await settings.readAsString()))) return const [];
    final mcp = File(p.join(agentDirectory, "mcp.json"));
    if (!mcp.existsSync()) return const [];
    final names = OmpUserMcpConfigDto.fromJson(jsonDecodeMap(await mcp.readAsString())).mcpServers?.keys.toList();
    if (names == null || names.isEmpty) return const [];
    final overlay = File(p.join(_stateDirectory, "omp-acp-mcp.yml"));
    await overlay.parent.create(recursive: true);
    final content = OmpConfigOverlay(mcp: OmpMcpOverlaySettings(acpServers: names));
    await overlay.writeAsString(jsonEncode(content.toJson()), flush: true);
    return ["--config", overlay.path];
  }

  /// Whether the user's global `config.yml` sets `mcp.acpServers`.
  static bool _hasAcpSelection({required Object? yaml}) {
    if (yaml == null) return false;
    if (yaml is! Map) throw const FormatException("config.yml is not a mapping");
    return OmpUserSettingsDto.fromJson(Map<String, dynamic>.from(yaml)).mcp?.acpServers != null;
  }
}
