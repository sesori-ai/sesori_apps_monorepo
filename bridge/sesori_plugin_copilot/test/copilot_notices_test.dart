import "package:acp_plugin/acp_plugin.dart";
import "package:copilot_plugin/src/copilot_event_mapper.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

// Frame shapes recorded from Copilot 1.0.129.
const _notice = "Info: Operation cancelled by user";

void main() {
  late CopilotEventMapper mapper;

  setUp(() {
    mapper = CopilotEventMapper(
      launchDirectory: "/repo",
      pluginId: "copilot",
      configurationTracker: AcpSessionConfigurationTracker(),
      childSessions: AcpChildSessionTracker(),
    )..beginTurn(sessionId: "s", messageId: null);
  });

  List<BridgeSseEvent> send({required Map<String, Object?> update, String sessionId = "s"}) => mapper.map(
    AcpNotification(method: "session/update", params: {"sessionId": sessionId, "update": update}),
  );

  List<BridgeSseEvent> text(String text, {String? messageId, String sessionId = "s"}) => send(
    sessionId: sessionId,
    update: {
      "sessionUpdate": "agent_message_chunk",
      "messageId": ?messageId,
      "content": {"type": "text", "text": text},
    },
  );

  void failCall({required String code}) => send(
    update: {
      "sessionUpdate": "tool_call_update",
      "toolCallId": "c",
      "status": "failed",
      "rawOutput": {"message": "The user rejected this tool call.", "code": code},
    },
  );

  test("the notice after a refused call is dropped, and the turn ends with the refusal line", () {
    mapper.recordPermissionReply(sessionId: "s", toolCallId: "c", reply: PluginPermissionReply.reject);
    failCall(code: "rejected");
    expect(text(_notice), isEmpty);
    expect(
      mapper.mapPermissionRefusal(sessionId: "s").whereType<BridgeSseMessageUpdated>().single.info,
      isA<PluginMessageError>().having((info) => info.kind, "kind", PluginErrorKind.permissionRefused),
    );
  });

  test("other text after a refused call stays", () {
    failCall(code: "rejected");
    expect(text("$_notice."), isNotEmpty);
    expect(text("Info: /repo/a.txt"), isNotEmpty);
    expect(text(_notice, messageId: "m"), isNotEmpty);
  });

  test("the notice with the path of a file step is dropped, for that exact path only", () {
    for (final path in ["/repo/a.txt", "/repo/my *new* _file_ [1](x) `q` é.md"]) {
      expect(text("Info: $path"), isNotEmpty);
      final row = send(
        update: {
          "sessionUpdate": "tool_call",
          "toolCallId": path,
          "title": "Creating $path",
          "kind": "edit",
          "status": "pending",
          "rawInput": {"path": path, "file_text": "x"},
        },
      );
      expect(row.whereType<BridgeSseMessagePartUpdated>(), isNotEmpty);
      expect(text("Info: $path"), isEmpty);
      expect(text("Info: $path.bak"), isNotEmpty);
      expect(text(path), isNotEmpty);
      expect(text("Info: $path", messageId: "m"), isNotEmpty);
      expect(text("Info: $path", sessionId: "other"), isNotEmpty);
    }
    mapper.beginTurn(sessionId: "s", messageId: null);
    expect(text("Info: /repo/a.txt"), isNotEmpty);
  });

  test("a step that only reads a file expects no notice", () {
    send(
      update: {
        "sessionUpdate": "tool_call",
        "toolCallId": "r",
        "kind": "read",
        "status": "pending",
        "rawInput": {"path": "/repo/a.txt"},
      },
    );
    expect(text("Info: /repo/a.txt"), isNotEmpty);
  });

  test("the same text without a refused call in that turn and session stays", () {
    expect(text(_notice), isNotEmpty);
    failCall(code: "other");
    expect(text(_notice), isNotEmpty);
    failCall(code: "rejected");
    expect(text(_notice, sessionId: "other"), isNotEmpty);
    mapper.beginTurn(sessionId: "s", messageId: null);
    expect(text(_notice), isNotEmpty);
  });
}
