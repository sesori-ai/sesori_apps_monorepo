import "package:acp_plugin/acp_plugin.dart";
import "package:antigravity_plugin/antigravity_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  late AntigravityEventMapper mapper;

  setUp(() {
    mapper = AntigravityEventMapper(
      launchDirectory: "/synthetic",
      pluginId: AntigravityIdentity.pluginId,
      configurationTracker: AcpSessionConfigurationTracker(),
      childSessions: AcpChildSessionTracker(),
      protocolMapper: const AntigravityProtocolMapper(),
    );
  });

  PluginMessagePartTool toolPart({required Map<String, dynamic> update}) {
    final events = mapper.map(
      AcpNotification(
        method: AcpMethods.sessionUpdate,
        params: {"sessionId": "session-1", "update": update},
      ),
    );
    return events.whereType<BridgeSseMessagePartUpdated>().single.part as PluginMessagePartTool;
  }

  test("a call to a Sesori MCP tool is marked, and its titleless completion keeps the mark", () {
    // Shapes from a live 1.5.2 run: the call is titled `<server>_<tool>`, and
    // the completing update carries no title.
    final started = toolPart(
      update: {
        "sessionUpdate": "tool_call",
        "toolCallId": "call-1",
        "title": "sesori_bridge_get_brief",
        "kind": "other",
        "status": "pending",
      },
    );
    expect(started.sesoriTool, "get_brief");

    final completed = toolPart(
      update: {"sessionUpdate": "tool_call_update", "toolCallId": "call-1", "status": "completed"},
    );
    expect(completed.sesoriTool, "get_brief");
  });

  test("only a title under Sesori's server names Sesori's tool", () {
    for (final (title, expected) in <(Object?, String?)>[
      ("sesori_bridge_list_harnesses", "list_harnesses"),
      ("sesori_bridge_create_agent", "create_agent"),
      ("github_search", null),
      ("run_command", null),
      ("sesori_bridge_", null),
      // Servers whose names only share the prefix's start.
      ("sesori_bridgex_get_brief", null),
      ("sesori_bridge2_list_agents", null),
      ("my_sesori_bridge_get_brief", null),
      // A server `sesori_bridge_reports` calling `list`: the rest is no Sesori tool.
      ("sesori_bridge_reports_list", null),
      ("sesori_bridge_get_guide", "get_guide"),
      (null, null),
    ]) {
      expect(mapper.sesoriToolForToolUpdate(update: {"title": title}), expected, reason: "$title");
    }
  });
}
