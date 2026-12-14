import "models/plugin_mcp.dart";

/// Optional native MCP inventory capability. Reads must not create/resume an
/// agent session, authenticate a server, execute a tool, or write configuration.
/// Backend credentials and configuration always remain harness-owned.
abstract interface class McpManagementPluginApi() {
  Future<PluginMcpInventoryResult> getMcpInventory({required PluginMcpScope scope});

  /// Explicit controls on an existing target. Must not implicitly start a session.
  Future<PluginMcpActionResult> executeMcpServerAction({
    required PluginMcpServerTarget target,
    required PluginMcpServerAction action,
  });

  /// Starts the harness process or connection that holds [sessionId] without
  /// running a turn, so the session's MCP inventory can answer. The bridge
  /// calls it only when the user asks for it, before an MCP sign-in. A session
  /// already held stays as it is. The started process ends when idle like any
  /// other. Throws when it cannot start; a `PluginSessionUnrestorableException`
  /// carries a reason for the user.
  Future<void> startSessionProcess({
    required String sessionId,

    /// The harness account the session runs on, or null for the computer's own
    /// login. Only a plugin declaring `PluginControlCapability.accounts` is ever
    /// sent a non-null id; others ignore it.
    required String? accountId,
  });
}
