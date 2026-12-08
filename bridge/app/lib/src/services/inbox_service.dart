import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/models/question_page.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/todo.dart";
import "../repositories/question_page_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_profile_repository.dart";
import "../repositories/todo_repository.dart";
import "page_draft_composer.dart";
import "page_submission_validator.dart";

/// Why [InboxService] refused a call.
enum InboxRefusal() {
  /// The caller is neither an orchestrator nor an agent.
  notSesori,

  /// Only an orchestrator may do this.
  orchestratorOnly,

  /// The caller's profile has no agent of that id.
  unknownAgent,

  /// The caller's profile has no question page of that id.
  unknownPage,

  /// The user has opened the page, so it takes no more questions.
  pageOpened,
  pageAnswered,
  titleTooLong,
  detailsTooLong,
}

class const InboxRefusedException({required final InboxRefusal reason}) implements Exception {
  @override
  String toString() => "InboxRefusedException: ${reason.name}";
}

/// What filing or extending a question page did.
sealed class const InboxPageWriteResult();

final class const InboxPageWritten({required final QuestionPage page}) extends InboxPageWriteResult;

final class const InboxPageDraftRejected({required final PageDraftProblem problem}) extends InboxPageWriteResult;

/// How many items wait for the user in one profile.
final class const InboxCounts({
  required final String profileId,
  required final int questions,
  required final int todos,
});

/// An urgent item the user should hear about now.
final class const InboxUrgentPush({
  required final String profileName,
  required final String itemId,
  required final String title,
});

/// The question pages and To-dos each profile's orchestrator files for the
/// user. Neither blocks a session: the orchestrator stays promptable while
/// items wait, and answers come back later through the routes.
class InboxService({
  required final SesoriAgentRepository _agents,
  required final SesoriProfileRepository _profiles,
  required final QuestionPageRepository _pages,
  required final TodoRepository _todos,
  required final PageDraftComposer _composer,
  required final PageSubmissionValidator _validator,
}) {
  static const int maxTodoTitleLength = PageDraftComposer.maxTitleLength;
  static const int maxTodoDetailsLength = 16000;

  /// How many settled items of each kind [inbox] returns.
  static const int settledLimit = 50;

  final StreamController<InboxCounts> _countChanges = StreamController.broadcast();
  final StreamController<InboxUrgentPush> _urgentItems = StreamController.broadcast();

  /// The counts of a profile whenever an item is filed or settled.
  Stream<InboxCounts> get countChanges => _countChanges.stream;

  /// Every urgent item as it is filed.
  Stream<InboxUrgentPush> get urgentItems => _urgentItems.stream;

  /// Files a question page from the calling orchestrator.
  Future<InboxPageWriteResult> filePage({
    required SesoriToolCaller caller,
    required PageDraft draft,
    required SesoriInboxPriority priority,
    required String? forAgentId,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    await _requireAgent(orchestrator: orchestrator, agentId: forAgentId);
    final PageComposed composed;
    switch (await _composer.compose(sessionId: orchestrator.sessionId, draft: draft)) {
      case final PageDraftProblem problem:
        return InboxPageDraftRejected(problem: problem);
      case final PageComposed result:
        composed = result;
    }
    final QuestionPage page;
    try {
      page = await _pages.add(
        profileId: orchestrator.profileId,
        sessionId: orchestrator.sessionId,
        title: draft.title,
        intro: draft.intro,
        sections: composed.sections,
        priority: priority,
        forAgentId: forAgentId,
      );
    } on Object {
      await _composer.discard(composed: composed);
      rethrow;
    }
    Log.i("Sesori filed question page ${page.page.id}");
    await _announce(profileId: page.profileId, priority: priority, itemId: page.page.id, title: draft.title);
    return InboxPageWritten(page: page);
  }

  /// The calling orchestrator's waiting pages, oldest first.
  Future<List<QuestionPage>> pendingPages({required SesoriToolCaller caller}) async {
    final orchestrator = await _orchestrator(caller: caller);
    return await _pages.pending(profileId: orchestrator.profileId);
  }

  /// Adds [sections] to the calling orchestrator's page [pageId], refused
  /// once the user has opened or answered it.
  Future<InboxPageWriteResult> addToPage({
    required SesoriToolCaller caller,
    required String pageId,
    required List<PageSectionDraft> sections,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    final page = await _pages.find(id: pageId);
    if (page == null || page.profileId != orchestrator.profileId) {
      throw const InboxRefusedException(reason: InboxRefusal.unknownPage);
    }
    _requireOpenForQuestions(page: page);
    final PageComposed composed;
    switch (await _composer.composeMore(
      sessionId: page.page.sessionId,
      sections: sections,
      existing: page.page.sections,
    )) {
      case final PageDraftProblem problem:
        return InboxPageDraftRejected(problem: problem);
      case final PageComposed result:
        composed = result;
    }
    final QuestionPageExtension extension;
    try {
      extension = await _pages.addSections(id: pageId, sections: composed.sections);
    } on Object {
      await _composer.discard(composed: composed);
      rethrow;
    }
    final InboxRefusal refusal;
    switch (extension) {
      case QuestionPageExtension.added:
        final extended = await _pages.find(id: pageId);
        if (extended == null) throw const InboxRefusedException(reason: InboxRefusal.unknownPage);
        return InboxPageWritten(page: extended);
      case QuestionPageExtension.opened:
        refusal = InboxRefusal.pageOpened;
      case QuestionPageExtension.settled:
        refusal = InboxRefusal.pageAnswered;
      case QuestionPageExtension.missing:
        refusal = InboxRefusal.unknownPage;
    }
    // The user opened or answered the page while its images were copied.
    await _composer.discard(composed: composed);
    throw InboxRefusedException(reason: refusal);
  }

  /// Files a To-do from the calling orchestrator.
  Future<Todo> fileTodo({
    required SesoriToolCaller caller,
    required String title,
    required String details,
    required SesoriInboxPriority priority,
    required String? forAgentId,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    if (title.length > maxTodoTitleLength) throw const InboxRefusedException(reason: InboxRefusal.titleTooLong);
    if (details.length > maxTodoDetailsLength) {
      throw const InboxRefusedException(reason: InboxRefusal.detailsTooLong);
    }
    await _requireAgent(orchestrator: orchestrator, agentId: forAgentId);
    final todo = await _todos.add(
      profileId: orchestrator.profileId,
      title: title,
      details: details,
      priority: priority,
      forAgentId: forAgentId,
    );
    Log.i("Sesori filed To-do ${todo.id}");
    await _announce(profileId: todo.profileId, priority: priority, itemId: todo.id, title: title);
    return todo;
  }

  /// `GET /inbox`: [profileId]'s waiting items, then its recently settled
  /// ones.
  Future<SesoriInbox> inbox({required String profileId}) async {
    final (pending, answered, open, settled, members) = await (
      _pages.pending(profileId: profileId),
      _pages.settled(profileId: profileId, limit: settledLimit),
      _todos.open(profileId: profileId),
      _todos.settled(profileId: profileId, limit: settledLimit),
      _agents.membersOfProfile(profileId: profileId),
    ).wait;
    final names = {for (final member in members) member.id: member.name};
    SesoriInboxAgentTag? tag(String? agentId) => switch (agentId) {
      final id? => switch (names[id]) {
        final name? => SesoriInboxAgentTag(id: id, name: name),
        null => null,
      },
      null => null,
    };
    return SesoriInbox(
      pages: [
        for (final page in [...pending, ...answered])
          SesoriInboxPage(
            page: page.page,
            priority: page.priority,
            forAgent: tag(page.forAgentId),
            createdAt: page.createdAt.millisecondsSinceEpoch,
            openedAt: page.openedAt?.millisecondsSinceEpoch,
            state: switch (page.state) {
              QuestionPagePending() => const SesoriInboxPageState.pending(),
              QuestionPageAnswered(:final answers, :final settledAt) => SesoriInboxPageState.answered(
                answers: answers.answers,
                note: answers.note,
                settledAt: settledAt.millisecondsSinceEpoch,
              ),
            },
          ),
      ],
      todos: [
        for (final todo in [...open, ...settled])
          SesoriInboxTodo(
            id: todo.id,
            title: todo.title,
            details: todo.details,
            priority: todo.priority,
            forAgent: tag(todo.forAgentId),
            createdAt: todo.createdAt.millisecondsSinceEpoch,
            state: switch (todo.state) {
              TodoOpen() => const SesoriInboxTodoState.open(),
              TodoDone(:final note, :final settledAt) => SesoriInboxTodoState.done(
                note: note,
                settledAt: settledAt.millisecondsSinceEpoch,
              ),
              TodoCantDo(:final note, :final settledAt) => SesoriInboxTodoState.cantDo(
                note: note,
                settledAt: settledAt.millisecondsSinceEpoch,
              ),
            },
          ),
      ],
    );
  }

  /// The user opened page [pageId], so Sesori can no longer add questions.
  /// Returns whether the page exists.
  Future<bool> openPage({required String pageId}) async {
    if (await _pages.find(id: pageId) == null) return false;
    await _pages.markOpened(id: pageId);
    return true;
  }

  /// The user submitted page [pageId]. Unlike an agent's page, required
  /// questions may be left unanswered. Null when there is no such page.
  Future<PageSubmitResult?> submitPage({
    required String pageId,
    required List<PageAnswer> answers,
    required String? note,
  }) async {
    final page = await _pages.find(id: pageId);
    if (page == null) return null;
    if (page.state is QuestionPageAnswered) return const PageSubmitAlreadySettled();
    final invalid = _validator.invalidQuestionIds(
      page: page.page,
      answers: answers,
      required: RequiredAnswers.optional,
    );
    if (invalid.isNotEmpty) return PageSubmitInvalid(questionIds: invalid);
    final answered = await _pages.answer(id: pageId, answers: answers, note: note);
    if (answered == null) return const PageSubmitAlreadySettled();
    Log.i("Question page $pageId was answered");
    await _emitCounts(profileId: answered.profileId);
    return const PageSubmitAccepted();
  }

  /// The user did To-do [todoId], or can't. Null when there is no such
  /// To-do.
  Future<TodoSettleResult?> settleTodo({required String todoId, required TodoOutcome outcome}) async {
    if (await _todos.find(id: todoId) == null) return null;
    final settled = await _todos.settle(id: todoId, outcome: outcome);
    if (settled == null) return const TodoSettleAlreadySettled();
    Log.i("To-do $todoId was settled");
    await _emitCounts(profileId: settled.profileId);
    return const TodoSettleAccepted();
  }

  Future<void> dispose() async {
    await _countChanges.close();
    await _urgentItems.close();
  }

  Future<void> _announce({
    required String profileId,
    required SesoriInboxPriority priority,
    required String itemId,
    required String title,
  }) async {
    await _emitCounts(profileId: profileId);
    if (priority != SesoriInboxPriority.urgent) return;
    final profile = await _profiles.profileById(id: profileId);
    if (profile == null || _urgentItems.isClosed) return;
    _urgentItems.add(InboxUrgentPush(profileName: profile.name, itemId: itemId, title: title));
  }

  Future<void> _emitCounts({required String profileId}) async {
    final (questions, todos) = await (
      _pages.countPending(profileId: profileId),
      _todos.countOpen(profileId: profileId),
    ).wait;
    if (_countChanges.isClosed) return;
    _countChanges.add(InboxCounts(profileId: profileId, questions: questions, todos: todos));
  }

  Future<SesoriAgent> _orchestrator({required SesoriToolCaller caller}) async {
    final member =
        await _agents.agentForSession(sessionId: caller.sessionId) ??
        (throw const InboxRefusedException(reason: InboxRefusal.notSesori));
    if (member.role != SesoriAgentRole.orchestrator) {
      throw const InboxRefusedException(reason: InboxRefusal.orchestratorOnly);
    }
    return member;
  }

  Future<void> _requireAgent({required SesoriAgent orchestrator, required String? agentId}) async {
    if (agentId == null) return;
    final agent = await _agents.agentById(agentId: agentId);
    if (agent == null || agent.profileId != orchestrator.profileId || agent.role != SesoriAgentRole.agent) {
      throw const InboxRefusedException(reason: InboxRefusal.unknownAgent);
    }
  }

  static void _requireOpenForQuestions({required QuestionPage page}) {
    if (page.state is QuestionPageAnswered) throw const InboxRefusedException(reason: InboxRefusal.pageAnswered);
    if (page.openedAt != null) throw const InboxRefusedException(reason: InboxRefusal.pageOpened);
  }
}
