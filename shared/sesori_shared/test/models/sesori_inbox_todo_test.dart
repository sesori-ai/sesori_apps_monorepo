import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  const todo = SesoriInboxTodo(
    id: "todo-1",
    title: "Sign in to Linear",
    details: "Linear needs you to sign in.",
    summary: null,
    priority: SesoriInboxPriority.high,
    forAgent: SesoriInboxAgentTag(id: "agent-1", name: "Builder"),
    createdAt: 1,
    updatedAt: null,
    question: null,
    state: SesoriInboxTodoOpen(),
    mcpSignIn: SesoriInboxTodoMcpSignIn(
      inventory: McpInventoryRequest(
        pluginId: "claude",
        scope: McpSessionScope(sessionId: "session-1"),
      ),
      serverKey: "linear",
    ),
    issueReport: null,
  );

  test("an MCP sign-in To-do round-trips, and one from an older bridge has none", () {
    expect(SesoriInboxTodo.fromJson(todo.toJson()), todo);
    final older = todo.toJson()..remove("mcpSignIn");
    expect(SesoriInboxTodo.fromJson(older).mcpSignIn, isNull);
  });

  group("issue report", () {
    final report = todo.copyWith(
      mcpSignIn: null,
      issueReport: const SesoriInboxIssueReport(
        excerpt: "Unhandled exception at <project-1>/lib/main.dart:12",
        versions: IssueReportVersions(
          bridgeVersion: "2.0.0",
          harness: "claude",
          harnessVersion: "2.1.3",
          os: "macOS 15.2",
        ),
      ),
    );

    test("round-trips", () {
      expect(SesoriInboxTodo.fromJson(report.toJson()), report);
    });

    test("round-trips without an excerpt or harness version, omitting both keys", () {
      final bare = report.copyWith(
        issueReport: const SesoriInboxIssueReport(
          excerpt: null,
          versions: IssueReportVersions(bridgeVersion: "2.0.0", harness: "codex", harnessVersion: null, os: "Linux"),
        ),
      );
      final json = bare.toJson();
      expect(json["issueReport"], {
        "versions": {"bridgeVersion": "2.0.0", "harness": "codex", "os": "Linux"},
      });
      expect(SesoriInboxTodo.fromJson(json), bare);
    });

    test("a To-do from an older bridge has none", () {
      final older = report.toJson()..remove("issueReport");
      expect(SesoriInboxTodo.fromJson(older).issueReport, isNull);
    });

    test("a harness a newer bridge added stays intact", () {
      final json = report.toJson()
        ..["issueReport"] = {
          "versions": {"bridgeVersion": "3.0.0", "harness": "future-harness", "os": "Windows 11"},
        };
      expect(SesoriInboxTodo.fromJson(json).issueReport?.versions.harness, "future-harness");
    });
  });
}
