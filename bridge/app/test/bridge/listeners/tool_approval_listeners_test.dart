import "dart:async";

import "package:sesori_bridge/src/listeners/secret_run_answer_listener.dart";
import "package:sesori_bridge/src/listeners/tool_approval_filing_listener.dart";
import "package:sesori_bridge/src/listeners/tool_approval_settlement_listener.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/secret_run_service.dart";
import "package:sesori_bridge/src/services/tool_group_approval_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _approval = SesoriInboxApproval.replyTokenCommand(command: "mint-token", sessionId: "ses-a", sessionTitle: null);
const _secretRun = SesoriInboxApproval.secretRun(
  command: "echo",
  folder: "/work",
  secretId: "sec-1",
  secretTitle: "API key",
  form: PageSecretForm.key,
  retention: PageSecretRetention.ephemeral,
  sessionId: "ses-a",
  sessionTitle: null,
);
const _secretSave = SesoriInboxApproval.secretSave(
  command: "sops -d x",
  folder: "/work",
  secretTitle: "Prod token",
  retention: PageSecretRetention.ephemeral,
  sessionId: "ses-a",
  sessionTitle: null,
);

void main() {
  late _FakeToolApprovals toolApprovals;
  late _FakeInbox inbox;

  late List<String> events;

  setUp(() {
    events = [];
    toolApprovals = _FakeToolApprovals(events: events);
    inbox = _FakeInbox(events: events);
  });

  tearDown(() async {
    // Not awaited: it completes only once a listener drains it.
    unawaited(toolApprovals.requests.close());
    await inbox.answers.close();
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
        _todo(id: "secret-old", approval: _secretRun),
      ];
      final request = _request();
      toolApprovals.requests.add(request);
      await pumpEventQueue();
      expect(events, isEmpty, reason: "nothing filed before start");

      await listener.start();
      await pumpEventQueue();

      expect(events, [
        "withdrew token-old",
        "filed todo-1",
        "stored todo-1",
        "announced todo-1",
      ], reason: "secret runs are SecretRunService's, and the group waits before the user is told");
      expect(toolApprovals.stored, [(request, "todo-1")]);
    });

    test("files even when withdrawing the old approvals fails", () async {
      inbox.failsOpen = true;
      await listener.start();
      toolApprovals.requests.add(_request());
      await pumpEventQueue();

      expect(events, ["filed todo-1", "stored todo-1", "announced todo-1"]);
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

  test("settlement hands each reply token answer, and only those, to the waiting group", () async {
    final listener = ToolApprovalSettlementListener(inbox: inbox, toolApprovals: toolApprovals)..start();
    addTearDown(listener.dispose);

    inbox.answers
      ..add(
        const InboxApprovalAnswered(todoId: "todo-1", approval: _approval, decision: SesoriApprovalDecision.approve),
      )
      ..add(const InboxApprovalAnswered(todoId: "todo-2", approval: _approval, decision: SesoriApprovalDecision.deny))
      ..add(
        const InboxApprovalAnswered(todoId: "todo-3", approval: _secretRun, decision: SesoriApprovalDecision.approve),
      );
    await pumpEventQueue();
    expect(toolApprovals.settled, [("todo-1", true), ("todo-2", false)]);
  });

  test("secret run and save answers, and only those, go to the waiting run", () async {
    final runs = _FakeSecretRuns();
    final listener = SecretRunAnswerListener(inbox: inbox, runs: runs)..start();
    addTearDown(listener.dispose);

    inbox.answers
      ..add(
        const InboxApprovalAnswered(
          todoId: "todo-1",
          approval: _secretRun,
          decision: SesoriApprovalDecision.alwaysAllow,
        ),
      )
      ..add(const InboxApprovalAnswered(todoId: "todo-2", approval: _approval, decision: SesoriApprovalDecision.deny))
      ..add(
        const InboxApprovalAnswered(todoId: "todo-3", approval: _secretSave, decision: SesoriApprovalDecision.deny),
      );
    await pumpEventQueue();
    expect(runs.answered, [
      ("todo-1", SesoriApprovalDecision.alwaysAllow),
      ("todo-3", SesoriApprovalDecision.deny),
    ]);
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
    sessionNumber: 1,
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
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  returnedAt: null,
  announcedAt: null,
  handedOverAt: null,
  result: null,
);

class _FakeToolApprovals({required final List<String> _events}) implements ToolGroupApprovalService {
  final StreamController<ToolApprovalTodoRequest> requests = StreamController();
  final List<(ToolApprovalTodoRequest, String)> stored = [];
  final List<ToolApprovalTodoRequest> notStored = [];
  final List<(String, bool)> settled = [];

  @override
  Stream<ToolApprovalTodoRequest> get todoRequests => requests.stream;

  @override
  void todoStored({required ToolApprovalTodoRequest request, required String todoId}) {
    _events.add("stored $todoId");
    stored.add((request, todoId));
  }

  @override
  void todoNotStored({required ToolApprovalTodoRequest request}) => notStored.add(request);

  @override
  void todoSettled({required String todoId, required bool approved}) => settled.add((todoId, approved));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSecretRuns() implements SecretRunService {
  final List<(String, SesoriApprovalDecision)> answered = [];

  @override
  void approvalAnswered({required String todoId, required SesoriApprovalDecision decision}) =>
      answered.add((todoId, decision));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeInbox({required final List<String> _events}) implements InboxService {
  final StreamController<InboxApprovalAnswered> answers = StreamController.broadcast();
  List<Todo> open = [];
  bool failsOpen = false;
  bool failsFiling = false;

  @override
  Stream<InboxApprovalAnswered> get approvalAnswers => answers.stream;

  @override
  Future<List<Todo>> openApprovals() async => failsOpen ? throw StateError("database closed") : open;

  @override
  Future<bool> withdrawApproval({required String todoId, required String reason}) async {
    _events.add("withdrew $todoId");
    return true;
  }

  @override
  Future<Todo> fileApproval({
    required SesoriAgent asker,
    required String title,
    required String details,
    required SesoriInboxApproval approval,
  }) async {
    if (failsFiling) throw StateError("database closed");
    final todo = _todo(
      id: "todo-${_events.where((event) => event.startsWith("filed")).length + 1}",
      approval: approval,
    );
    _events.add("filed ${todo.id}");
    return todo;
  }

  @override
  Future<void> announceApproval({required Todo todo, required String pushTitle}) async =>
      _events.add("announced ${todo.id}");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
