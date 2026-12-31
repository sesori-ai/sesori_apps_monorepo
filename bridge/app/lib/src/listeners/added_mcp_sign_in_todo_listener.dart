import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../services/added_mcp_server_service.dart";
import "../services/inbox_service.dart";

/// Asks the user with one To-do to sign in to an added MCP server again, once
/// their sign-in in the browser ended, and takes the To-do back when that
/// happened or the server is gone.
class AddedMcpSignInTodoListener({
  required final AddedMcpServerService _servers,
  required final InboxService _inbox,
}) {
  StreamSubscription<void>? _subscription;

  void start() {
    // One after the other: a sign-in can end and work again right away.
    _subscription ??= _servers.signInChanges.asyncMap((change) => _handle(change: change)).listen(null);
  }

  Future<void> _handle({required AddedMcpSignInChange change}) async {
    try {
      switch (change) {
        case AddedMcpSignInEnded(:final server):
          final todo = await _inbox.fileBridgeRequestTodo(
            profileId: server.profileId,
            title: "Sign in to ${server.name} again",
            details:
                "Your sign-in to ${server.name} has ended, so your agents can't use it. "
                "Sign in again in Settings › Sesori › MCP servers.",
          );
          final isKept = await _servers.setSignInTodo(server: server, todoId: todo.id);
          // The user signed in or removed the server while it was filed.
          if (!isKept) await _inbox.withdrawBridgeRequestTodo(todoId: todo.id, reason: "This is no longer needed.");
        case AddedMcpSignInWorksAgain(:final todoId):
          await _inbox.settleSignedIn(todoId: todoId);
        case AddedMcpSignInRemoved(:final todoId):
          await _inbox.withdrawBridgeRequestTodo(todoId: todoId, reason: "The server was removed.");
      }
    } on Object catch (error, stackTrace) {
      Log.w("Updating the To-do for a sign-in to an added MCP server failed", error, stackTrace);
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
  }
}
