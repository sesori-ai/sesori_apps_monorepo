import "dart:convert";
import "dart:math";

import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolGroupId;

import "models/sesori_mcp_grant.dart";

/// The in-memory map from each Sesori MCP token to the launch it was minted
/// for.
///
/// Tokens live only in this process: a restarted bridge knows none of them,
/// and it restarts its harnesses anyway. Each grant is a few bytes, so grants
/// are kept for the bridge's lifetime rather than tracked per launch.
class SesoriMcpGrantRepository({required final Random _random}) {
  static const int _tokenBytes = 32;

  final Map<String, SesoriMcpGrant> _grants = <String, SesoriMcpGrant>{};

  /// A fresh 256-bit token for one launch of [pluginId]'s harness, serving
  /// the tool [groups].
  String mint({required String pluginId, required Set<SesoriToolGroupId> groups}) {
    final bytes = List<int>.generate(_tokenBytes, (_) => _random.nextInt(256));
    final token = base64Url.encode(bytes).replaceAll("=", "");
    _grants[token] = SesoriMcpGrantUnbound(pluginId: pluginId, groups: groups);
    return token;
  }

  /// Attributes [token] to [backendSessionId] of the plugin that minted it.
  void bind({required String token, required String backendSessionId}) {
    final grant = _grants[token];
    if (grant == null) throw StateError("A Sesori MCP launch was bound before it was minted.");
    _grants[token] = SesoriMcpGrantBound(
      pluginId: grant.pluginId,
      groups: grant.groups,
      backendSessionId: backendSessionId,
    );
  }

  SesoriMcpGrant? lookup({required String token}) => _grants[token];

  /// Tokens whose harness sent `initialize` since they were minted or last
  /// reset.
  final Set<String> _initialized = <String>{};

  /// The [_initialized] tokens whose harness then asked for the tools.
  final Set<String> _connected = <String>{};

  /// Records that a harness sent `initialize` with [token].
  void markInitialized({required String token}) {
    if (_grants.containsKey(token)) _initialized.add(token);
  }

  /// Records that a harness sent `tools/list` with [token]. After an
  /// `initialize` it completes the connection: a harness asks for the tools
  /// only once its side of the connection is up.
  void markToolsListed({required String token}) {
    if (_initialized.contains(token)) _connected.add(token);
  }

  bool isConnected({required String token}) => _connected.contains(token);

  void resetConnection({required String token}) {
    _initialized.remove(token);
    _connected.remove(token);
  }
}
