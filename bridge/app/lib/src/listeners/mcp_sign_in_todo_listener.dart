import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../services/inbox_service.dart";
import "../services/mcp_authentication_service.dart";

/// Settles the open MCP sign-in To-dos each successful sign-in covers.
class McpSignInTodoListener({
  required final Stream<McpSignInCompletion> _completed,
  required final InboxService _inbox,
}) {
  StreamSubscription<McpSignInCompletion>? _subscription;

  void start() {
    if (_subscription != null) return;
    _subscription = _completed.listen((completion) => unawaited(_settle(completion: completion)));
  }

  Future<void> _settle({required McpSignInCompletion completion}) async {
    try {
      await _inbox.settleMcpSignIns(inventory: completion.inventory, serverKey: completion.serverKey);
    } on Object catch (error, stackTrace) {
      Log.w("Settling the MCP sign-in To-dos for ${completion.serverKey} failed", error, stackTrace);
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
  }
}
