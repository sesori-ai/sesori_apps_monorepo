import "package:acp_plugin/acp_plugin.dart";
import "package:copilot_plugin/src/copilot_event_mapper.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

// Frame shapes recorded from Copilot 1.0.129.
Map<String, Object?> _content(String text) => {
  "content": [
    {
      "type": "content",
      "content": {"type": "text", "text": text},
    },
  ],
};

PluginToolState _run({required Map<String, Object?> call, required Map<String, Object?> result}) {
  final mapper = CopilotEventMapper(
    launchDirectory: "/repo",
    pluginId: "copilot",
    configurationTracker: AcpSessionConfigurationTracker(),
    childSessions: AcpChildSessionTracker(),
  );
  mapper.beginTurn(sessionId: "s", messageId: null);
  final parts = [
    for (final update in [
      {"sessionUpdate": "tool_call", "toolCallId": "c", "status": "pending", ...call},
      {"sessionUpdate": "tool_call_update", "toolCallId": "c", ...result},
    ])
      ...mapper
          .map(
            AcpNotification(method: "session/update", params: {"sessionId": "s", "update": update}),
          )
          .whereType<BridgeSseMessagePartUpdated>(),
  ];
  return switch (parts.last.part) {
    PluginMessagePartTool(:final state) => state,
    final part => fail("not a tool row: $part"),
  };
}

const _shell = {
  "title": "echo hi",
  "kind": "execute",
  "rawInput": {"command": "echo hi", "description": "Say hi"},
};

void main() {
  test("a finished command shows its output without Copilot's closing line", () {
    final state = _run(
      call: _shell,
      result: {"status": "completed", ..._content("hi\n<shellId: 0 completed with exit code 0>")},
    );
    expect(
      (state.shellCommand, state.status, state.output, state.error),
      ("echo hi", PluginToolStatus.completed, "hi", null),
    );
  });

  test("a nonzero exit code shows as failed, with the output when there is any", () {
    for (final (text, error) in [
      ("oops\n<shellId: 2 completed with exit code 3>", "oops\n[Process exit code: 3]"),
      ("\n<shellId: 2 completed with exit code 3>", "[Process exit code: 3]"),
    ]) {
      final state = _run(call: _shell, result: {"status": "completed", ..._content(text)});
      expect((state.status, state.output, state.error), (PluginToolStatus.error, null, error));
    }
  });

  test("a refused command shows Copilot's reason", () {
    final state = _run(
      call: _shell,
      result: {
        "status": "failed",
        "rawOutput": {"message": "The user rejected this tool call.", "code": "rejected"},
      },
    );
    expect(
      (state.shellCommand, state.status, state.error),
      ("echo hi", PluginToolStatus.error, "The user rejected this tool call."),
    );
  });

  test("a command moved to the background keeps Copilot's text", () {
    const text = "<command started in background with shellId: s1>";
    final state = _run(call: _shell, result: {"status": "completed", ..._content(text)});
    expect((state.status, state.output), (PluginToolStatus.completed, text));
  });

  test("another tool is no shell step and keeps its status", () {
    final state = _run(
      call: {
        "title": "Reading shell output",
        "kind": "read",
        "rawInput": {"shellId": "s1", "delay": 6},
      },
      result: {"status": "completed", ..._content("end\n<shellId: s1 completed with exit code 3>")},
    );
    expect((state.shellCommand, state.status), (null, PluginToolStatus.completed));
  });
}
