import "dart:async";
import "dart:io";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/agent_pages_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/page_draft_service.dart";
import "package:sesori_bridge/src/services/page_submission_validator.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

import "../../helpers/agent_page_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

const _orchestrator = SesoriToolCaller(sessionId: "orchestrator-a");

PageQuestionDraft _question({required String id, required bool isRequired}) => PageQuestionDraft(
  id: id,
  title: "Question $id",
  body: null,
  images: const [],
  kind: const PageTextDraft(),
  isRequired: isRequired,
);

PageSectionDraft _section({required List<PageQuestionDraft> questions}) =>
    PageSectionDraft(heading: null, body: null, images: const [], questions: questions);

PageAnswer _answer({required String questionId}) => PageAnswer(
  questionId: questionId,
  value: const PageAnswerValue.text(text: "yes"),
  note: null,
);

void main() {
  late AppDatabase db;
  late InboxService service;
  late SesoriAgent seo;
  late SesoriAgent otherAgent;
  late List<InboxCounts> counts;
  late List<InboxUrgentPush> pushes;

  Future<void> addSession({required String sessionId}) => insertTestSession(
    db: db,
    sessionId: sessionId,
    backendSessionId: "backend-$sessionId",
    pluginId: "fake",
    projectId: "/scratch",
    isDedicated: false,
    createdAt: 1,
    worktreePath: null,
    baseBranch: null,
    baseCommit: null,
    agent: null,
    agentModel: null,
  );

  Future<String> filePage({
    required List<PageQuestionDraft> questions,
    SesoriInboxPriority priority = SesoriInboxPriority.normal,
    String? forAgentId,
  }) async {
    final result = await service.filePage(
      caller: _orchestrator,
      draft: PageDraft(
        title: "Launch",
        intro: null,
        sections: [_section(questions: questions)],
      ),
      priority: priority,
      forAgentId: forAgentId,
    );
    return switch (result) {
      InboxPageWritten(:final page) => page.page.id,
      InboxPageDraftRejected(:final problem) => fail("Rejected: $problem"),
    };
  }

  Future<InboxPageWriteResult> addQuestion({required String pageId, required String questionId}) {
    return service.addToPage(
      caller: _orchestrator,
      pageId: pageId,
      sections: [
        _section(questions: [_question(id: questionId, isRequired: false)]),
      ],
    );
  }

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final imagesRoot = Directory.systemTemp.createTempSync("inbox_images_test_");
    addTearDown(() => imagesRoot.deleteSync(recursive: true));
    var now = DateTime.utc(2026, 12, 8, 9);
    final ticking = Clock(() => now = now.add(const Duration(seconds: 1)));
    final profiles = await loadTestSesoriProfiles(database: db);
    final agents = await loadTestSesoriAgents(database: db);
    service = InboxService(
      agents: agents,
      profiles: profiles,
      pages: QuestionPageRepository(
        dao: SesoriQuestionPageDao(database: db),
        clock: ticking,
      ),
      todos: TodoRepository(
        dao: SesoriTodoDao(database: db),
        clock: ticking,
      ),
      pageDrafts: buildTestPageDraftService(imagesRoot: imagesRoot.path),
      validator: const PageSubmissionValidator(),
    );
    addTearDown(service.dispose);
    counts = [];
    pushes = [];
    final subscriptions = [service.countChanges.listen(counts.add), service.urgentItems.listen(pushes.add)];
    addTearDown(() => Future.wait([for (final subscription in subscriptions) subscription.cancel()]));

    for (final (name, sessionId, agentName, agentSessionId) in [
      ("Work", "orchestrator-a", "SEO", "seo"),
      ("Home", "orchestrator-b", "Billing", "billing"),
    ]) {
      final profile = await profiles.createProfile(name: name, orchestratorPluginId: "fake");
      await addSession(sessionId: sessionId);
      await agents.addAgent(
        profileId: profile.id,
        role: SesoriAgentRole.orchestrator,
        name: "Sesori",
        label: null,
        sessionId: sessionId,
        pluginId: "fake",
      );
      await addSession(sessionId: agentSessionId);
      final agent = await agents.addAgent(
        profileId: profile.id,
        role: SesoriAgentRole.agent,
        name: agentName,
        label: null,
        sessionId: agentSessionId,
        pluginId: "fake",
      );
      if (name == "Work") {
        seo = agent;
      } else {
        otherAgent = agent;
      }
    }
  });

  test("only an orchestrator files, and only for an agent of its own profile", () async {
    const draft = PageDraft(title: "Launch", intro: null, sections: []);
    await expectLater(
      service.filePage(
        caller: const SesoriToolCaller(sessionId: "seo"),
        draft: draft,
        priority: SesoriInboxPriority.normal,
        forAgentId: null,
      ),
      throwsA(isA<InboxRefusedException>().having((e) => e.reason, "reason", InboxRefusal.orchestratorOnly)),
    );
    await expectLater(
      service.fileTodo(
        caller: _orchestrator,
        title: "Sign",
        details: "",
        priority: SesoriInboxPriority.normal,
        forAgentId: otherAgent.id,
      ),
      throwsA(isA<InboxRefusedException>().having((e) => e.reason, "reason", InboxRefusal.unknownAgent)),
    );
  });

  test("a filed page leaves the orchestrator promptable and shows in its profile's inbox", () async {
    final pageId = await filePage(
      questions: [_question(id: "q1", isRequired: true)],
      forAgentId: seo.id,
    );

    // Agent pages mark their session as awaiting the user; inbox pages never do.
    expect(await AgentPagesDao(database: db).pendingRootSessionIds(), isEmpty);
    final inbox = await service.inbox(profileId: seo.profileId);
    expect(inbox.pages.single.page.id, pageId);
    expect(inbox.pages.single.forAgent, SesoriInboxAgentTag(id: seo.id, name: "SEO"));
    expect(inbox.pages.single.state, const SesoriInboxPageState.pending());
    expect((await service.inbox(profileId: otherAgent.profileId)).pages, isEmpty);
    await pumpEventQueue();
    expect(counts.last, isA<InboxCounts>().having((c) => c.questions, "questions", 1));
  });

  test("questions can be added until the user opens the page", () async {
    final pageId = await filePage(questions: [_question(id: "q1", isRequired: true)]);

    final added = await addQuestion(pageId: pageId, questionId: "q2");
    expect(
      [
        for (final section in (added as InboxPageWritten).page.page.sections)
          for (final question in section.questions) question.id,
      ],
      ["q1", "q2"],
    );
    expect(await addQuestion(pageId: pageId, questionId: "q1"), isA<InboxPageDraftRejected>());

    expect(await service.openPage(pageId: pageId), isTrue);
    await expectLater(
      addQuestion(pageId: pageId, questionId: "q3"),
      throwsA(isA<InboxRefusedException>().having((e) => e.reason, "reason", InboxRefusal.pageOpened)),
    );
    expect(await service.openPage(pageId: "question-page-missing"), isFalse);
  });

  test("a page can be submitted with required questions unanswered, once", () async {
    final pageId = await filePage(
      questions: [
        _question(id: "q1", isRequired: true),
        _question(id: "q2", isRequired: true),
      ],
    );

    expect(
      await service.submitPage(
        pageId: pageId,
        answers: [_answer(questionId: "nope")],
        note: null,
      ),
      const PageSubmitResult.invalid(questionIds: ["nope"]),
    );
    expect(
      await service.submitPage(
        pageId: pageId,
        answers: [_answer(questionId: "q1")],
        note: "later",
      ),
      const PageSubmitResult.accepted(),
    );
    expect(
      await service.submitPage(pageId: pageId, answers: const [], note: null),
      const PageSubmitResult.alreadySettled(),
    );
    expect(await service.submitPage(pageId: "question-page-missing", answers: const [], note: null), isNull);
    await expectLater(
      addQuestion(pageId: pageId, questionId: "q3"),
      throwsA(isA<InboxRefusedException>().having((e) => e.reason, "reason", InboxRefusal.pageAnswered)),
    );

    final page = (await service.inbox(profileId: seo.profileId)).pages.single;
    expect(page.state, isA<SesoriInboxPageAnswered>().having((s) => s.note, "note", "later"));
    await pumpEventQueue();
    expect(counts.last, isA<InboxCounts>().having((c) => c.questions, "questions", 0));
  });

  test("To-dos settle as done or can't do, once", () async {
    Future<String> fileTodo(String title) async {
      final todo = await service.fileTodo(
        caller: _orchestrator,
        title: title,
        details: "Details",
        priority: SesoriInboxPriority.high,
        forAgentId: null,
      );
      return todo.id;
    }

    final done = await fileTodo("Sign the contract");
    final cantDo = await fileTodo("Call the bank");
    await pumpEventQueue();
    expect(counts.last, isA<InboxCounts>().having((c) => c.todos, "todos", 2));

    expect(
      await service.settleTodo(todoId: done, outcome: const TodoOutcomeDone(note: null)),
      const TodoSettleResult.accepted(),
    );
    expect(
      await service.settleTodo(
        todoId: cantDo,
        outcome: const TodoOutcomeCantDo(note: "Closed today"),
      ),
      const TodoSettleResult.accepted(),
    );
    expect(
      await service.settleTodo(todoId: done, outcome: const TodoOutcomeDone(note: null)),
      const TodoSettleResult.alreadySettled(),
    );
    expect(await service.settleTodo(todoId: "todo-missing", outcome: const TodoOutcomeDone(note: null)), isNull);

    final todos = (await service.inbox(profileId: seo.profileId)).todos;
    expect(todos.map((todo) => todo.state.runtimeType), [SesoriInboxTodoCantDo, SesoriInboxTodoDone]);
    await pumpEventQueue();
    expect(counts.last, isA<InboxCounts>().having((c) => c.todos, "todos", 0));
  });

  test("only urgent items push, naming their profile", () async {
    await filePage(questions: const [], priority: SesoriInboxPriority.high);
    final urgentPage = await filePage(questions: const [], priority: SesoriInboxPriority.urgent);
    final urgentTodo = await service.fileTodo(
      caller: _orchestrator,
      title: "Renew the domain",
      details: "",
      priority: SesoriInboxPriority.urgent,
      forAgentId: null,
    );
    await pumpEventQueue();

    expect(pushes.map((push) => (push.profileName, push.itemId, push.title)), [
      ("Work", urgentPage, "Launch"),
      ("Work", urgentTodo.id, "Renew the domain"),
    ]);
  });
}
