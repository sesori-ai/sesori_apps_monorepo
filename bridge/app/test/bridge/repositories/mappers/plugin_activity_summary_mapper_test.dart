import "package:sesori_bridge/src/repositories/mappers/plugin_activity_summary_mapper.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  String? summaryOf(String? command) =>
      PluginActiveSession(
            id: "native",
            mainAgentRunning: false,
            childSessionIds: const [],
            backgroundCommands: [PluginBackgroundCommand(id: "shell-1", command: command, startedAt: null)],
          )
          .toSharedActiveSession(
            sessionId: "root",
            childSessionIds: const [],
            lastUserActivityAt: null,
            updatedAt: 1,
            canStopBackgroundCommands: true,
          )
          .backgroundCommands
          .single
          .command;

  test("keeps a one-line command", () => expect(summaryOf("  npm run dev  "), "npm run dev"));

  test("marks the lines it drops", () => expect(summaryOf("cd app\nnpm test"), "cd app …"));

  test("caps a long first line at 200 characters", () => expect(summaryOf("x" * 300), "${"x" * 200}…"));

  test("never splits an emoji at the cap", () => expect(summaryOf("${"x" * 199}😀😀"), "${"x" * 199}😀…"));

  test("has nothing for a missing or blank command", () {
    expect(summaryOf(null), isNull);
    expect(summaryOf(" \n "), isNull);
  });
}
