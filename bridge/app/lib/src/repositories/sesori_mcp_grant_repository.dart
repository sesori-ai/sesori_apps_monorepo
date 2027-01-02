import "dart:convert";
import "dart:math";

import "package:clock/clock.dart";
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
    _mintedAt[token] = clock.now();
    _grants[token] = SesoriMcpGrantUnbound(pluginId: pluginId, groups: groups);
    return token;
  }

  final Map<String, DateTime> _mintedAt = <String, DateTime>{};

  /// Tokens a request arrived with, whatever became of it. Unlike
  /// [_connected], never reset.
  final Set<String> _reached = <String>{};

  void markReached({required String token}) {
    if (_grants.containsKey(token)) _reached.add(token);
  }

  /// When the newest launch of the session [backendSessionId] of [pluginId]
  /// got its token, while no request arrived with any of the session's tokens.
  /// Null once one did, and for a session without one. Every token counts, as
  /// a harness that has the session open may never use the token of a resume.
  DateTime? unreachedSince({required String pluginId, required String backendSessionId}) {
    DateTime? newest;
    for (final MapEntry(key: token, value: grant) in _grants.entries) {
      if (grant is! SesoriMcpGrantBound || grant.pluginId != pluginId || grant.backendSessionId != backendSessionId) {
        continue;
      }
      if (_reached.contains(token)) return null;
      // Grants are kept in the order they were minted.
      newest = _mintedAt[token];
    }
    return newest;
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
