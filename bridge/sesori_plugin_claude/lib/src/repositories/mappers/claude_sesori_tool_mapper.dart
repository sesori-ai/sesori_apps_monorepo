import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// Recognizes Claude's name for one of Sesori's own MCP tools, which Claude
/// writes as `mcp__<server>__<tool>`.
abstract final class ClaudeSesoriToolMapper() {
  static const String _prefix = "mcp__${sesoriMcpServerName}__";

  /// The bare Sesori tool name a Claude tool [name] calls, or null.
  static String? map({required String name}) => sesoriToolNameAfter(prefix: _prefix, qualifiedName: name);
}
