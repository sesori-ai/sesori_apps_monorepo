import "dart:async";

import "package:sesori_bridge/src/listeners/tool_approval_filing_listener.dart";
import "package:sesori_bridge/src/listeners/tool_approval_settlement_listener.dart";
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

  setUp(() {
    toolApprovals = _FakeToolApprovals();
    inbox = _FakeInbox();
  });

  tearDown(() async {
    // Not awaited: it completes only once a listener drains it.
    unawaited(toolApprovals.requests.close());
    await inbox.settled.close();
  });

  group("filing", () {
    late ToolApprovalFilingListener listener;

    setUp(() {
      listener = ToolApprovalFilingListener(toolApprovals: toolApprovals, inbox: inbox);
      addTearDown(listener.dispose);
    });

    test("withdraws the reply token approvals a restart left before it files new ones", () async {
      inbox.open = [
        _todo(id: "token-old", approval: _approval),
        _todo(
          id: "secret-old",
          approval: const SesoriInboxApproval.secretRun(
            command: "echo",
            folder: "/work",
            secretId: "sec-1",
            secretTitle: "API key",
            form: PageSecretForm.key,
            retention: PageSecretRetention.ephemeral,
            sessionId: "ses-a",
            sessionTitle: null,
          ),
        ),
      ];
      final request = _request();
      toolApprovals.requests.add(request);
      await pumpEventQueue();
      expect(inbox.events, isEmpty, reason: "nothing filed before start");

      await listener.start();
      await pumpEventQueue();

      expect(inbox.events, ["withdrew token-old", "filed todo-1"], reason: "secret runs are SecretRunService's");
      expect(toolApprovals.stored, [(request, "todo-1")]);
    });

    test("files even when withdrawing the old approvals fails", () async {
      inbox.failsOpen = true;
      await listener.start();
      toolApprovals.requests.add(_request());
      await pumpEventQueue();

      expect(inbox.events, ["filed todo-1"]);
    });

    test("a request whose To-do can't be stored is reported as not stored", () async {
      inbox.failsFiling = true;
      await listener.start();
      final request = _request();
      toolApprovals.requests.add(request);
      await pumpEventQueue();

      expect(toolApprovals.stored, isEmpty);
      expect(toolApprovals.notStored, [request]);
    });
  });

  test("settlement hands each answer to the waiting group", () async {
    final listener = ToolApprovalSettlementListener(inbox: inbox, toolApprovals: toolApprovals)..start();
    addTearDown(listener.dispose);

    inbox.settled.add(const InboxApprovalSettled(todoId: "todo-1", approved: true));
    await pumpEventQueue();
    expect(toolApprovals.settled, [("todo-1", true)]);
  });
}

ToolApprovalTodoRequest _request() => ToolApprovalTodoRequest(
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

Todo _todo({required String id, required SesoriInboxApproval approval}) => Todo(
  id: id,
  profileId: "profile-1",
  title: "Approve",
  details: "",
  summary: null,
  priority: SesoriInboxPriority.high,
  forAgentId: null,
  createdAt: DateTime.utc(2026),
  updatedAt: null,
  question: null,
  state: const TodoOpen(),
  kind: TodoApproval(approval: approval),
);

class _FakeToolApprovals() implements ToolGroupApprovalService {
  final StreamController<ToolApprovalTodoRequest> requests = StreamController();
  final List<(ToolApprovalTodoRequest, String)> stored = [];
  final List<ToolApprovalTodoRequest> notStored = [];
  final List<(String, bool)> settled = [];

  @override
  Stream<ToolApprovalTodoRequest> get todoRequests => requests.stream;

  @override
  void todoStored({required ToolApprovalTodoRequest request, required String todoId}) => stored.add((request, todoId));

  @override
  void todoNotStored({required ToolApprovalTodoRequest request}) => notStored.add(request);

  @override
  void todoSettled({required String todoId, required bool approved}) => settled.add((todoId, approved));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeInbox() implements InboxService {
  final StreamController<InboxApprovalSettled> settled = StreamController.broadcast();
  final List<String> events = [];
  List<Todo> open = [];
  bool failsOpen = false;
  bool failsFiling = false;

  @override
  Stream<InboxApprovalSettled> get settledApprovals => settled.stream;

  @override
  Future<List<Todo>> openApprovals() async => failsOpen ? throw StateError("database closed") : open;

  @override
  Future<void> withdrawApproval({required String todoId, required String reason}) async =>
      events.add("withdrew $todoId");

  @override
  Future<Todo> fileApproval({
    required SesoriAgent asker,
    required String title,
    required String pushTitle,
    required String details,
    required SesoriInboxApproval approval,
    required void Function(Todo todo) onStored,
  }) async {
    if (failsFiling) throw StateError("database closed");
    final todo = _todo(id: "todo-${events.where((event) => event.startsWith("filed")).length + 1}", approval: approval);
    events.add("filed ${todo.id}");
    onStored(todo);
    return todo;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
