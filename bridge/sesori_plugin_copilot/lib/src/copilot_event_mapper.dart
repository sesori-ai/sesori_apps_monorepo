import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// Reads Copilot's shell calls, whose shapes were seen live on `1.0.129`.
class CopilotEventMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
}) extends AcpEventMapper {
  /// Sessions with a call Copilot closed as refused in the current turn.
  final Set<String> _refusedInTurn = {};

  @override
  void beginTurn({required String sessionId, required String? messageId}) {
    _refusedInTurn.remove(sessionId);
    super.beginTurn(sessionId: sessionId, messageId: messageId);
  }

  /// Drops the notice Copilot sends as chat text when a refused call ends its
  /// turn. Its history does not keep it. It comes whole and, unlike the model's
  /// text, without a `messageId`.
  @override
  List<BridgeSseEvent> map(AcpNotification notification) {
    if (notification.params case {"sessionId": final String sessionId, "update": final Map<dynamic, dynamic> update}) {
      if (update case {
        "sessionUpdate": "tool_call_update",
        "status": "failed",
        "rawOutput": {"code": "rejected"},
      }) {
        _refusedInTurn.add(sessionId);
      } else if (update
          case {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "Info: Operation cancelled by user"},
          }
          when !update.containsKey("messageId") && _refusedInTurn.contains(sessionId)) {
        return const [];
      }
    }
    return super.map(notification);
  }

  /// Copilot's shell tool is its `execute` call with a `command`.
  @override
  String? shellCommandForToolUpdate({required Map<String, dynamic> update}) => switch (update) {
    {"kind": "execute", "rawInput": {"command": final String command}} when command.trim().isNotEmpty => command,
    _ => null,
  };

  /// The line Copilot ends a finished command's output with, for the model. In
  /// a replay it is the only place that has the exit code.
  static final RegExp _exitLine = RegExp(r"\n?<shellId: \S+ completed with exit code (-?\d+)>$");

  /// The shell calls that have not finished yet, by `toolCallId`.
  final Set<String> _openShellCalls = {};

  /// Copilot finishes a shell call as `completed` whatever its exit code; a
  /// nonzero one shows as failed. A refused or broken call has its reason only
  /// in `rawOutput`.
  @override
  Map<String, dynamic> normalizeSessionUpdate({required Map<String, dynamic> params}) {
    final update = params["update"];
    if (update is! Map) return params;
    final fields = update.cast<String, dynamic>();
    final toolCallId = fields["toolCallId"];
    if (toolCallId is! String) return params;
    if (shellCommandForToolUpdate(update: fields) != null) _openShellCalls.add(toolCallId);
    final status = fields["status"];
    if ((status != "completed" && status != "failed") || !_openShellCalls.remove(toolCallId)) return params;
    switch (fields) {
      case {"content": [{"type": "content", "content": {"type": "text", "text": final String text}}]}:
        final exit = _exitLine.firstMatch(text);
        if (exit == null) return params;
        final output = text.substring(0, exit.start);
        final exitCode = exit.group(1);
        final failure = "[Process exit code: $exitCode]";
        return exitCode == "0"
            ? _withResult(params: params, update: fields, status: "completed", text: output)
            : _withResult(
                params: params,
                update: fields,
                status: "failed",
                text: output.isEmpty ? failure : "$output\n$failure",
              );
      case {"status": "failed", "rawOutput": {"message": final String message}}:
        return _withResult(params: params, update: fields, status: "failed", text: message);
      default:
        return params;
    }
  }

  Map<String, dynamic> _withResult({
    required Map<String, dynamic> params,
    required Map<String, dynamic> update,
    required String status,
    required String text,
  }) => {
    ...params,
    "update": {
      ...update,
      "status": status,
      "content": [
        {
          "type": "content",
          "content": {"type": "text", "text": text},
        },
      ],
    },
  };
}
