import "package:flutter_test/flutter_test.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/tool_label.dart";
import "package:sesori_shared/sesori_shared.dart";

MessagePartTool _part({required String tool, required String? sesoriTool, required SesoriToolDetail? detail}) =>
    MessagePartTool(
      id: "tool-1",
      sessionID: "session-1",
      messageID: "message-1",
      tool: tool,
      state: const ToolState(status: ToolStatus.completed, title: null, shellCommand: null, output: null, error: null),
      sesoriTool: sesoriTool,
      sesoriDetail: detail,
    );

void main() {
  final loc = AppLocalizationsEn();
  String label({required String tool, required String? sesoriTool, required SesoriToolDetail? detail}) => toolLabel(
    loc: loc,
    part: _part(tool: tool, sesoriTool: sesoriTool, detail: detail),
  );

  group("parseMcpToolName", () {
    test("reads Claude, Codex, DeepSeek, Pi and Hermes mcp__server__tool", () {
      expect(parseMcpToolName(name: "mcp__context7__resolve_library_id"), (
        server: "context7",
        tool: "resolve_library_id",
      ));
      expect(parseMcpToolName(name: "mcp__my_server__get_docs"), (server: "my_server", tool: "get_docs"));
    });

    test("reads Grok server__tool", () {
      expect(parseMcpToolName(name: "context7__resolve_library_id"), (
        server: "context7",
        tool: "resolve_library_id",
      ));
    });

    test("reads code-mode server.tool", () {
      expect(parseMcpToolName(name: "context7.get_docs"), (server: "context7", tool: "get_docs"));
    });

    test("reads Oh My Pi mcp__server_tool as one name", () {
      expect(parseMcpToolName(name: "mcp__context7_get_docs"), (server: null, tool: "context7_get_docs"));
    });

    test("leaves OpenCode and Antigravity server_tool and built-in tools alone", () {
      expect(parseMcpToolName(name: "context7_get_docs"), isNull);
      expect(parseMcpToolName(name: "apply_patch"), isNull);
      expect(parseMcpToolName(name: "Read"), isNull);
      expect(parseMcpToolName(name: "mcp__"), isNull);
    });
  });

  group("toolLabel", () {
    test("says in words that OpenCode's code mode ran", () {
      expect(label(tool: "execute", sesoriTool: null, detail: null), "Ran a script");
    });

    test("OpenCode's code mode reads as run only once it is over", () {
      for (final (status, text) in [
        (ToolStatus.pending, "Run a script"),
        (ToolStatus.running, "Working…"),
        (ToolStatus.cancelled, "Run a script"),
        (ToolStatus.error, "Ran a script"),
      ]) {
        final part = _part(tool: "execute", sesoriTool: null, detail: null);
        expect(
          toolLabel(
            loc: loc,
            part: part.copyWith(state: part.state.copyWith(status: status)),
          ),
          text,
        );
      }
    });

    test("names the agent a message went to, or says an agent", () {
      const detail = SesoriToolDetail.messageAgent(
        truncated: false,
        agentId: "agent-1",
        agentName: "VESPR",
        preview: "Hi",
        workItem: null,
        messageId: "msg-1",
        text: null,
      );
      expect(
        label(tool: "mcp__sesori_bridge__message_agent", sesoriTool: "message_agent", detail: detail),
        "Messaged VESPR",
      );
      expect(label(tool: "message_agent", sesoriTool: "message_agent", detail: null), "Messaged an agent");
    });

    test("names the PR, question page and duty a call acted on", () {
      expect(
        label(tool: "watch_pr", sesoriTool: "watch_pr", detail: const SesoriToolDetail.watchPr(pr: 3160)),
        "Watching #3160",
      );
      expect(
        label(
          tool: "file_question_page",
          sesoriTool: "file_question_page",
          detail: const SesoriToolDetail.filedQuestionPage(title: "Launch date"),
        ),
        "Filed page “Launch date”",
      );
      expect(
        label(
          tool: "create_duty",
          sesoriTool: "create_duty",
          detail: const SesoriToolDetail.createdDuty(name: "Weekly deps"),
        ),
        "Created duty “Weekly deps”",
      );
      // A kind a newer bridge sends keeps the tool's own label.
      expect(
        label(tool: "watch_pr", sesoriTool: "watch_pr", detail: const SesoriToolDetail.unknown()),
        "Watching a PR",
      );
    });

    test("gives the common Sesori tools their own label, whatever the harness called them", () {
      expect(label(tool: "sesori_bridge_watch_pr", sesoriTool: "watch_pr", detail: null), "Watching a PR");
      expect(
        label(tool: "mcp__sesori_bridge__file_question_page", sesoriTool: "file_question_page", detail: null),
        "Filed a question page",
      );
      expect(label(tool: "sesori_bridge__create_duty", sesoriTool: "create_duty", detail: null), "Created a duty");
    });

    test("names a Sesori tool without claiming its outcome until it completes", () {
      for (final status in [ToolStatus.pending, ToolStatus.running, ToolStatus.error, ToolStatus.cancelled]) {
        final part = _part(tool: "mcp__sesori_bridge__send_page", sesoriTool: "send_page", detail: null);
        final unfinished = part.copyWith(state: part.state.copyWith(status: status));
        expect(toolLabel(loc: loc, part: unfinished), "Sesori › send page");
      }
    });

    test("reads any other Sesori tool in words", () {
      expect(
        label(tool: "mcp__sesori_bridge__list_work", sesoriTool: "list_work", detail: null),
        "Used Sesori: list work",
      );
    });

    test("shows another server's MCP tool as server › tool, with spaces for underscores", () {
      expect(label(tool: "mcp__my_server__get_docs", sesoriTool: null, detail: null), "my server › get docs");
      expect(label(tool: "mcp__context7_get_docs", sesoriTool: null, detail: null), "context7 get docs");
    });

    test("keeps a built-in tool's name and labels a nameless one", () {
      expect(label(tool: "apply_patch", sesoriTool: null, detail: null), "apply_patch");
      expect(label(tool: "", sesoriTool: null, detail: null), "Tool");
    });
  });
}
