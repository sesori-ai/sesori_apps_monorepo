import "package:acp_plugin/acp_plugin.dart";
import "package:deepseek_plugin/src/api/deepseek_acp_api.dart";
import "package:deepseek_plugin/src/deepseek_event_mapper.dart";
import "package:deepseek_plugin/src/deepseek_message_time_parser.dart";
import "package:deepseek_plugin/src/repositories/mappers/deepseek_subagent_mapper.dart";
import "package:deepseek_plugin/src/repositories/trackers/deepseek_compaction_tracker.dart";
import "package:deepseek_plugin/src/repositories/trackers/deepseek_delegation_tracker.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

// Update shapes of adapter 0.3.1.
void main() {
  late DeepSeekEventMapper mapper;

  setUp(
    () => mapper = DeepSeekEventMapper(
      launchDirectory: "/repo",
      pluginId: "deepseek",
      configurationTracker: AcpSessionConfigurationTracker(),
      childSessions: AcpChildSessionTracker(),
      api: const DeepSeekAcpApi(pluginId: "deepseek"),
      messageTimeParser: const DeepSeekMessageTimeParser(),
      subagentMapper: const DeepSeekSubagentMapper(agentId: "deepseek"),
      delegationTracker: DeepSeekDelegationTracker(),
      compactionTracker: DeepSeekCompactionTracker(clock: const ServerClock()),
    ),
  );

  PluginToolState send({required Map<String, dynamic> update}) => mapper
      .map(
        AcpNotification(
          method: AcpMethods.sessionUpdate,
          params: {
            "sessionId": "s1",
            "update": {"toolCallId": "call-1", ...update},
          },
        ),
      )
      .whereType<BridgeSseMessagePartUpdated>()
      .map((event) => event.part)
      .whereType<PluginMessagePartTool>()
      .single
      .state;

  PluginToolState begin({required String command}) => send(
    update: {"sessionUpdate": "tool_call", "title": command, "status": "in_progress", "kind": "execute"},
  );

  test("a multi-line command shows whole before there is output", () {
    const command = "printf 'a' |\n  wc -l";
    final state = begin(command: command);
    expect((state.shellCommand, state.output, state.error), (command, null, null));
  });

  for (final (name, status, text, output, error) in [
    ("output", "completed", "a\nb\n", "a\nb\n", null),
    ("a background start", "completed", "```console\nstarted job 1\n```", "started job 1", null),
    ("a refusal", "failed", "```console\nError: the user rejected it\n```", null, "Error: the user rejected it"),
    ("a fence inside the output", "completed", "x\n```console\ny\n```", "x\n```console\ny\n```", null),
  ]) {
    test("$name shows as plain text beside the command", () {
      begin(command: "echo a");
      final state = send(
        update: {
          "sessionUpdate": "tool_call_update",
          "status": status,
          "content": [
            {
              "type": "content",
              "content": {"type": "text", "text": text},
            },
          ],
        },
      );
      expect((state.shellCommand, state.output, state.error), ("echo a", output, error));
    });
  }

  test("only a call titled with its command is a shell step", () {
    for (final (update, command) in [
      ({"kind": "execute", "title": "ls", "rawInput": "ls"}, "ls"),
      ({"kind": "execute", "title": "Count the files", "rawInput": "await tools.bash()"}, null),
      ({"kind": "read", "title": "ls"}, null),
      ({"title": "bash"}, null),
      ({"kind": "execute", "title": " "}, null),
    ]) {
      expect(mapper.shellCommandForToolUpdate(update: update), command, reason: "$update");
    }
  });
}
