import "dart:io";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/inbox_relay_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/sesori_message.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/inbox/inbox_tool_group.dart";
import "package:sesori_bridge/src/services/inbox_answer_notice_builder.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/page_answer_text_builder.dart";
import "package:sesori_bridge/src/services/page_submission_validator.dart";
import "package:sesori_bridge/src/services/sesori_message_service.dart";
import "package:sesori_bridge/src/services/work_list_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

import "../../helpers/agent_page_test_support.dart";
import "../../helpers/fake_pull_request_watch_service.dart";
import "../../helpers/issue_report_test_support.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

void main() {
  late AppDatabase db;
  late InboxService inbox;
  late TodoRepository todos;
  late SesoriMessageRepository messages;
  late ScriptedSessionNotices notices;
  late SesoriAgent sesori;
  late SesoriAgent seo;

  Future<Todo> notify({
    required SesoriAgent sender,
    SesoriNotificationKind kind = SesoriNotificationKind.urgent,
  }) => inbox.fileNotificationTodo(
    sender: sender,
    kind: kind,
    title: "Production is down",
    body: "The API answers 502 since 09:00.",
    reason: "Every customer request fails.",
  );

  Future<List<String>> toAgent() async => [
    for (final SesoriMessage message in await messages.unsent(
      agentSessionId: "seo",
      direction: SesoriMessageDirection.toAgent,
    ))
      message.text,
  ];

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final imagesRoot = Directory.systemTemp.createTempSync("notification_todo_test_");
    addTearDown(() => imagesRoot.deleteSync(recursive: true));
    final testClock = Clock.fixed(DateTime.utc(2026, 12, 13, 9));
    final profiles = await loadTestSesoriProfiles(database: db);
    final agents = await loadTestSesoriAgents(database: db);
    notices = ScriptedSessionNotices();
    final pages = QuestionPageRepository(
      dao: SesoriQuestionPageDao(database: db),
      clock: testClock,
    );
    todos = TodoRepository(
      dao: SesoriTodoDao(database: db),
      clock: testClock,
    );
    final records = SesoriToolRecordDao(database: db);
    final work = WorkListService(
      agents: agents,
      work: WorkListRepository(dao: records),
      pages: pages,
      todos: todos,
      pullRequests: FakePullRequestWatchService(),
      notices: notices,
      clock: testClock,
    );
    messages = SesoriMessageRepository(dao: records, clock: testClock);
    inbox = InboxService(
      agents: agents,
      profiles: profiles,
      pages: pages,
      todos: todos,
      pageDrafts: buildTestPageDraftService(imagesRoot: imagesRoot.path),
      validator: const PageSubmissionValidator(),
      notices: notices,
      answerNotices: const InboxAnswerNoticeBuilder(text: PageAnswerTextBuilder()),
      work: work,
      messages: SesoriMessageService(agents: agents, messages: messages, notices: notices, work: work),
      relays: InboxRelayRepository(dao: records, clock: testClock),
    );
    addTearDown(inbox.dispose);

    final profile = await profiles.createProfile(name: "Work", orchestratorPluginId: "claude");
    for (final (sessionId, role, name) in [
      ("orchestrator-a", SesoriAgentRole.orchestrator, "Sesori"),
      ("seo", SesoriAgentRole.agent, "SEO"),
    ]) {
      await insertTestSession(
        db: db,
        sessionId: sessionId,
        backendSessionId: "backend-$sessionId",
        pluginId: "claude",
        projectId: "/scratch",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      final member = await agents.addAgent(
        profileId: profile.id,
        role: role,
        name: name,
        label: null,
        sessionId: sessionId,
        pluginId: "claude",
      );
      switch (role) {
        case SesoriAgentRole.orchestrator:
          sesori = member;
        case SesoriAgentRole.agent:
          seo = member;
      }
    }
  });

  test("an agent's urgent notification is an urgent To-do for it, filed without a push or a message", () async {
    final pushes = <InboxItemPush>[];
    final counts = <InboxCounts>[];
    final subscriptions = [inbox.filedItems.listen(pushes.add), inbox.countChanges.listen(counts.add)];
    addTearDown(() => Future.wait([for (final subscription in subscriptions) subscription.cancel()]));

    final todo = await notify(sender: seo);
    await pumpEventQueue();

    expect(pushes, isEmpty);
    expect(counts.last.todos, 1);
    expect(await toAgent(), isEmpty);
    expect(notices.sent, isEmpty);

    final wire = (await inbox.inbox(profileId: seo.profileId, settledLimit: 10)).todos.single;
    expect(wire.id, todo.id);
    expect(wire.title, "Production is down");
    expect(wire.details, "The API answers 502 since 09:00.");
    expect(wire.priority, SesoriInboxPriority.urgent);
    expect(wire.forAgent?.id, seo.id);
    expect(
      wire.kind,
      const SesoriInboxTodoNotification(kind: SesoriNotificationKind.urgent, reason: "Every customer request fails."),
    );
  });

  test("Sesori's requested notification is a high To-do for no agent", () async {
    final todo = await notify(sender: sesori, kind: SesoriNotificationKind.requested);

    final stored = await todos.find(id: todo.id);
    expect(stored?.priority, SesoriInboxPriority.high);
    expect(stored?.forAgentId, isNull);
    expect(
      stored?.kind,
      isA<TodoNotification>().having(
        (kind) => kind.notification.kind,
        "kind",
        SesoriNotificationKind.requested,
      ),
    );
  });

  test("list_todos names a waiting notification's kind", () async {
    final todo = await notify(sender: seo, kind: SesoriNotificationKind.requested);

    final result = await InboxToolGroup(inbox: inbox, reports: UnusedIssueReportService()).call(
      tool: "list_todos",
      caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
      arguments: const {},
    );

    expect(result.text, contains("- ${todo.id}: “Production is down”, high, requested notification to the user"));
  });

  test("a notification settled just before a restart sends Sesori no notice on recovery", () async {
    final todo = await notify(sender: seo);
    // The settle's own write, as left by a restart right after it.
    await todos.settle(id: todo.id, outcome: const TodoOutcomeDone(note: null));

    await inbox.resumePending();
    await pumpEventQueue();

    expect(notices.sent, isEmpty);
    expect(await toAgent(), isEmpty);
  });

  test("settling a notification tells neither its sender nor Sesori", () async {
    final done = await notify(sender: seo);
    final cantDo = await notify(sender: seo, kind: SesoriNotificationKind.requested);

    await inbox.settleTodo(
      todoId: done.id,
      outcome: const TodoOutcomeDone(note: "Seen"),
    );
    await inbox.settleTodo(
      todoId: cantDo.id,
      outcome: const TodoOutcomeCantDo(note: "Not now"),
    );
    await pumpEventQueue();

    expect((await todos.find(id: done.id))?.state, isA<TodoDone>());
    expect((await todos.find(id: cantDo.id))?.state, isA<TodoCantDo>());
    expect(await toAgent(), isEmpty);
    expect(notices.sent, isEmpty);

    // Sesori's next answers notice leaves them out too.
    final ordinary = await inbox.fileTodo(
      caller: const SesoriToolCaller(sessionId: "orchestrator-a"),
      title: "Renew the domain",
      details: "Pay the invoice.",
      summary: null,
      priority: SesoriInboxPriority.normal,
      forAgentId: null,
      mcpServerKey: null,
    );
    await inbox.settleTodo(todoId: ordinary.id, outcome: const TodoOutcomeDone(note: null));
    await pumpEventQueue();
    expect(notices.sent.single.notice.summary, "You did “Renew the domain”.");
  });
}
