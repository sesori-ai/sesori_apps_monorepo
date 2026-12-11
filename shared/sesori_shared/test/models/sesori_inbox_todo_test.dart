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
  );

  test("an MCP sign-in To-do round-trips, and one from an older bridge has none", () {
    expect(SesoriInboxTodo.fromJson(todo.toJson()), todo);
    final older = todo.toJson()..remove("mcpSignIn");
    expect(SesoriInboxTodo.fromJson(older).mcpSignIn, isNull);
  });
}
