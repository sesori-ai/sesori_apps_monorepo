import "dart:convert";
import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show resolveUserHomeDirectory;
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
/// ponytail: only the default profile's user files are read. When the
/// environment selects another profile or config dir, no overlay is written
/// and that profile's own selection stands. Project `.omp/` config and other
/// tools' configs are skipped.
final class OmpUserMcpApi({
  /// Null when there is no default-profile home to read; see [defaultProfileHome].
  required final String? _homeDirectory,

  /// Sesori's state directory for this plugin; the overlay is written here.
  required final String _stateDirectory,
}) {
  /// The home whose `~/.omp/agent` omp reads under [environment], or null
  /// when it selects a named profile or another config dir (the variables omp
  /// honours in `packages/utils/src/dirs.ts`), or names no home.
  static String? defaultProfileHome({required Map<String, String> environment}) {
    const selectors = ["OMP_PROFILE", "PI_PROFILE", "PI_CODING_AGENT_DIR", "PI_CONFIG_DIR"];
    if (selectors.any((key) => environment[key]?.trim().isNotEmpty ?? false)) return null;
    return resolveUserHomeDirectory(environment: environment);
  }

  /// `--config` arguments naming every server in the user's
  /// `~/.omp/agent/mcp.json`, or none when there is nothing to add. Throws
  /// when a config file cannot be read or parsed, or the overlay cannot be
  /// written.
  Future<List<String>> overlayArguments() async {
    final home = _homeDirectory;
    if (home == null) return const [];
    final agentDirectory = p.join(home, ".omp", "agent");
    final settings = File(p.join(agentDirectory, "config.yml"));
    if (settings.existsSync() &&
        await _parse(
          file: settings,
          parse: (text) => _hasAcpSelection(yaml: loadYaml(text)),
        )) {
      return const [];
    }
    final mcp = File(p.join(agentDirectory, "mcp.json"));
    if (!mcp.existsSync()) return const [];
    final names = await _parse(
      file: mcp,
      parse: (text) => OmpUserMcpConfigDto.fromJson(jsonDecodeMap(text)).mcpServers?.keys.toList(),
    );
    if (names == null || names.isEmpty) return const [];
    final overlay = File(p.join(_stateDirectory, "omp-acp-mcp.yml"));
    await overlay.parent.create(recursive: true);
    final content = OmpConfigOverlay(mcp: OmpMcpOverlaySettings(acpServers: names));
    await overlay.writeAsString(jsonEncode(content.toJson()), flush: true);
    return ["--config", overlay.path];
  }

  /// Reads and parses [file]. A parse error is rethrown as an
  /// [OmpUserConfigParseException]. Read errors (`FileSystemException`) pass
  /// through unchanged.
  static Future<T> _parse<T>({required File file, required T Function(String text) parse}) async {
    final text = await file.readAsString();
    try {
      return parse(text);
    } on FormatException catch (error) {
      final offset = switch (error) {
        YamlException(:final span?) => span.start.offset,
        _ => error.offset,
      };
      final before = text.substring(0, (offset ?? 0).clamp(0, text.length)).split("\n");
      final at = offset == null ? "" : " at ${before.length}:${before.last.length + 1}";
      throw OmpUserConfigParseException(path: file.path, position: at, cause: error);
    }
  }

  /// Whether the user's global `config.yml` sets `mcp.acpServers`.
  static bool _hasAcpSelection({required Object? yaml}) {
    if (yaml == null) return false;
    if (yaml is! Map) throw const FormatException("config.yml is not a mapping");
    return OmpUserSettingsDto.fromJson(Map<String, dynamic>.from(yaml)).mcp?.acpServers != null;
  }
}

/// A user omp config file that could not be parsed. [toString] shows only the
/// cause's type, the file and the position: the cause's message can quote the
/// file, credentials included, so it is kept for debugging but never printed.
final class OmpUserConfigParseException({
  required final String path,

  /// ` at <line>:<column>`, or empty when the cause has no position.
  required final String position,
  required final FormatException cause,
}) implements Exception {
  @override
  String toString() => "OmpUserConfigParseException: ${cause.runtimeType} in $path$position";
}
