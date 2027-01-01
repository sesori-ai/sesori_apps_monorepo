import "dart:io";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/push/push_dispatcher.dart";
import "package:sesori_bridge/src/push/push_send_outcome.dart";
import "package:sesori_bridge/src/repositories/inbox_relay_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/sesori_message.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/sesori_message_hold_tracker.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/inbox/inbox_tool_group.dart";
import "package:sesori_bridge/src/services/inbox_answer_notice_builder.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/page_answer_text_builder.dart";
import "package:sesori_bridge/src/services/page_submission_validator.dart";
import "package:sesori_bridge/src/services/sesori_message_service.dart";
import "package:sesori_bridge/src/services/user_notification_service.dart";
import "package:sesori_bridge/src/services/work_list_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

import "../../helpers/agent_page_test_support.dart";
import "../../helpers/fake_mcp_repository.dart";
import "../../helpers/fake_pull_request_watch_service.dart";
import "../../helpers/issue_report_test_support.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/secret_test_support.dart";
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
  late DateTime now;
  late _FakePushDispatcher push;
  late InboxToolGroup tools;
  late UserNotificationService notifications;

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
    now = DateTime.utc(2026, 12, 13, 9);
    final testClock = Clock(() => now);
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
    final secretService = await loadTestSecretService(database: db);
    inbox = InboxService(
      agents: agents,
      profiles: profiles,
      pages: pages,
      todos: todos,
      pageDrafts: buildTestPageDraftService(imagesRoot: imagesRoot.path, secrets: secretService),
      validator: const PageSubmissionValidator(),
      notices: notices,
      answerNotices: const InboxAnswerNoticeBuilder(text: PageAnswerTextBuilder()),
      work: work,
      messages: SesoriMessageService(
        agents: agents,
        messages: messages,
        notices: notices,
        work: work,
        holds: SesoriMessageHoldTracker(),
      ),
      secrets: secretService,
      mcp: FakeMcpRepository(),
      relays: InboxRelayRepository(dao: records, clock: testClock),
    );
    addTearDown(inbox.dispose);
    push = _FakePushDispatcher();
    notifications = UserNotificationService(agents: agents, todos: todos, inbox: inbox, push: push);
    tools = InboxToolGroup(
      canPersistSecrets: false,
      inbox: inbox,
      reports: UnusedIssueReportService(),
      notifications: notifications,
    );

    final profile = await profiles.createProfile(
      name: "Work",
      orchestratorPluginId: "claude",
      orchestratorAccountId: null,
    );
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

    final result =
        await InboxToolGroup(
          canPersistSecrets: false,
          inbox: inbox,
          reports: UnusedIssueReportService(),
          notifications: UnusedUserNotificationService(),
        ).call(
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

  group("notify_user", () {
    Future<SesoriToolResult> notifyUser({
      required String sessionId,
      String kind = "urgent",
      String title = "Production is down",
    }) => tools.call(
      tool: "notify_user",
      caller: SesoriToolCaller(sessionId: sessionId),
      arguments: {"kind": kind, "title": title, "body": "The API answers 502.", "reason": "Every request fails."},
    );

    test("an agent's urgent notification is pushed under its name and filed as its To-do", () async {
      final result = await notifyUser(sessionId: "seo");

      expect(result, isA<SesoriToolSuccess>());
      expect(result.text, startsWith("Sent to the user's phone."));
      final sent = push.sent.single;
      expect(sent.kind, SesoriNotificationKind.urgent);
      expect(sent.agentId, seo.id);
      expect(sent.senderName, "SEO");
      final todo = await todos.find(id: sent.todoId);
      expect(todo?.priority, SesoriInboxPriority.urgent);
      expect(todo?.forAgentId, seo.id);
    });

    test("Sesori's notification is sent as Sesori for no agent", () async {
      await notifyUser(sessionId: "orchestrator-a", kind: "requested");

      expect(push.sent.single.senderName, "Sesori");
      expect(push.sent.single.agentId, isNull);
    });

    test("an undelivered notification keeps its To-do and says why and what to do", () async {
      push.outcome = const PushNotDelivered(reason: PushUndeliveredReason.permissionDenied);

      final urgent = await notifyUser(sessionId: "seo");
      final requested = await notifyUser(sessionId: "seo", kind: "requested");

      expect(
        urgent.text,
        "Not delivered: notifications for Sesori are turned off in the phone's settings. Do not send it again. "
        "It waits as an urgent To-do in the Sesori app, which the user sees when they open it.",
      );
      expect(requested.text, endsWith("mention it once in your next report to the user."));
      expect(await todos.find(id: push.sent.first.todoId), isNotNull);
    });

    test("one urgent notification per sender every 10 minutes; requested ones are not capped", () async {
      await notifyUser(sessionId: "seo");
      now = now.add(const Duration(minutes: 9));

      final tooSoon = await notifyUser(sessionId: "seo", title: "Still down");
      expect(tooSoon, isA<SesoriToolFailure>());
      expect(tooSoon.text, contains("less than 10 minutes ago"));
      expect(push.sent, hasLength(1));

      expect(await notifyUser(sessionId: "orchestrator-a"), isA<SesoriToolSuccess>());
      expect(await notifyUser(sessionId: "seo", kind: "requested"), isA<SesoriToolSuccess>());

      now = now.add(const Duration(minutes: 1));
      expect(await notifyUser(sessionId: "seo", title: "Still down"), isA<SesoriToolSuccess>());
      expect(push.sent, hasLength(4));
    });

    test("a bridge alert leaves Sesori's urgent window untouched, before or after its own notification", () async {
      Future<PushSendOutcome> alert() => notifications.notifyFromBridge(
        profileId: sesori.profileId,
        title: "Disk almost full",
        body: "Only 0.5 GiB free.",
      );

      expect(await alert(), isA<PushSent>());
      expect(await notifyUser(sessionId: "orchestrator-a"), isA<SesoriToolSuccess>());
      now = now.add(const Duration(minutes: 5));
      expect(await alert(), isA<PushSent>());
      // Ten minutes after Sesori's own notification, though only six after the alert.
      now = now.add(const Duration(minutes: 6));
      expect(await notifyUser(sessionId: "orchestrator-a", title: "Still down"), isA<SesoriToolSuccess>());

      expect([for (final sent in push.sent) sent.senderName], everyElement("Sesori"));
      expect(push.sent, hasLength(4));
      final alertTodos = [
        for (final todo in await todos.open(profileId: sesori.profileId))
          if (todo.title == "Disk almost full") todo,
      ];
      expect(alertTodos, hasLength(2));
      // Each push went out under its To-do's id, which takes it back later.
      expect([for (final sent in push.sent) sent.todoId], containsAll([for (final todo in alertTodos) todo.id]));
      expect(alertTodos.first.priority, SesoriInboxPriority.urgent);
      expect(alertTodos.first.kind, isA<TodoOrdinary>());
    });

    test("refuses a title that is too long and a caller outside Sesori, without filing", () async {
      final long = await notifyUser(sessionId: "seo", title: "x" * 81);
      final outsider = await notifyUser(sessionId: "outside");

      expect(long.text, "title is longer than 80 characters.");
      expect(outsider.text, startsWith("notify_user is only for Sesori and its agents."));
      expect(push.sent, isEmpty);
    });
  });
}

typedef _SentNotification = ({String todoId, SesoriNotificationKind kind, String? agentId, String? senderName});

class _FakePushDispatcher() implements PushDispatcher {
  final List<_SentNotification> sent = [];
  PushSendOutcome outcome = const PushSent(devices: 1);

  @override
  Future<PushSendOutcome> sendAgentNotification({
    required String todoId,
    required SesoriNotificationKind kind,
    required String? agentId,
    required String? senderName,
    required String title,
    required String body,
  }) async {
    sent.add((todoId: todoId, kind: kind, agentId: agentId, senderName: senderName));
    return outcome;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
