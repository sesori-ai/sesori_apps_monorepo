import "dart:convert";

import "package:acp_plugin/acp_plugin.dart";
import "package:muse_plugin/src/muse_event_mapper.dart";
import "package:muse_plugin/src/serve/models/muse_acp_frames.dart";
import "package:muse_plugin/src/serve/models/muse_serve_protocol.dart";
import "package:muse_plugin/src/serve/muse_acp_update_mapper.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

/// Item shapes captured from Muse 1.5.1 and 1.5.5 on 2026-12-31, with made-up
/// commands.
void main() {
  const command = "echo hello";

  MuseItem item({
    required String status,
    required String? visibleOutput,
    String? failureReason,
    String tool = "bash",
    String args = '{"command": "$command", "description": "x"}',
  }) => MuseItem.fromJson({
    "itemId": "item-1",
    "kind": "toolCall",
    "turnId": "turn-1",
    "status": status,
    "tool": tool,
    "callId": "call-1",
    "args": args,
    "visibleOutput": ?visibleOutput,
    "failureReason": ?failureReason,
  });

  Map<String, dynamic> result({required String output, required int exitCode}) => {
    "chunk_id": "exec-1-1",
    "command": command,
    "description": "x",
    "exit_code": exitCode,
    "terminal_status": exitCode == 0 ? "completed" : "failed",
    "output": output,
    "truncated": false,
  };

  PluginToolState stateOf({required MuseAcpUpdate update}) {
    final mapper = MuseEventMapper(
      launchDirectory: "/repo",
      pluginId: "muse",
      configurationTracker: AcpSessionConfigurationTracker(),
      childSessions: AcpChildSessionTracker(),
    );
    final events = mapper.map(
      AcpNotification(
        method: "session/update",
        params: {"sessionId": "s1", "update": jsonDecode(jsonEncode(update.toJson()))},
      ),
    );
    return events
        .whereType<BridgeSseMessagePartUpdated>()
        .map((event) => event.part)
        .whereType<PluginMessagePartTool>()
        .single
        .state;
  }

  // Muse 1.5.1 indents the result, 1.5.5 does not.
  final v151 = const JsonEncoder.withIndent("  ").convert;
  final v155 = const JsonEncoder().convert;

  final cases = <(String, MuseItem, {String? command, String? output, String? error})>[
    for (final (version, encode) in [("1.5.1", v151), ("1.5.5", v155)]) ...[
      (
        "$version a finished command",
        item(
          status: "completed",
          visibleOutput: encode(result(output: "hello\n", exitCode: 0)),
        ),
        command: command,
        output: "hello\n",
        error: null,
      ),
      (
        "$version a command that printed JSON",
        item(
          status: "completed",
          visibleOutput: encode(result(output: '{"output":"mine"}', exitCode: 0)),
        ),
        command: command,
        output: '{"output":"mine"}',
        error: null,
      ),
      (
        "$version a failed command",
        item(
          status: "failed",
          visibleOutput: encode(result(output: "out\nerr\n", exitCode: 3)),
          failureReason: "process exited with status 3",
        ),
        command: command,
        output: null,
        error: "out\nerr\n",
      ),
      (
        "$version a failed command that printed nothing",
        item(
          status: "failed",
          visibleOutput: encode(result(output: "", exitCode: 3)),
          failureReason: "process exited with status 3",
        ),
        command: command,
        output: null,
        error: "process exited with status 3",
      ),
    ],
    (
      "a running command",
      item(status: "inProgress", visibleOutput: '{"output":"so far"}'),
      command: command,
      output: '{"output":"so far"}',
      error: null,
    ),
    (
      "a refused command",
      item(
        status: "rejected",
        visibleOutput: "Auto-review refused this action: Writes a file.",
        failureReason: "approval aborted",
      ),
      command: command,
      output: null,
      error: "Auto-review refused this action: Writes a file.",
    ),
    (
      "a refused command before its reason arrives",
      item(status: "rejected", visibleOutput: null, failureReason: "approval aborted"),
      command: command,
      output: null,
      error: "approval aborted",
    ),
    for (final unreadable in ['{"output":"cut o', '["hello"]', '{"output":7}', "hello"])
      (
        "the unreadable result $unreadable",
        item(status: "completed", visibleOutput: unreadable),
        command: command,
        output: unreadable,
        error: null,
      ),
    (
      "a command that is not text",
      item(
        status: "completed",
        visibleOutput: v155(result(output: "hello\n", exitCode: 0)),
        args: '{"command": 7}',
      ),
      command: null,
      output: "hello\n",
      error: null,
    ),
    (
      "another tool with a command and a JSON result",
      item(status: "completed", visibleOutput: '{"output":"hello"}', tool: "mcp__other__run"),
      command: null,
      output: '{"output":"hello"}',
      error: null,
    ),
  ];

  for (final (name, item, :command, :output, :error) in cases) {
    // A replayed step is one whole tool call; a live one ends with an update.
    for (final (path, update) in [
      ("replayed", MuseAcpUpdateMapper.toolCall(item: item)),
      ("live", MuseAcpUpdateMapper.toolCallUpdate(item: item)),
    ]) {
      test("$name, $path", () {
        final state = stateOf(update: update);
        expect((state.shellCommand, state.output, state.error), (command, output, error));
      });
    }
  }
}
