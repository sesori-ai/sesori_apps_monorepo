import "package:acp_plugin/acp_plugin.dart";
import "package:muse_plugin/src/muse_event_mapper.dart";
import "package:test/test.dart";

void main() {
  final mapper = MuseEventMapper(
    launchDirectory: "/repo",
    pluginId: "muse",
    configurationTracker: AcpSessionConfigurationTracker(),
    childSessions: AcpChildSessionTracker(),
  );

  test("reads Muse's tool name and spots a Sesori tool", () {
    final update = {
      "sessionUpdate": "tool_call",
      "_meta": {"museTool": "mcp__sesori_bridge__list_tasks"},
    };
    expect(mapper.toolNameForToolUpdate(update: update), "mcp__sesori_bridge__list_tasks");
    expect(mapper.sesoriToolForToolUpdate(update: update), "list_tasks");
  });

  test("another server's tool is not a Sesori tool", () {
    final update = {
      "sessionUpdate": "tool_call",
      "_meta": {"museTool": "mcp__other__list_tasks"},
    };
    expect(mapper.sesoriToolForToolUpdate(update: update), isNull);
    expect(mapper.toolNameForToolUpdate(update: const {"sessionUpdate": "tool_call"}), isNull);
  });
}
