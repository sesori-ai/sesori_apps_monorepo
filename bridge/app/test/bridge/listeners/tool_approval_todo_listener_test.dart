import "dart:async";

import "package:sesori_bridge/src/listeners/tool_approval_todo_listener.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/tool_group_approval_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _approval = SesoriInboxApproval.replyTokenCommand(command: "mint-token", sessionId: "ses-a", sessionTitle: null);

void main() {
  late _FakeToolApprovals toolApprovals;
  late _FakeInbox inbox;
  late ToolApprovalTodoListener listener;

  setUp(() {
    toolApprovals = _FakeToolApprovals();
    inbox = _FakeInbox();
    listener = ToolApprovalTodoListener(toolApprovals: toolApprovals, inbox: inbox)..start();
  });

  tearDown(() async {
    await listener.dispose();
    await toolApprovals.requests.close();
    await inbox.settled.close();
  });

  test("files each request as an approval To-do and hands its answer back", () async {
    toolApprovals.requests.add(_request(requestId: "pr_monitor-0"));
    await pumpEventQueue();

    expect(inbox.filed, [("Use a new reply token command", "details", _approval)]);
    expect(toolApprovals.filed, [("pr_monitor-0", "todo-1")]);

    inbox.settled.add(const InboxApprovalSettled(todoId: "todo-1", approved: true));
    await pumpEventQueue();
    expect(toolApprovals.settled, [("todo-1", true)]);
  });

  test("a request whose To-do can't be filed is reported with no To-do", () async {
    inbox.fails = true;
    toolApprovals.requests.add(_request(requestId: "pr_monitor-0"));
    await pumpEventQueue();

    expect(toolApprovals.filed, [("pr_monitor-0", null)]);
  });
}

ToolApprovalTodoRequest _request({required String requestId}) => ToolApprovalTodoRequest(
  requestId: requestId,
  asker: SesoriAgent(
    id: "agent-1",
    profileId: "profile-1",
    role: SesoriAgentRole.agent,
    name: "Builder",
    label: null,
    sessionId: "ses-a",
    pluginId: "codex",
    pause: null,
    createdAt: DateTime.utc(2026),
    retiredAt: null,
  ),
  title: "Use a new reply token command",
  details: "details",
  approval: _approval,
);

class _FakeToolApprovals() implements ToolGroupApprovalService {
  final StreamController<ToolApprovalTodoRequest> requests = StreamController();
  final List<(String, String?)> filed = [];
  final List<(String, bool)> settled = [];

  @override
  Stream<ToolApprovalTodoRequest> get todoRequests => requests.stream;

  @override
  void todoFiled({required String requestId, required String? todoId}) => filed.add((requestId, todoId));

  @override
  void todoSettled({required String todoId, required bool approved}) => settled.add((todoId, approved));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeInbox() implements InboxService {
  final StreamController<InboxApprovalSettled> settled = StreamController.broadcast();
  final List<(String, String, SesoriInboxApproval)> filed = [];
  bool fails = false;

  @override
  Stream<InboxApprovalSettled> get settledApprovals => settled.stream;

  @override
  Future<Todo> fileApproval({
    required SesoriAgent asker,
    required String title,
    required String details,
    required SesoriInboxApproval approval,
  }) async {
    if (fails) throw StateError("database closed");
    filed.add((title, details, approval));
    return Todo(
      id: "todo-${filed.length}",
      profileId: asker.profileId,
      title: title,
      details: details,
      summary: null,
      priority: SesoriInboxPriority.high,
      forAgentId: null,
      createdAt: DateTime.utc(2026),
      updatedAt: null,
      question: null,
      state: const TodoOpen(),
      kind: TodoApproval(approval: approval),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
