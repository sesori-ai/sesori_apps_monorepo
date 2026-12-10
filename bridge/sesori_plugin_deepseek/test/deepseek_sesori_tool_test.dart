import "package:acp_plugin/acp_plugin.dart";
import "package:deepseek_plugin/src/api/deepseek_acp_api.dart";
import "package:deepseek_plugin/src/deepseek_event_mapper.dart";
import "package:deepseek_plugin/src/deepseek_message_time_parser.dart";
import "package:deepseek_plugin/src/repositories/mappers/deepseek_subagent_mapper.dart";
import "package:deepseek_plugin/src/repositories/trackers/deepseek_compaction_tracker.dart";
import "package:deepseek_plugin/src/repositories/trackers/deepseek_delegation_tracker.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  final mapper = DeepSeekEventMapper(
    launchDirectory: "/repo",
    pluginId: "deepseek",
    configurationTracker: AcpSessionConfigurationTracker(),
    childSessions: AcpChildSessionTracker(),
    api: const DeepSeekAcpApi(pluginId: "deepseek"),
    messageTimeParser: const DeepSeekMessageTimeParser(),
    subagentMapper: const DeepSeekSubagentMapper(agentId: "deepseek"),
    delegationTracker: DeepSeekDelegationTracker(),
    compactionTracker: DeepSeekCompactionTracker(clock: const ServerClock()),
  );

  test("a call titled with a Sesori MCP tool is marked as that Sesori tool", () {
    for (final (title, expected) in <(Object?, String?)>[
      ("mcp__sesori_bridge__list_wakeups", "list_wakeups"),
      ("mcp__sesori_bridge__send_page", "send_page"),
      ("mcp__other_server__list_wakeups", null),
      ("mcp__sesori_bridge_list_wakeups", null),
      ("read", null),
      (null, null),
    ]) {
      expect(
        mapper.sesoriToolForToolUpdate(update: {"sessionUpdate": "tool_call", "title": title}),
        expected,
        reason: "$title",
      );
    }
  });
}
