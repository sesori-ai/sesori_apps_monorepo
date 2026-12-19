import "dart:async";
import "dart:convert";
import "dart:io";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/push/push_notification_content_builder.dart";
import "package:sesori_bridge/src/repositories/inbox_relay_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/sesori_message.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_profile_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/sesori_message_hold_tracker.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/routing/ask_todo_handler.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/inbox/inbox_tool_group.dart";
import "package:sesori_bridge/src/services/inbox_answer_notice_builder.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/issue_report_service.dart";
import "package:sesori_bridge/src/services/page_answer_text_builder.dart";
import "package:sesori_bridge/src/services/page_submission_validator.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge/src/services/sesori_message_service.dart";
import "package:sesori_bridge/src/services/work_list_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show HostIdentity, HostIdentityProvider, bridgeVersion;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

import "../../helpers/agent_page_test_support.dart";
import "../../helpers/fake_filesystem_api.dart";
import "../../helpers/fake_git_cli_api.dart";
import "../../helpers/fake_mcp_repository.dart";
import "../../helpers/fake_pull_request_watch_service.dart";
import "../../helpers/issue_report_test_support.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

const _orchestrator = SesoriToolCaller(sessionId: "orchestrator-a");
const _agent = SesoriToolCaller(sessionId: "seo");

class _FakeHost() implements HostIdentityProvider {
  @override
  HostIdentity read() => const HostIdentity(
    homeDirectory: "/Users/alexd",
    userName: "alexd",
    hostName: "alexd-mbp.local",
    os: "macOS 15.2",
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePlugins() implements PluginLifecycleService {
  @override
  String? runtimeVersion({required String pluginId}) => "1.4.0";

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late AppDatabase db;
  late DateTime now;
  late InboxService inbox;
  late IssueReportService service;
  late TodoRepository todos;
  late SesoriMessageRepository messages;
  late ScriptedSessionNotices notices;
  late SesoriAgent seo;
  late SesoriAgentRepository agents;
  late SesoriProfileRepository profiles;

  Future<IssueReportFileResult> file({
    SesoriToolCaller caller = _agent,
    String title = "Wake-up never fires",
    String description = "Scheduled it for 9:00.",
    String? excerpt,
  }) => service.file(
    caller: caller,
    title: title,
    description: description,
    excerpt: excerpt,
    priority: SesoriInboxPriority.normal,
  );

  Future<Todo> filed({SesoriToolCaller caller = _agent, String title = "Wake-up never fires"}) async {
    return switch (await file(caller: caller, title: title)) {
      IssueReportFiled(:final todo) => todo,
      IssueReportRefused(:final reason) => fail("Refused: $reason"),
    };
  }

  Future<IssueReportRefusal> refused({SesoriToolCaller caller = _agent, String title = "Wake-up never fires"}) async {
    return switch (await file(caller: caller, title: title)) {
      IssueReportFiled(:final todo) => fail("Filed ${todo.id}"),
      IssueReportRefused(:final reason) => reason,
    };
  }

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final imagesRoot = Directory.systemTemp.createTempSync("issue_report_test_");
    addTearDown(() => imagesRoot.deleteSync(recursive: true));
    now = DateTime.utc(2026, 12, 13, 9);
    final testClock = Clock(() => now);
    profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    notices = ScriptedSessionNotices()..agents = agents;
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
    await db.projectsDao.insertProjectIfMissing(
      projectId: "/Users/alexd/code/acme-billing",
      path: "/Users/alexd/code/acme-billing",
      hidden: false,
      displayName: null,
    );
    service = IssueReportService(
      agents: agents,
      todos: todos,
      projects: singlePluginProjectRepository(
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(),
        gitCliApi: FakeGitCliApi(remoteUrl: "git@github.com:acme-corp/billing-service.git"),
      ),
      host: _FakeHost(),
      plugins: _FakePlugins(),
      inbox: inbox,
    );

    final profile = await profiles.createProfile(
      name: "Work",
      orchestratorPluginId: "claude",
      orchestratorAccountId: null,
    );
    for (final (sessionId, role, name) in [
      ("orchestrator-a", SesoriAgentRole.orchestrator, "Sesori"),
      ("seo", SesoriAgentRole.agent, "SEO"),
      ("docs", SesoriAgentRole.agent, "Docs"),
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
      if (sessionId == "seo") seo = member;
    }
  });

  test("a session outside Sesori files nothing", () async {
    expect(await refused(caller: const SesoriToolCaller(sessionId: "outside")), const IssueReportNotSesori());
    expect(await todos.open(profileId: seo.profileId), isEmpty);
  });

  test("an agent's report is redacted before it is stored, with the versions in play", () async {
    final result = await file(
      title: "Crash in /Users/alexd/code/acme-billing/lib/main.dart",
      description: "alexd on alexd-mbp.local: push to git@github.com:acme-corp/billing-service.git failed",
      excerpt: "token=ghp_${"a1B2" * 9} for jane@example.com in /Users/alexd/.sesori/bridge.log",
    );
    final todo = switch (result) {
      IssueReportFiled(:final todo) => todo,
      IssueReportRefused(:final reason) => fail("Refused: $reason"),
    };

    final stored = await todos.find(id: todo.id);
    expect(stored?.title, "Crash in <project-1>/lib/main.dart");
    expect(stored?.details, "<user> on <host>: push to git@github.com:<repo-1>.git failed");
    expect(stored?.forAgentId, seo.id);
    expect(stored?.summary, isNull);
    final kind = stored?.kind;
    expect(kind, isA<TodoIssueReport>());
    if (kind is! TodoIssueReport) return;
    expect(kind.report.excerpt, isNot(contains("ghp_")));
    expect(kind.report.excerpt, isNot(contains("jane@example.com")));
    expect(kind.report.excerpt, contains("~/.sesori/bridge.log"));
    expect(
      kind.report.versions,
      const IssueReportVersions(
        bridgeVersion: bridgeVersion,
        harness: "claude",
        harnessVersion: "1.4.0",
        os: "macOS 15.2",
      ),
    );

    // The app reads it as a report To-do.
    final listed = (await inbox.inbox(profileId: seo.profileId, settledLimit: 0)).todos.single;
    expect(listed.kind, kind.report);
  });

  test("a waiting report counts as no To-do of the user's", () async {
    await filed();

    expect(await todos.countOpen(profileId: seo.profileId), 0);
    expect(await todos.countUnread(profileId: seo.profileId), 0);
    final listed = await inbox.inbox(profileId: seo.profileId, settledLimit: 0);
    expect(listed.todos, hasLength(1));
    expect(listed.unread, 0);
  });

  test("a snoozed report's reminder carries no report content either", () async {
    final todo = await filed();
    expect(
      await inbox.snooze(kind: SesoriInboxItemKind.todo, id: todo.id, until: DateTime.utc(2026, 12, 13, 8)),
      isTrue,
    );
    final reminders = <InboxItemPush>[];
    final reminded = inbox.remindedItems.listen(reminders.add);
    addTearDown(reminded.cancel);

    await inbox.resolveDueSnoozes();
    await pumpEventQueue();

    final reminder = reminders.single;
    expect(reminder.title, InboxService.issueReportPushTitle);
    final payload = const PushNotificationContentBuilder().inboxReminder(
      profileName: reminder.profileName,
      itemTitle: reminder.title,
    );
    for (final text in [payload.title, payload.body]) {
      expect(text, isNot(contains("Wake-up")));
    }
  });

  test("a hidden project is redacted too", () async {
    await db.projectsDao.insertProjectIfMissing(
      projectId: "/Users/alexd/work/secret-ledger",
      path: "/Users/alexd/work/secret-ledger",
      hidden: true,
      displayName: null,
    );
    final result = await file(
      title: "secret-ledger fails to open",
      description: "Opening /Users/alexd/work/secret-ledger/src/app.ts from ~/work/secret-ledger fails",
    );
    final todo = switch (result) {
      IssueReportFiled(:final todo) => todo,
      IssueReportRefused(:final reason) => fail("Refused: $reason"),
    };
    expect(todo.title, isNot(contains("secret-ledger")));
    expect(todo.details, isNot(contains("secret-ledger")));
    expect(todo.title, matches(RegExp(r"^<project-\d+> fails to open$")));
  });

  test("two filings at once with one title file one report", () async {
    final results = await Future.wait([file(title: "Same title"), file(title: "Same title")]);
    expect(results.whereType<IssueReportFiled>(), hasLength(1));
    expect(
      results.whereType<IssueReportRefused>().single.reason,
      isA<IssueReportDuplicate>().having((refusal) => refusal.discarded, "discarded", false),
    );
  });

  test("two filings at once past the waiting limit file one report", () async {
    await filed(title: "One");
    await filed(title: "Two");
    final results = await Future.wait([file(title: "Three"), file(title: "Four")]);
    expect(results.whereType<IssueReportFiled>(), hasLength(1));
    expect(results.whereType<IssueReportRefused>().single.reason, const IssueReportTooManyWaiting());
  });

  test("the user cannot send a report back to refine", () async {
    final todo = await filed();
    final response = await AskTodoHandler(inbox: inbox).routeForTest(
      makeRequest("POST", "/todo/ask", body: jsonEncode({"todoId": todo.id, "question": "Shorter?"})),
    );
    expect(response.status, 409);
    expect(response.body, contains("can't be sent back to refine"));
    expect((await todos.find(id: todo.id))?.question, isNull);
  });

  test("an urgent report's push carries no report content", () async {
    final pushes = <InboxItemPush>[];
    final counts = <InboxCounts>[];
    final subscriptions = [inbox.filedItems.listen(pushes.add), inbox.countChanges.listen(counts.add)];
    addTearDown(() => Future.wait([for (final subscription in subscriptions) subscription.cancel()]));

    final result = await service.file(
      caller: _agent,
      title: "Wake-up never fires",
      description: "Scheduled it for 9:00.",
      excerpt: "wakeup.ts:12 timer dropped",
      priority: SesoriInboxPriority.urgent,
    );
    expect(result, isA<IssueReportFiled>());
    await pumpEventQueue();

    final push = pushes.single;
    expect(push.title, InboxService.issueReportPushTitle);
    final payload = const PushNotificationContentBuilder().inboxItem(
      profileName: push.profileName,
      itemTitle: push.title,
      priority: push.priority,
    );
    for (final text in [payload.title, payload.body]) {
      for (final content in ["Wake-up", "never fires", "9:00", "wakeup.ts"]) {
        expect(text, isNot(contains(content)));
      }
    }
    // A report is no To-do of the user's, so the counts leave it out.
    expect(counts.last.todos, 0);
  });

  test("Sesori's own report is for no agent", () async {
    final todo = await filed(caller: _orchestrator);
    expect(todo.forAgentId, isNull);
  });

  test("at most 3 reports wait, and at most 5 are filed a day", () async {
    final first = await filed(title: "One");
    final second = await filed(title: "Two");
    await filed(title: "Three");
    expect(await refused(title: "Four"), const IssueReportTooManyWaiting());

    for (final todo in [first, second]) {
      await inbox.settleTodo(todoId: todo.id, outcome: const TodoOutcomeDone(note: null));
    }
    final fourth = await filed(title: "Four");
    await inbox.settleTodo(todoId: fourth.id, outcome: const TodoOutcomeDone(note: null));
    await filed(title: "Five");
    expect(await refused(title: "Six"), const IssueReportTooManyToday());

    now = now.add(const Duration(days: 1, minutes: 1));
    await filed(title: "Six");
  });

  test("a title matching a waiting report is refused with its id", () async {
    final waiting = await filed(title: "Wake-up never fires");
    expect(
      await refused(title: "  wake-up   NEVER fires "),
      isA<IssueReportDuplicate>()
          .having((refusal) => refusal.todoId, "todoId", waiting.id)
          .having((refusal) => refusal.discarded, "discarded", false),
    );
  });

  test("a title the user discarded is refused for 7 days", () async {
    final discarded = await filed();
    await inbox.settleTodo(
      todoId: discarded.id,
      outcome: const TodoOutcomeCantDo(note: "Not a bug"),
    );
    expect(
      await refused(),
      isA<IssueReportDuplicate>()
          .having((refusal) => refusal.todoId, "todoId", discarded.id)
          .having((refusal) => refusal.discarded, "discarded", true),
    );

    now = now.add(const Duration(days: 7, minutes: 1));
    await filed();
  });

  test("a text over its limit is refused", () async {
    final result = await file(description: "x" * (IssueReportService.maxDescriptionLength + 1));
    expect(
      result,
      isA<IssueReportRefused>().having(
        (refused) => refused.reason,
        "reason",
        const IssueReportTooLong(
          field: IssueReportField.description,
          maxLength: IssueReportService.maxDescriptionLength,
        ),
      ),
    );
  });

  test("update_todo cannot change a report", () async {
    final todo = await filed();
    await expectLater(
      inbox.updateTodo(
        caller: _orchestrator,
        todoId: todo.id,
        title: null,
        details: const TodoDetailsReplaced(details: "Something else"),
        summary: null,
        reply: null,
        questionRevision: null,
      ),
      throwsA(isA<InboxRefusedException>().having((e) => e.reason, "reason", InboxRefusal.issueReport)),
    );
  });

  test("update_todo's refusal on a report tells each caller how to replace it", () async {
    final todo = await filed();
    final group = InboxToolGroup(
      canPersistSecrets: false,
      inbox: inbox,
      reports: service,
      notifications: UnusedUserNotificationService(),
    );
    Future<String> refusal({required SesoriToolCaller caller}) async {
      final result = await group.call(
        tool: "update_todo",
        caller: caller,
        arguments: {"todo_id": todo.id, "details": "Something else"},
      );
      expect(result, isA<SesoriToolFailure>());
      return result.text;
    }

    expect(await refusal(caller: _agent), contains("withdraw it with withdraw_todo, then file a new one"));
    expect(await refusal(caller: _orchestrator), contains("withdraw it with withdraw_todo"));
    expect((await todos.find(id: todo.id))?.details, "Scheduled it for 9:00.");
  });

  group("withdraw_todo from an agent", () {
    Future<SesoriToolResult> withdraw({required SesoriToolCaller caller, required String todoId}) {
      return InboxToolGroup(
        canPersistSecrets: false,
        inbox: inbox,
        reports: service,
        notifications: UnusedUserNotificationService(),
      ).call(tool: "withdraw_todo", caller: caller, arguments: {"todo_id": todoId, "reason": "Fixed in #42"});
    }

    test("withdraws the agent's own waiting report", () async {
      final todo = await filed();

      final result = await withdraw(caller: _agent, todoId: todo.id);

      expect(result, isA<SesoriToolSuccess>());
      expect((await todos.find(id: todo.id))?.state, isA<TodoWithdrawn>());
    });

    test("refuses another agent's report", () async {
      final todo = await filed(caller: const SesoriToolCaller(sessionId: "docs"));

      final result = await withdraw(caller: _agent, todoId: todo.id);

      expect(result, isA<SesoriToolFailure>());
      expect(result.text, contains("ask Sesori"));
      expect((await todos.find(id: todo.id))?.state, isA<TodoOpen>());
    });

    test("refuses a To-do for the agent that is not a report", () async {
      final todo = await inbox.fileTodo(
        caller: _orchestrator,
        title: "Sign the release",
        details: "Open the store and sign.",
        summary: null,
        priority: SesoriInboxPriority.normal,
        forAgentId: seo.id,
        mcpServerKey: null,
      );

      final result = await withdraw(caller: _agent, todoId: todo.id);

      expect(result, isA<SesoriToolFailure>());
      expect(result.text, contains("ask Sesori"));
      expect((await todos.find(id: todo.id))?.state, isA<TodoOpen>());
    });

    test("refuses the agent's own report once it no longer waits", () async {
      final todo = await filed();
      await inbox.settleTodo(todoId: todo.id, outcome: const TodoOutcomeDone(note: null));

      final result = await withdraw(caller: _agent, todoId: todo.id);

      expect(result, isA<SesoriToolFailure>());
      expect(result.text, contains("no longer waits"));
    });

    test("refuses the agent's own report once the agent moved to another profile", () async {
      final todo = await filed();
      final other = await profiles.createProfile(
        name: "Home",
        orchestratorPluginId: "claude",
        orchestratorAccountId: null,
      );
      await agents.moveToProfile(agentId: seo.id, toProfileId: other.id);

      final result = await withdraw(caller: _agent, todoId: todo.id);

      expect(result, isA<SesoriToolFailure>());
      expect(result.text, contains("ask Sesori"));
      expect((await todos.find(id: todo.id))?.state, isA<TodoOpen>());
    });

    test("Sesori still withdraws an agent's report", () async {
      final todo = await filed();

      expect(await withdraw(caller: _orchestrator, todoId: todo.id), isA<SesoriToolSuccess>());
      expect((await todos.find(id: todo.id))?.state, isA<TodoWithdrawn>());
    });
  });

  group("outcome", () {
    Future<List<String>> toAgent() async => [
      for (final SesoriMessage message in await messages.unsent(
        agentSessionId: "seo",
        direction: SesoriMessageDirection.toAgent,
      ))
        message.text,
    ];

    test("a sent report tells its agent and Sesori it reached the Sesori team", () async {
      final todo = await filed();
      // Filing tells no one: the agent hears it from its call.
      expect(await toAgent(), isEmpty);

      await inbox.settleTodo(
        todoId: todo.id,
        outcome: const TodoOutcomeDone(note: "Sent to the Sesori team"),
      );
      await pumpEventQueue();

      expect(
        (await toAgent()).single,
        "The user sent your issue report “Wake-up never fires” (id: ${todo.id}) to the Sesori team. Nothing more to "
        "do about it.",
      );
      final notice = notices.sent.single.notice;
      expect(notice.summary, "You sent “Wake-up never fires” to the Sesori team.");
      expect(
        notice.guidance,
        contains(
          "Issue report “Wake-up never fires” (id: ${todo.id}), for “SEO” (agent id: ${seo.id}), already sent to it: "
          "the user sent it to the Sesori team.",
        ),
      );
    });

    test("a discarded report says nothing was sent", () async {
      final todo = await filed();
      await inbox.settleTodo(
        todoId: todo.id,
        outcome: const TodoOutcomeCantDo(note: "Expected"),
      );
      await pumpEventQueue();

      expect(
        (await toAgent()).single,
        "The user discarded your issue report “Wake-up never fires” (id: ${todo.id}); nothing was sent. Don't file "
        "it again.\nTheir note: “Expected”",
      );
      expect(notices.sent.single.notice.summary, "You discarded “Wake-up never fires”.");
    });

    test("a report settled with an ordinary To-do is told apart from it", () async {
      final report = await filed();
      final todo = await inbox.fileTodo(
        caller: _orchestrator,
        title: "Renew the domain",
        details: "Pay the invoice.",
        summary: null,
        priority: SesoriInboxPriority.normal,
        forAgentId: null,
        mcpServerKey: null,
      );
      final turnEnds = Completer<void>();
      notices.turnEnds = turnEnds.future;
      await inbox.settleTodo(todoId: report.id, outcome: const TodoOutcomeDone(note: null));
      await inbox.settleTodo(todoId: todo.id, outcome: const TodoOutcomeDone(note: null));
      turnEnds.complete();
      await pumpEventQueue();

      expect(
        notices.sent.single.notice.summary,
        "You did “Renew the domain”. You sent “Wake-up never fires” to the Sesori team.",
      );
    });
  });

  test("report_issue answers through the inbox tools", () async {
    final group = InboxToolGroup(
      canPersistSecrets: false,
      inbox: inbox,
      reports: service,
      notifications: UnusedUserNotificationService(),
    );
    Future<SesoriToolResult> call({required SesoriToolCaller caller}) => group.call(
      tool: "report_issue",
      caller: caller,
      arguments: {"title": "Wake-up never fires", "description": "Scheduled it for 9:00."},
    );

    final filedResult = await call(caller: _agent);
    expect(filedResult, isA<SesoriToolSuccess>(), reason: filedResult.text);
    expect(filedResult.text, contains("nothing is sent without their approval"));

    final outside = await call(caller: const SesoriToolCaller(sessionId: "outside"));
    expect(outside, isA<SesoriToolFailure>());
    expect(outside.text, contains("Settings → Report an issue"));

    final duplicate = await call(caller: _agent);
    expect(duplicate, isA<SesoriToolFailure>());
    expect(duplicate.text, contains("already waits for the user's review"));
  }, skip: !issueReportsEnabled);

  test("the inbox tools refuse report_issue until the server takes issue reports", () async {
    final group = InboxToolGroup(
      canPersistSecrets: false,
      inbox: inbox,
      reports: service,
      notifications: UnusedUserNotificationService(),
    );

    expect(group.tools.map((tool) => tool.name), isNot(contains("report_issue")));
    final result = await group.call(
      tool: "report_issue",
      caller: _agent,
      arguments: {"title": "Wake-up never fires", "description": "Scheduled it for 9:00."},
    );
    expect(result, isA<SesoriToolFailure>());
  }, skip: issueReportsEnabled);
}
