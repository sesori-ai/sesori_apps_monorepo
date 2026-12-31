import "dart:async";

import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/inbox_relay_repository.dart";
import "../repositories/mappers/inbox_mapper.dart";
import "../repositories/mcp_repository.dart";
import "../repositories/models/approval_answer.dart";
import "../repositories/models/inbox_settled_cursor.dart";
import "../repositories/models/question_page.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/todo.dart";
import "../repositories/models/work_item.dart";
import "../repositories/persistent_secret_repository.dart"
    show SecretNotKeptException, SecretStoreRefusedException, SecretTooLongException;
import "../repositories/question_page_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_profile_repository.dart";
import "../repositories/todo_repository.dart";
import "inbox_answer_notice_builder.dart";
import "page_draft_service.dart";
import "page_submission_validator.dart";
import "secret_service.dart";
import "sesori_message_service.dart";
import "session_notice_service.dart";
import "work_list_service.dart";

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

  /// The page is no longer waiting: answered, rejected or withdrawn.
  pageSettled,

  /// The page changed while the added questions were checked against it.
  pageChanged,

  /// A replacement asks a question again that the user already answered on
  /// that page.
  questionAnswered,

  /// The line on what changed on a page is too long.
  whatChangedTooLong,

  /// A page was filed, or replaced, without a single question.
  noQuestions,
  titleTooLong,
  detailsTooLong,
  reasonTooLong,

  /// The user's note on a page they rejected or sent back, or on a To-do they
  /// marked done or rejected, is too long.
  noteTooLong,

  /// The caller's profile has no To-do of that id.
  unknownTodo,

  /// The To-do is no longer open: done, rejected or withdrawn.
  todoSettled,

  /// An agent tried to change a page or To-do that is not filed for it, or
  /// that its owner does not have to settle.
  notHandedToAgent,

  /// A reply was given, but no question about the To-do is open: the user
  /// asked none, or it is already answered.
  noTodoQuestion,

  /// The update does not name the To-do's open question: the user asked a
  /// newer one, or it names none while one is open.
  todoQuestionChanged,

  /// The update names a question, but none about the To-do is open.
  todoQuestionNotOpen,

  /// The update appends and names the question already answered, likely a
  /// retry of the answer.
  todoQuestionAnswered,
  summaryTooLong,
  replyTooLong,

  /// The user's refine message is too long.
  questionTooLong,

  /// The bridge filed the page to ask for the user's approval, so only the
  /// user settles it.
  bridgePage,

  /// The To-do is an issue report, which only the user edits, so no edit
  /// skips its redaction.
  issueReport,

  /// An agent tried to change its own issue report, which only the user
  /// edits; the agent can still withdraw it while it waits.
  agentIssueReport,

  /// An agent tried to withdraw a To-do that is not its own issue report;
  /// only Sesori withdraws those.
  notOwnIssueReport,

  /// The To-do asks the user to approve something the bridge would do, so
  /// only the bridge files, settles or withdraws it, and only its own
  /// approval route answers it.
  approval,
}

class const InboxRefusedException({required final InboxRefusal reason}) implements Exception {
  @override
  String toString() => "InboxRefusedException: ${reason.name}";
}

/// The user's outcome on a page or To-do has not reached [name] yet, so
/// giving the item back now would delete what the user sent unseen.
class const InboxOutcomeNotToldException({required final String name, required final bool isCaller})
    implements Exception {
  @override
  String toString() => "InboxOutcomeNotToldException";
}

/// What filing or extending a question page did.
sealed class const InboxPageWriteResult();

final class const InboxPageWritten({required final QuestionPage page}) extends InboxPageWriteResult;

final class const InboxPageDraftRejected({required final PageDraftProblem problem}) extends InboxPageWriteResult;

/// The user decided a page the bridge filed: its [action] is to run on
/// [QuestionPageActionOption.approve] and to drop otherwise.
final class const InboxActionDecision({
  required final QuestionPage page,
  required final QuestionPageAction action,
  required final QuestionPageActionOption decision,
});

/// How many items wait for the user in one profile, and how many of those
/// are [unread] and not snoozed.
final class const InboxCounts({
  required final String profileId,
  required final int questions,
  required final int todos,
  required final int unread,
});

/// The approval To-do [todoId], which asked for [approval], closed with
/// [answer].
final class const InboxApprovalAnswered({
  required final String todoId,
  required final SesoriInboxApproval approval,
  required final ApprovalAnswer answer,
});

/// An item a delivery tells the session [sessionId] about: an answered page or
/// settled To-do, a page the user sent back when [pending], which may settle
/// before that is told, or with [questionRevision] that refine request on a
/// To-do.
typedef _ToldItem = ({String sessionId, String itemId, bool pending, int? questionRevision});

/// A page the user acted on, the work item about it on its owner's list, if
/// any, and the members whose lists that changed.
typedef _HandedOverPage = ({QuestionPage page, WorkItem? workItem, List<SesoriAgent> toTell});

/// An item to push: newly filed, or back from a snooze.
final class const InboxItemPush({
  required final String profileId,
  required final String profileName,
  required final SesoriInboxItemKind kind,
  required final String itemId,

  /// When this announcement was made, or null for the item's filing.
  required final DateTime? announcedAt,
  required final String title,
  required final SesoriInboxPriority priority,
});

/// An item the user dealt with, or that no longer needs them, and when it was
/// last announced again: null when only its filing was.
final class const InboxItemHandled({
  required final String itemId,
  required final DateTime? announcedAt,
});

/// The question pages and To-dos each profile's orchestrator files for the
/// user. Neither blocks a session: the orchestrator stays promptable while
/// items wait, and answers come back later through the routes.
///
/// Each answer and To-do outcome then goes to the profile's orchestrator, in
/// one notice with everything it has not heard yet, stamped only after the
/// send. Delivery is at least once: a dropped send stays unstamped for the
/// next answer or [resumePending].
///
/// The bridge files pages of its own too, each asking the user to approve
/// one [QuestionPageAction]. Sesori cannot change them, and how they settle
/// goes to [actionDecisions] instead of Sesori's answer notice: whoever runs
/// the action tells Sesori, once it claims the decision with
/// [claimDecision].
class InboxService({
  required final SesoriAgentRepository _agents,
  required final SesoriProfileRepository _profiles,
  required final QuestionPageRepository _pages,
  required final TodoRepository _todos,
  required final PageDraftService _pageDrafts,
  required final PageSubmissionValidator _validator,
  required final SessionNoticeService _notices,
  required final InboxAnswerNoticeBuilder _answerNotices,
  required final WorkListService _work,
  required final SesoriMessageService _messages,
  required final InboxRelayRepository _relays,
  required final SecretService _secrets,
  required final McpRepository _mcp,
}) {
  /// The answers and refine requests a delivery built its notice of and has
  /// not finished sending, each with the session told. Another delivery there
  /// leaves them to it; a newer request on the same To-do is its own.
  final Set<_ToldItem> _telling = {};

  /// Why the last try of each setup request declined since this start failed,
  /// for the notice that tells it.
  final Map<String, AddedMcpServerProblem> _failedSetups = {};

  static const _approvalPriority = SesoriInboxPriority.high;

  /// What an app that predates approval To-dos is told when it tries to
  /// settle or refine one.
  static const String approvalNeedsAppMessage = "Update the Sesori app to approve or deny this.";

  static const int maxTodoTitleLength = PageDraftService.maxTitleLength;

  /// The push for an issue report, in place of its draft title.
  static const String issueReportPushTitle = "An agent bug report for Sesori is ready to review";
  static const int maxTodoDetailsLength = 16000;
  static const int maxWithdrawReasonLength = PageDraftService.maxTitleLength;

  /// The longest note the user can send with a page they reject or send back.
  static const int maxRejectNoteLength = 4000;
  static const int maxWhatChangedLength = 500;
  static const int maxTodoSummaryLength = PageDraftService.maxTitleLength;
  static const int maxTodoReplyLength = 500;
  static const int maxTodoQuestionLength = 4000;

  /// The longest note the user can send with a To-do's outcome, done or
  /// rejected, once trimmed; the same as a refine message.
  static const int maxTodoNoteLength = maxTodoQuestionLength;

  /// How many settled items of each kind [inbox] returns when the request
  /// names no limit, and the most a request may ask for.
  static const int maxSettledLimit = 50;

  /// The note an MCP sign-in To-do settles with once the sign-in succeeds.
  static const String mcpSignedInNote = "Signed in from the app.";

  /// How long filing an MCP sign-in To-do waits for the harness's server list
  /// to name the server; past it, the To-do shows the server's key.
  static const Duration mcpServerNameTimeout = Duration(seconds: 5);

  /// What the work item about a page or To-do completes with when a change
  /// gives that back to the user.
  static const String givenBackNote = "Changed it and gave it back to the user.";

  /// The id of an action page's one question.
  static const String actionQuestionId = "decision";

  final StreamController<InboxCounts> _countChanges = StreamController.broadcast();
  final StreamController<InboxItemPush> _filedItems = StreamController.broadcast();
  final StreamController<InboxItemPush> _remindedItems = StreamController.broadcast();
  final StreamController<InboxItemHandled> _handledItems = StreamController.broadcast();
  final StreamController<InboxActionDecision> _actionDecisions = StreamController.broadcast();
  final StreamController<InboxApprovalAnswered> _approvalAnswers = StreamController.broadcast();

  /// The counts of a profile whenever an item is filed, settled, changed,
  /// read, marked unread, snoozed or back from a snooze, and whenever the
  /// owner of the user's answer settles it, which changes no count but has
  /// open inboxes reload.
  Stream<InboxCounts> get countChanges => Rx.merge([
    _countChanges.stream,
    _work.inboxSettlements.asyncMap((profileId) => _counts(profileId: profileId)).whereType<InboxCounts>(),
  ]);

  /// Every item as it is filed, at any priority.
  Stream<InboxItemPush> get filedItems => _filedItems.stream;

  /// Every item once, as its snooze ends: the reminder the user asked for.
  Stream<InboxItemPush> get remindedItems => _remindedItems.stream;

  /// Every item that stops asking for the user: settled, withdrawn, sent back
  /// or snoozed. Reading one is not enough.
  Stream<InboxItemHandled> get handledItems => _handledItems.stream;

  /// Every decided action page as the user settles it, and at
  /// [resumePending] each one decided before a restart that was never
  /// claimed.
  Stream<InboxActionDecision> get actionDecisions => _actionDecisions.stream;

  /// Every approval To-do as the user approves or denies it.
  Stream<InboxApprovalAnswered> get approvalAnswers => _approvalAnswers.stream;

  /// Files a question page from the calling orchestrator.
  Future<InboxPageWriteResult> filePage({
    required SesoriToolCaller caller,
    required PageDraft draft,
    required SesoriInboxPriority priority,
    required String? forAgentId,
    required SesoriOpeningPage? opening,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    await _requireAgent(orchestrator: orchestrator, agentId: forAgentId);
    _requireQuestions(draft: draft);
    final PageComposed composed;
    switch (await _pageDrafts.compose(sessionId: orchestrator.sessionId, draft: draft)) {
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
        action: null,
        opening: opening,
      );
    } on Object {
      await _pageDrafts.discard(composed: composed);
      rethrow;
    }
    Log.i("Sesori filed question page ${page.page.id}");
    await _announce(
      profileId: page.profileId,
      priority: priority,
      kind: SesoriInboxItemKind.page,
      itemId: page.page.id,
      announcedAt: page.announcedAt,
      title: draft.title,
    );
    await _tellFiled(
      id: page.page.id,
      profileId: page.profileId,
      forAgentId: forAgentId,
      text: _answerNotices.pageFiled(page: page),
    );
    return InboxPageWritten(page: page);
  }

  /// Files a page of the bridge's own in [profileId]'s inbox, as from its
  /// orchestrator's session [sessionId] and for the agent [forAgentId]: one
  /// required [question], answered Approve or Reject, on whether to run
  /// [action].
  Future<QuestionPage> fileActionPage({
    required String profileId,
    required String sessionId,
    required String forAgentId,
    required String title,
    required String intro,
    required String question,
    required QuestionPageAction action,
  }) async {
    final page = await _pages.add(
      profileId: profileId,
      sessionId: sessionId,
      title: title,
      intro: intro,
      sections: [
        PageSection(
          heading: null,
          body: null,
          images: const [],
          questions: [
            PageQuestion(
              id: actionQuestionId,
              title: question,
              body: null,
              images: const [],
              kind: PageQuestionKind.single(
                options: [
                  for (final option in QuestionPageActionOption.values)
                    PageOption(
                      id: option.name,
                      label: option.label,
                      description: null,
                      image: null,
                      recommended: false,
                    ),
                ],
              ),
              isRequired: true,
            ),
          ],
        ),
      ],
      priority: SesoriInboxPriority.normal,
      forAgentId: forAgentId,
      action: action,
      opening: null,
    );
    Log.i("The bridge filed question page ${page.page.id} for ${action.runtimeType}");
    await _announce(
      profileId: profileId,
      priority: SesoriInboxPriority.normal,
      kind: SesoriInboxItemKind.page,
      itemId: page.page.id,
      announcedAt: page.announcedAt,
      title: title,
    );
    return page;
  }

  /// Records that the decided action page [pageId] is being acted on, so
  /// Sesori hears of it once: false when it was claimed before.
  Future<bool> claimDecision({required String pageId}) async =>
      await _pages.markNotified(ids: [pageId], pending: false) == 1;

  /// The calling orchestrator's waiting pages that mention [query], or all of
  /// them when it is null, oldest first.
  Future<List<QuestionPage>> pendingPages({required SesoriToolCaller caller, required String? query}) async {
    final orchestrator = await _orchestrator(caller: caller);
    return await _pages.pending(profileId: orchestrator.profileId, query: query);
  }

  /// The calling orchestrator's [limit] most recently settled pages that
  /// mention [query], or of all of them when it is null, with how many there
  /// are in all.
  Future<QuestionPageMatches> settledPages({
    required SesoriToolCaller caller,
    required String? query,
    required int limit,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    return await _pages.settledMatching(profileId: orchestrator.profileId, query: query, limit: limit);
  }

  /// Adds [sections] to the calling orchestrator's page [pageId], refused
  /// once the user has opened or answered it.
  Future<InboxPageWriteResult> addToPage({
    required SesoriToolCaller caller,
    required String pageId,
    required List<PageSectionDraft> sections,
  }) async {
    final page = await _ownPendingPage(caller: caller, pageId: pageId);
    if (page.openedAt != null) throw const InboxRefusedException(reason: InboxRefusal.pageOpened);
    final PageComposed composed;
    switch (await _pageDrafts.composeMore(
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
      // Appends only to the revision [composed] was checked against, so its
      // ids stay unique even when the page changed meanwhile.
      extension = await _pages.addSections(id: pageId, revision: page.revision, sections: composed.sections);
    } on Object {
      await _pageDrafts.discard(composed: composed);
      rethrow;
    }
    final InboxRefusal refusal;
    switch (extension) {
      case QuestionPageExtension.added:
        final extended = await _pages.find(id: pageId);
        if (extended == null) throw const InboxRefusedException(reason: InboxRefusal.unknownPage);
        // The added questions make the page unread again.
        await _emitCounts(profileId: extended.profileId);
        return InboxPageWritten(page: extended);
      case QuestionPageExtension.opened:
        refusal = InboxRefusal.pageOpened;
      case QuestionPageExtension.settled:
        refusal = InboxRefusal.pageSettled;
      case QuestionPageExtension.missing:
        refusal = InboxRefusal.unknownPage;
      case QuestionPageExtension.changed:
        refusal = InboxRefusal.pageChanged;
    }
    // The page changed, was opened or settled while its images were copied.
    await _pageDrafts.discard(composed: composed);
    throw InboxRefusedException(reason: refusal);
  }

  /// Replaces the content of the page [pageId] with [draft], even once the user
  /// opened it, and marks it updated, with [whatChanged] for the user to read.
  /// The user's app keeps its draft answers to the questions whose ids survive.
  /// A page handed to its owner goes back to the user, which completes the work
  /// item about it and is announced like a new page; what they answered stays
  /// on it, and [draft] can't ask that again under the same id. Sesori changes
  /// its profile's waiting and handed-over pages; an agent only one filed for
  /// it, while handed over.
  Future<InboxPageWriteResult> updatePage({
    required SesoriToolCaller caller,
    required String pageId,
    required PageDraft draft,
    required String? whatChanged,
  }) async {
    if (whatChanged != null && whatChanged.length > maxWhatChangedLength) {
      throw const InboxRefusedException(reason: InboxRefusal.whatChangedTooLong);
    }
    final editor = await _caller(caller: caller);
    final page = await _pages.find(id: pageId);
    _requireChangeable(
      editor: editor,
      profileId: page?.profileId,
      forAgentId: page?.forAgentId,
      handedOver: page?.handedOverAt != null,
      unknown: InboxRefusal.unknownPage,
    );
    if (page == null) throw const InboxRefusedException(reason: InboxRefusal.unknownPage);
    if (page.action != null) throw const InboxRefusedException(reason: InboxRefusal.bridgePage);
    if (page.state is! QuestionPagePending && page.handedOverAt == null) {
      throw const InboxRefusedException(reason: InboxRefusal.pageSettled);
    }
    _requireQuestions(draft: draft);
    final PageComposed composed;
    switch (await _pageDrafts.compose(sessionId: page.page.sessionId, draft: draft)) {
      case final PageDraftProblem problem:
        return InboxPageDraftRejected(problem: problem);
      case final PageComposed result:
        composed = result;
    }
    final QuestionPageReplacement? replacement;
    final List<SesoriAgent> toTell;
    try {
      (replacement, toTell) = await _agents.transaction(
        action: () async {
          final current = await _pages.find(id: pageId);
          if (current != null && current.handedOverAt != null) {
            final untold = await _pages.unnotified(profileId: current.profileId);
            await _requireTold(
              editor: editor,
              id: pageId,
              profileId: current.profileId,
              forAgentId: current.forAgentId,
              sesoriTold: untold.every((page) => page.page.id != pageId),
            );
          }
          final answeredIds = {
            for (final part in current?.allSentParts ?? const <SesoriInboxSentPart>[]) part.question.id,
          };
          if (composed.sections.any((section) => section.questions.any((asked) => answeredIds.contains(asked.id)))) {
            throw const InboxRefusedException(reason: InboxRefusal.questionAnswered);
          }
          final replacement = await _pages.replace(
            id: pageId,
            title: draft.title,
            intro: draft.intro,
            sections: composed.sections,
            whatChanged: whatChanged,
            onlyHandedOver: editor.role == SesoriAgentRole.agent,
          );
          return (
            replacement,
            replacement != null && replacement.givenBack
                ? await _work.completeInboxItem(inboxItemId: pageId, note: givenBackNote, editor: editor)
                : const <SesoriAgent>[],
          );
        },
      );
    } on Object {
      await _pageDrafts.discard(composed: composed);
      rethrow;
    }
    if (replacement == null) {
      // The page settled, or went back to the user, while its images were
      // copied; the stored page keeps its own images.
      await _pageDrafts.discard(composed: composed);
      throw InboxRefusedException(
        reason: switch (editor.role) {
          SesoriAgentRole.orchestrator => InboxRefusal.pageSettled,
          SesoriAgentRole.agent => InboxRefusal.notHandedToAgent,
        },
      );
    }
    final (page: updated, :replaced, :givenBack) = replacement;
    // The new content has its own copies; the content it replaced, read in
    // the same transaction, leaves its copies unused.
    await _pageDrafts.discardStored(sections: replaced);
    Log.i("${editor.name} updated question page $pageId${givenBack ? ", which is the user's again" : ""}");
    _work.tell(members: toTell);
    await _changed(
      givenBack: givenBack,
      profileId: updated.profileId,
      priority: updated.priority,
      kind: SesoriInboxItemKind.page,
      itemId: pageId,
      announcedAt: updated.announcedAt,
      title: updated.page.title,
    );
    return InboxPageWritten(page: updated);
  }

  /// Withdraws the calling orchestrator's page [pageId] for [reason], before
  /// the user settles it, with the work items still waiting on it, since a
  /// withdrawal ends no wait. One the user answered in part ends as answered
  /// instead, which ends them. Refused once the page settled.
  Future<({QuestionPage page, List<WorkWaiter> waiters})> withdrawPage({
    required SesoriToolCaller caller,
    required String pageId,
    required String reason,
  }) async {
    if (reason.length > maxWithdrawReasonLength) throw const InboxRefusedException(reason: InboxRefusal.reasonTooLong);
    final editor = await _caller(caller: caller);
    final (withdrawn, toTell) = await _agents.transaction(
      action: () async {
        await _ownPendingPage(caller: caller, pageId: pageId);
        return (
          await _pages.withdraw(id: pageId, reason: reason) ??
              (throw const InboxRefusedException(reason: InboxRefusal.pageSettled)),
          await _work.completeInboxItem(inboxItemId: pageId, note: reason, editor: editor),
        );
      },
    );
    Log.i("Sesori withdrew question page $pageId");
    _handled(itemId: pageId, announcedAt: withdrawn.announcedAt);
    _work.tell(members: toTell);
    await _emitCounts(profileId: withdrawn.profileId);
    await _resolvePageLinks(page: withdrawn);
    return (
      page: withdrawn,
      waiters: await _work.waitersOf(
        profileId: withdrawn.profileId,
        target: WorkLinkTarget.questionPage(pageId: pageId),
      ),
    );
  }

  /// Files a To-do from the calling orchestrator.
  Future<Todo> fileTodo({
    required SesoriToolCaller caller,
    required String title,
    required String details,
    required String? summary,
    required SesoriInboxPriority priority,
    required String? forAgentId,
    required String? mcpServerKey,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    if (title.length > maxTodoTitleLength) throw const InboxRefusedException(reason: InboxRefusal.titleTooLong);
    _requireDetailsLength(details: details);
    _requireSummaryLength(summary: summary);
    await _requireAgent(orchestrator: orchestrator, agentId: forAgentId);
    final todo = await _todos.add(
      id: null,
      profileId: orchestrator.profileId,
      title: title,
      details: details,
      summary: summary,
      priority: priority,
      forAgentId: forAgentId,
      kind: switch (mcpServerKey) {
        final serverKey? => TodoMcpSignIn(
          serverKey: serverKey,
          serverName: await _mcpServerName(orchestrator: orchestrator, forAgentId: forAgentId, serverKey: serverKey),
        ),
        null => const TodoOrdinary(),
      },
    );
    Log.i("Sesori filed To-do ${todo.id}");
    await _announce(
      profileId: todo.profileId,
      priority: priority,
      kind: SesoriInboxItemKind.todo,
      itemId: todo.id,
      announcedAt: todo.announcedAt,
      title: title,
    );
    await _tellFiled(
      id: todo.id,
      profileId: todo.profileId,
      forAgentId: forAgentId,
      text: _answerNotices.todoFiled(todo: todo),
    );
    return todo;
  }

  /// Files [report], which [reporter] drafted, as a To-do in its profile for
  /// the user to review and send or discard, titled [title] with
  /// [description] as its details. Its outcome reaches [reporter] and Sesori
  /// like any To-do's. Nobody is told it was filed: the reporter hears that
  /// from its own call. Its caller checks and redacts it first.
  Future<Todo> fileIssueReport({
    required SesoriAgent reporter,
    required String title,
    required String description,
    required SesoriInboxPriority priority,
    required SesoriInboxIssueReport report,
  }) async {
    final todo = await _todos.add(
      id: null,
      profileId: reporter.profileId,
      title: title,
      details: description,
      summary: null,
      priority: priority,
      forAgentId: switch (reporter.role) {
        SesoriAgentRole.agent => reporter.id,
        // Sesori hears the outcome in its answers notice.
        SesoriAgentRole.orchestrator => null,
      },
      kind: TodoIssueReport(report: report),
    );
    Log.i("${reporter.name} filed issue report To-do ${todo.id}");
    // The push passes the auth server before the user approved anything, so
    // it carries no report content.
    await _announce(
      profileId: todo.profileId,
      priority: priority,
      kind: SesoriInboxItemKind.todo,
      itemId: todo.id,
      announcedAt: todo.announcedAt,
      title: issueReportPushTitle,
    );
    return todo;
  }

  /// Files an alert the bridge itself raises, such as a disk about to fill,
  /// as an urgent ordinary To-do for Sesori in [profileId]: [title] with
  /// [details]. Not a notification To-do, so it stays out of notify_user's
  /// urgent cap. It sends no inbox push, since the caller pushes the alert
  /// under [todoId], which the To-do keeps so that handling it takes the push back.
  Future<Todo> fileBridgeAlertTodo({
    required String todoId,
    required String profileId,
    required String title,
    required String details,
  }) async {
    final todo = await _todos.add(
      id: todoId,
      profileId: profileId,
      title: title,
      details: details,
      summary: null,
      priority: SesoriInboxPriority.urgent,
      forAgentId: null,
      kind: const TodoOrdinary(),
    );
    Log.i("The bridge filed alert To-do ${todo.id}");
    await _emitCounts(profileId: todo.profileId);
    return todo;
  }

  /// Files an ordinary To-do the bridge itself asks of the user for the agents
  /// of [profileId]: [title] with [details].
  Future<Todo> fileBridgeRequestTodo({
    required String profileId,
    required String title,
    required String details,
  }) async {
    final todo = await _todos.add(
      id: null,
      profileId: profileId,
      title: title,
      details: details,
      summary: null,
      priority: SesoriInboxPriority.high,
      forAgentId: null,
      kind: const TodoOrdinary(),
    );
    Log.i("The bridge filed To-do ${todo.id}");
    await _announce(
      profileId: profileId,
      priority: todo.priority,
      kind: SesoriInboxItemKind.todo,
      itemId: todo.id,
      announcedAt: todo.announcedAt,
      title: title,
    );
    return todo;
  }

  /// Withdraws the To-do [todoId] of [fileBridgeRequestTodo] for [reason].
  /// Does nothing once it settled.
  Future<void> withdrawBridgeRequestTodo({required String todoId, required String reason}) async {
    final (withdrawn, toTell) = await _agents.transaction(
      action: () async => (
        await _todos.withdraw(id: todoId, reason: reason),
        // The user may have sent it back to refine.
        await _work.completeInboxItem(inboxItemId: todoId, note: reason, editor: null),
      ),
    );
    if (withdrawn == null) return;
    Log.i("The bridge withdrew To-do $todoId");
    _handled(itemId: todoId, announcedAt: withdrawn.announcedAt);
    _work.tell(members: toTell);
    await _emitCounts(profileId: withdrawn.profileId);
  }

  /// Settles the To-do [todoId], which asked for a sign-in, as done, now that
  /// the user signed in. Does nothing once it settled.
  Future<void> settleSignedIn({required String todoId}) => _settleTodo(
    todoId: todoId,
    outcome: const TodoOutcomeDone(note: mcpSignedInNote),
    byUser: false,
  );

  /// Files the notification [sender] sent the user's phone as a To-do in its
  /// profile, so a dismissed push is not lost: [title] with [body] as its
  /// details and [reason] kept for the app to show. Urgent ones are urgent
  /// To-dos, requested ones high. It sends no inbox push, since the
  /// notification is the push, and nobody is told it was filed or settled.
  Future<Todo> fileNotificationTodo({
    required SesoriAgent sender,
    required SesoriNotificationKind kind,
    required String title,
    required String body,
    required String reason,
  }) async {
    final todo = await _todos.add(
      id: null,
      profileId: sender.profileId,
      title: title,
      details: body,
      summary: null,
      priority: switch (kind) {
        SesoriNotificationKind.urgent => SesoriInboxPriority.urgent,
        SesoriNotificationKind.requested || SesoriNotificationKind.unknown => SesoriInboxPriority.high,
      },
      forAgentId: switch (sender.role) {
        SesoriAgentRole.agent => sender.id,
        SesoriAgentRole.orchestrator => null,
      },
      kind: TodoNotification(
        notification: SesoriInboxTodoNotification(kind: kind, reason: reason),
      ),
    );
    Log.i("${sender.name} filed notification To-do ${todo.id}");
    await _emitCounts(profileId: todo.profileId);
    return todo;
  }

  /// Files [approval], something the bridge does only once the user
  /// approves it, as a high-priority To-do in [asker]'s profile, titled
  /// [title] with [details] describing it for apps that don't know the
  /// action. Nobody is told it was filed or settled: the outcome goes to the
  /// asking session. Wait for its answer, then [announceApproval] it.
  Future<Todo> fileApproval({
    required SesoriAgent asker,
    required String title,
    required String details,
    required SesoriInboxApproval approval,
  }) async {
    final todo = await _todos.add(
      id: null,
      profileId: asker.profileId,
      title: title,
      details: details,
      summary: null,
      priority: _approvalPriority,
      forAgentId: switch (asker.role) {
        SesoriAgentRole.agent => asker.id,
        SesoriAgentRole.orchestrator => null,
      },
      kind: TodoApproval(approval: approval),
    );
    Log.i("${asker.name} filed approval To-do ${todo.id}");
    return todo;
  }

  /// Tells the user's devices of the approval To-do [todo] that was just
  /// filed. Never throws: the user still finds the To-do in the inbox.
  Future<void> announceApproval({required Todo todo}) async {
    try {
      await _announce(
        profileId: todo.profileId,
        priority: todo.priority,
        kind: SesoriInboxItemKind.todo,
        itemId: todo.id,
        announcedAt: todo.announcedAt,
        title: await _pushTitleOf(todo: todo),
      );
    } on Object catch (error, stackTrace) {
      Log.w("Announcing approval To-do ${todo.id} failed", error, stackTrace);
    }
  }

  /// The user's [answer] to the approval To-do [todoId]; the first one
  /// wins, and goes out on [approvalAnswers]. Null when there is no such
  /// approval.
  Future<TodoSettleResult?> answerApproval({
    required String todoId,
    required ApprovalAnswer answer,
  }) async {
    final todo = await _todos.find(id: todoId);
    if (todo?.kind case TodoApproval(:final approval)) {
      final settled = await _todos.settleApproval(id: todoId, answer: answer);
      if (settled == null) return const TodoSettleAlreadySettled();
      Log.i("Approval To-do $todoId was answered: ${answer.runtimeType}");
      _handled(itemId: todoId, announcedAt: settled.announcedAt);
      if (!_approvalAnswers.isClosed) {
        _approvalAnswers.add(InboxApprovalAnswered(todoId: todoId, approval: approval, answer: answer));
      }
      await _emitCounts(profileId: settled.profileId);
      await _resolveTodoLinks(todo: settled);
      return const TodoSettleAccepted();
    }
    return null;
  }

  /// The approval To-do [todoId]; null when there is no such one.
  Future<Todo?> approval({required String todoId}) async {
    final todo = await _todos.find(id: todoId);
    return todo?.kind is TodoApproval ? todo : null;
  }

  /// Files Sesori's request [setup] to set up an MCP server, as [fileApproval]
  /// does, in place of those for the same server name still open in
  /// [orchestrator]'s profile, which it withdraws for [replacedReason] and
  /// returns the ids of.
  Future<({Todo todo, List<String> replacedIds})> fileSetup({
    required SesoriAgent orchestrator,
    required String title,
    required String details,
    required SesoriApprovalMcpServerSetup setup,
    required String replacedReason,
  }) async {
    final (:filed, :replaced) = await _todos.addSetup(
      profileId: orchestrator.profileId,
      title: title,
      details: details,
      priority: _approvalPriority,
      setup: setup,
      reason: replacedReason,
    );
    Log.i("${orchestrator.name} filed setup request ${filed.id}");
    for (final todo in replaced) {
      await _approvalWithdrawn(todo: todo);
    }
    return (todo: filed, replacedIds: [for (final todo in replaced) todo.id]);
  }

  /// Settles the open MCP server setup To-do [todoId] as declined with [note],
  /// which its profile's orchestrator then hears with the other inbox answers.
  /// [failedTry] is why its last try failed before, if it did. False when it
  /// settled before.
  Future<bool> declineSetup({
    required String todoId,
    required String note,
    required AddedMcpServerProblem? failedTry,
  }) async {
    final declined = await _todos.settle(
      id: todoId,
      outcome: TodoOutcomeCantDo(note: note),
    );
    if (declined == null) return false;
    if (failedTry != null) _failedSetups[todoId] = failedTry;
    await _setupSettled(todo: declined);
    return true;
  }

  /// Tells everyone concerned that the MCP server setup To-do [todoId] was
  /// settled as allowed when its server was stored.
  Future<void> setupAllowed({required String todoId}) async {
    if (await _todos.find(id: todoId) case final todo?) await _setupSettled(todo: todo);
  }

  Future<void> _setupSettled({required Todo todo}) async {
    Log.i("Setup request ${todo.id} was answered");
    _handled(itemId: todo.id, announcedAt: todo.announcedAt);
    await _emitCounts(profileId: todo.profileId);
    await _resolveTodoLinks(todo: todo);
    unawaited(deliverAnswers(profileId: todo.profileId));
  }

  /// Withdraws the open approval To-do [todoId] for [reason], when what it
  /// asks about is gone. Does nothing once it settled. Returns whether it
  /// withdrew it: the database's guarded write decides between a withdrawal
  /// and the user's answer, so false means the answer won.
  Future<bool> withdrawApproval({required String todoId, required String reason}) async {
    final withdrawn = await _todos.withdraw(id: todoId, reason: reason);
    if (withdrawn == null) return false;
    await _approvalWithdrawn(todo: withdrawn);
    return true;
  }

  Future<void> _approvalWithdrawn({required Todo todo}) async {
    Log.i("Withdrew approval To-do ${todo.id}");
    _handled(itemId: todo.id, announcedAt: todo.announcedAt);
    await _emitCounts(profileId: todo.profileId);
  }

  /// Every open approval To-do, in every profile.
  Future<List<Todo>> openApprovals() => _todos.openApprovals();

  /// The calling orchestrator's open To-dos, oldest first.
  Future<List<Todo>> openTodos({required SesoriToolCaller caller}) async {
    final orchestrator = await _orchestrator(caller: caller);
    return await _todos.open(profileId: orchestrator.profileId);
  }

  /// Changes the To-do [todoId] in place: its
  /// [title] and [summary] when given, its details by [details], and answers the user's
  /// open question, which it must name by [questionRevision], with a short
  /// [reply] when given. The user sees it marked updated; no earlier version
  /// is kept. A To-do handed to its owner goes back to the user, which
  /// completes the work item about it and is announced like a new To-do.
  /// Sesori changes its profile's open and handed-over To-dos; an agent only
  /// one filed for it, while handed over. Refused for an issue report, which
  /// only the user edits; an agent trying to change its own report hears how
  /// to replace it.
  Future<Todo> updateTodo({
    required SesoriToolCaller caller,
    required String todoId,
    required String? title,
    required TodoDetailsChange? details,
    required String? summary,
    required String? reply,
    required int? questionRevision,
  }) async {
    final editor = await _caller(caller: caller);
    final todo = await _todos.find(id: todoId);
    if (todo != null &&
        editor.role == SesoriAgentRole.agent &&
        todo.profileId == editor.profileId &&
        todo.forAgentId == editor.id &&
        todo.kind is TodoIssueReport) {
      throw const InboxRefusedException(reason: InboxRefusal.agentIssueReport);
    }
    _requireChangeable(
      editor: editor,
      profileId: todo?.profileId,
      forAgentId: todo?.forAgentId,
      handedOver: todo?.handedOverAt != null,
      unknown: InboxRefusal.unknownTodo,
    );
    if (todo == null) throw const InboxRefusedException(reason: InboxRefusal.unknownTodo);
    if (todo.state is! TodoOpen && todo.handedOverAt == null) {
      throw const InboxRefusedException(reason: InboxRefusal.todoSettled);
    }
    if (todo.kind is TodoApproval) throw const InboxRefusedException(reason: InboxRefusal.approval);
    if (todo.kind is TodoIssueReport) throw const InboxRefusedException(reason: InboxRefusal.issueReport);
    if (title != null && title.length > maxTodoTitleLength) {
      throw const InboxRefusedException(reason: InboxRefusal.titleTooLong);
    }
    _requireSummaryLength(summary: summary);
    if (reply != null && reply.length > maxTodoReplyLength) {
      throw const InboxRefusedException(reason: InboxRefusal.replyTooLong);
    }
    final (result, toTell) = await _agents.transaction(
      action: () async {
        final current = await _todos.find(id: todoId);
        if (current != null && current.handedOverAt != null) {
          final untold = [
            ...await _todos.unnotified(profileId: current.profileId),
            ...await _todos.unnotifiedQuestions(profileId: current.profileId),
          ];
          await _requireTold(
            editor: editor,
            id: todoId,
            profileId: current.profileId,
            forAgentId: current.forAgentId,
            sesoriTold: untold.every((todo) => todo.id != todoId),
          );
        }
        final result = await _todos.update(
          id: todoId,
          title: title,
          details: details,
          summary: summary,
          reply: reply,
          questionRevision: questionRevision,
          maxDetailsLength: maxTodoDetailsLength,
          onlyHandedOver: editor.role == SesoriAgentRole.agent,
        );
        return (
          result,
          switch (result) {
            TodoUpdated(givenBack: true) => await _work.completeInboxItem(
              inboxItemId: todoId,
              note: givenBackNote,
              editor: editor,
            ),
            TodoUpdated() || TodoUpdateRefused() => const <SesoriAgent>[],
          },
        );
      },
    );
    final (updated, givenBack) = switch (result) {
      TodoUpdated(:final todo, :final givenBack) => (todo, givenBack),
      TodoUpdateRefused(:final reason) => throw InboxRefusedException(
        reason: switch (reason) {
          TodoUpdateRefusal.notOpen => switch (editor.role) {
            SesoriAgentRole.orchestrator => InboxRefusal.todoSettled,
            SesoriAgentRole.agent => InboxRefusal.notHandedToAgent,
          },
          TodoUpdateRefusal.detailsTooLong => InboxRefusal.detailsTooLong,
          TodoUpdateRefusal.noOpenQuestion => InboxRefusal.noTodoQuestion,
          TodoUpdateRefusal.questionChanged => InboxRefusal.todoQuestionChanged,
          TodoUpdateRefusal.questionNotOpen => InboxRefusal.todoQuestionNotOpen,
          TodoUpdateRefusal.questionAnswered => InboxRefusal.todoQuestionAnswered,
        },
      ),
    };
    Log.i("${editor.name} updated To-do $todoId${givenBack ? ", which is the user's again" : ""}");
    _work.tell(members: toTell);
    await _changed(
      givenBack: givenBack,
      profileId: updated.profileId,
      priority: updated.priority,
      kind: SesoriInboxItemKind.todo,
      itemId: todoId,
      announcedAt: updated.announcedAt,
      title: updated.title,
    );
    return updated;
  }

  /// Withdraws the open To-do [todoId] for [reason], before the user settles
  /// it, with the work items still waiting on it, since a withdrawal ends no
  /// wait. Sesori withdraws any of its profile's To-dos; an agent only an
  /// issue report it filed itself. Refused once the To-do settled.
  Future<({Todo todo, List<WorkWaiter> waiters})> withdrawTodo({
    required SesoriToolCaller caller,
    required String todoId,
    required String reason,
  }) async {
    if (reason.length > maxWithdrawReasonLength) throw const InboxRefusedException(reason: InboxRefusal.reasonTooLong);
    final member = await _caller(caller: caller);
    switch (member.role) {
      case SesoriAgentRole.orchestrator:
        await _ownOpenTodo(caller: caller, todoId: todoId);
      case SesoriAgentRole.agent:
        final todo = await _todos.find(id: todoId);
        // An agent keeps its id when it moves profiles, so the report must
        // also be in the agent's current profile.
        if (todo == null ||
            todo.profileId != member.profileId ||
            todo.forAgentId != member.id ||
            todo.kind is! TodoIssueReport) {
          throw const InboxRefusedException(reason: InboxRefusal.notOwnIssueReport);
        }
        if (todo.state is! TodoOpen) throw const InboxRefusedException(reason: InboxRefusal.todoSettled);
    }
    final (withdrawn, toTell) = await _agents.transaction(
      action: () async => (
        await _todos.withdraw(id: todoId, reason: reason) ??
            (throw const InboxRefusedException(reason: InboxRefusal.todoSettled)),
        // The user may have sent it back to refine.
        await _work.completeInboxItem(inboxItemId: todoId, note: reason, editor: member),
      ),
    );
    Log.i("${member.name} withdrew To-do $todoId");
    _handled(itemId: todoId, announcedAt: withdrawn.announcedAt);
    _work.tell(members: toTell);
    await _emitCounts(profileId: withdrawn.profileId);
    return (
      todo: withdrawn,
      waiters: await _work.waitersOf(
        profileId: withdrawn.profileId,
        target: WorkLinkTarget.todo(todoId: todoId),
      ),
    );
  }

  /// `GET /inbox`: [profileId]'s waiting items, then its [settledLimit] most
  /// recently settled ones of each kind, and all it handed over.
  // COMPATIBILITY 2026-12-28 (v2.0.2): the waiting pages and To-dos include
  // those the user sent back, which an app without `handedOverPages` and
  // `handedOverTodos` shows as waiting pages and refining To-dos; later apps
  // take them out by id. Retire once every supported app reads both.
  Future<SesoriInbox> inbox({required String profileId, required int settledLimit}) async {
    final (pending, answered, open, settled, pageCount, todoCount, members, unreadPages, unreadTodos) = await (
      _pages.pending(profileId: profileId, query: null),
      _pages.settled(profileId: profileId, before: null, limit: settledLimit),
      _todos.open(profileId: profileId),
      _todos.settled(profileId: profileId, before: null, limit: settledLimit),
      _pages.countSettled(profileId: profileId),
      _todos.countSettled(profileId: profileId),
      _agents.membersOfProfile(profileId: profileId),
      _pages.countUnread(profileId: profileId),
      _todos.countUnread(profileId: profileId),
    ).wait;
    final (handedOverPages, handedOverTodos) = await (
      _pages.handedOver(profileId: profileId),
      _todos.handedOver(profileId: profileId),
    ).wait;
    SesoriInboxPage inboxPage({required QuestionPage page}) => page.toInboxPage(
      forAgent: _agentTag(members: members, agentId: page.forAgentId),
    );
    return SesoriInbox(
      pages: [
        for (final page in [...pending, ...answered.items]) inboxPage(page: page),
      ],
      todos: [
        for (final todo in [...open, ...settled.items]) _inboxTodo(todo: todo, members: members),
      ],
      settledPageCount: pageCount,
      settledTodoCount: todoCount,
      olderPages: answered.older?.encode(),
      olderTodos: settled.older?.encode(),
      unread: unreadPages + unreadTodos,
      handedOverPages: [for (final page in handedOverPages) inboxPage(page: page)],
      handedOverTodos: [for (final todo in handedOverTodos) _inboxTodo(todo: todo, members: members)],
    );
  }

  /// `GET /inbox/pages/settled`: [profileId]'s [limit] settled pages older
  /// than [before], newest first.
  Future<SesoriInboxSettledPages> olderSettledPages({
    required String profileId,
    required InboxSettledCursor before,
    required int limit,
  }) async {
    final (slice, members) = await (
      _pages.settled(profileId: profileId, before: before, limit: limit),
      _agents.membersOfProfile(profileId: profileId),
    ).wait;
    return SesoriInboxSettledPages(
      pages: [
        for (final page in slice.items)
          page.toInboxPage(
            forAgent: _agentTag(members: members, agentId: page.forAgentId),
          ),
      ],
      older: slice.older?.encode(),
    );
  }

  /// `GET /inbox/todos/settled`: [profileId]'s [limit] settled To-dos older
  /// than [before], newest first.
  Future<SesoriInboxSettledTodos> olderSettledTodos({
    required String profileId,
    required InboxSettledCursor before,
    required int limit,
  }) async {
    final (slice, members) = await (
      _todos.settled(profileId: profileId, before: before, limit: limit),
      _agents.membersOfProfile(profileId: profileId),
    ).wait;
    return SesoriInboxSettledTodos(
      todos: [for (final todo in slice.items) _inboxTodo(todo: todo, members: members)],
      older: slice.older?.encode(),
    );
  }

  /// [agentId]'s display tag; null for no agent, or one no longer among the
  /// profile's [members].
  static SesoriInboxAgentTag? _agentTag({required List<SesoriAgent> members, required String? agentId}) =>
      switch (_member(members: members, agentId: agentId)) {
        final agent? => SesoriInboxAgentTag(id: agent.id, name: agent.name),
        null => null,
      };

  static SesoriAgent? _member({required List<SesoriAgent> members, required String? agentId}) =>
      agentId == null ? null : members.where((member) => member.id == agentId).firstOrNull;

  /// [todo] as the app lists it, among its profile's [members].
  static SesoriInboxTodo _inboxTodo({required Todo todo, required List<SesoriAgent> members}) => todo.toInboxTodo(
    forAgent: _agentTag(members: members, agentId: todo.forAgentId),
    mcpSession: _mcpSession(todo: todo, members: members),
  );

  /// The agent whose session an MCP sign-in To-do signs in from: its agent,
  /// or Sesori when it is for none. Null once its agent is gone.
  static SesoriAgent? _mcpSession({required Todo todo, required List<SesoriAgent> members}) =>
      switch (todo.forAgentId) {
        final agentId? => _member(members: members, agentId: agentId),
        null => members.where((member) => member.role == SesoriAgentRole.orchestrator).firstOrNull,
      };

  /// The user opened page [pageId], so Sesori can no longer add questions.
  /// Returns whether the page exists.
  Future<bool> openPage({required String pageId}) async {
    if (await _pages.find(id: pageId) == null) return false;
    await _pages.markOpened(id: pageId);
    final read = await _pages.setRead(id: pageId, read: true);
    if (read != null) await _emitCounts(profileId: read.profileId);
    return true;
  }

  /// The user read the [kind] item [id], or marked it unread when [read] is
  /// false. False when there is no such item.
  Future<bool> setRead({required SesoriInboxItemKind kind, required String id, required bool read}) async {
    final profileId = switch (kind) {
      SesoriInboxItemKind.page => (await _pages.setRead(id: id, read: read))?.profileId,
      SesoriInboxItemKind.todo => (await _todos.setRead(id: id, read: read))?.profileId,
      SesoriInboxItemKind.unknown => null,
    };
    if (profileId == null) return false;
    await _emitCounts(profileId: profileId);
    return true;
  }

  /// The user snoozed the [kind] item [id] until [until], when it comes back
  /// unread (see [resolveDueSnoozes]). False when there is no such item.
  Future<bool> snooze({required SesoriInboxItemKind kind, required String id, required DateTime until}) async {
    final snoozed = switch (kind) {
      SesoriInboxItemKind.page => switch (await _pages.snooze(id: id, until: until)) {
        QuestionPage(:final profileId, :final announcedAt) => (profileId: profileId, announcedAt: announcedAt),
        null => null,
      },
      SesoriInboxItemKind.todo => switch (await _todos.snooze(id: id, until: until)) {
        Todo(:final profileId, :final announcedAt) => (profileId: profileId, announcedAt: announcedAt),
        null => null,
      },
      SesoriInboxItemKind.unknown => null,
    };
    if (snoozed == null) return false;
    _handled(itemId: id, announcedAt: snoozed.announcedAt);
    await _emitCounts(profileId: snoozed.profileId);
    return true;
  }

  /// Ends every snooze whose time came: waiting items come back unread, each
  /// touched profile's counts go out, and each item is reminded once. A
  /// woken item's snooze is cleared in the same write, so a later pass never
  /// reminds it again. An item settled during its snooze only loses it.
  Future<void> resolveDueSnoozes() async {
    final (pages, todos) = await (_pages.wakeSnoozed(), _todos.wakeSnoozed()).wait;
    final woken = [
      for (final page in pages)
        (
          profileId: page.profileId,
          kind: SesoriInboxItemKind.page,
          itemId: page.page.id,
          announcedAt: page.announcedAt,
          title: page.page.title,
          priority: page.priority,
        ),
      for (final todo in todos)
        (
          profileId: todo.profileId,
          kind: SesoriInboxItemKind.todo,
          itemId: todo.id,
          announcedAt: todo.announcedAt,
          title: await _pushTitleOf(todo: todo),
          priority: todo.priority,
        ),
    ];
    if (woken.isEmpty) return;
    Log.i("${woken.length} snoozed inbox items came back");
    for (final profileId in {for (final item in woken) item.profileId}) {
      await _emitCounts(profileId: profileId);
      final profile = await _profiles.profileById(id: profileId);
      if (profile == null || _remindedItems.isClosed) continue;
      for (final item in woken.where((item) => item.profileId == profileId)) {
        _remindedItems.add(
          InboxItemPush(
            profileId: profileId,
            profileName: profile.name,
            kind: item.kind,
            itemId: item.itemId,
            announcedAt: item.announcedAt,
            title: item.title,
            priority: item.priority,
          ),
        );
      }
    }
  }

  /// What a push of [todo] shows, which passes the auth server unencrypted:
  /// its title, but for an approval only who asks and for what kind of thing,
  /// and for an issue report the generic [issueReportPushTitle].
  Future<String> _pushTitleOf({required Todo todo}) async => switch (todo.kind) {
    TodoApproval(:final approval) => _approvalPushTitle(
      approval: approval,
      askerName: await _askerName(todo: todo),
    ),
    TodoIssueReport() => issueReportPushTitle,
    TodoOrdinary() || TodoMcpSignIn() || TodoNotification() => todo.title,
  };

  static String _approvalPushTitle({required SesoriInboxApproval approval, required String askerName}) =>
      switch (approval) {
        SesoriApprovalSecretRun() => "$askerName wants to use a saved secret",
        SesoriApprovalSecretSave() => "$askerName wants to save a command's output as a secret",
        SesoriApprovalMcpServerSetup() => "$askerName wants to set up an MCP server",
        SesoriApprovalReplyTokenCommand() => "$askerName wants to change how it replies on pull requests",
        SesoriApprovalUnknown() => "$askerName needs your approval",
      };

  /// The agent [todo] is for, or its profile's orchestrator.
  Future<String> _askerName({required Todo todo}) async {
    final asker = switch (todo.forAgentId) {
      final agentId? => await _agents.agentById(agentId: agentId),
      null => await _agents.orchestratorOf(profileId: todo.profileId),
    };
    return asker?.name ?? "An agent";
  }

  /// The user submitted page [pageId] as they saw it at [revision]. Unlike an
  /// agent's page, required questions may be left unanswered. A page Sesori
  /// updated or added to since is refused as changed, so answers never apply
  /// to content the user did not see. Null when there is no such page.
  Future<PageSubmitResult?> submitPage({
    required String pageId,
    required int revision,
    required List<PageAnswer> answers,
    required String? note,
  }) async {
    final page = await _pages.find(id: pageId);
    if (page == null) return null;
    return await _sendPage(
      page: page,
      revision: revision,
      answers: answers,
      store: ({required kept}) => _pages.answer(id: pageId, revision: revision, answers: kept, note: note),
    );
  }

  /// The user sent page [pageId], as they saw it at [revision], back without
  /// ending it: to refine, with no [answers], or with some of its answers.
  /// [note] is their message about the page, at most [maxRejectNoteLength]
  /// characters once trimmed; a blank one counts as none. Its owner has to
  /// change it, which gives it back, or close it; nothing waiting on it is
  /// released before that. Refused for a page that is back with its owner
  /// already, and for one the bridge acts on. Null when there is no such page.
  Future<PageSubmitResult?> returnPage({
    required String pageId,
    required int revision,
    required List<PageAnswer> answers,
    required String? note,
  }) async {
    final checkedNote = _checkedPageNote(note: note);
    final page = await _pages.find(id: pageId);
    if (page == null) return null;
    if (page.action != null) return const PageSubmitDecisionOnly();
    if (_handedBack(page: page)) return const PageSubmitWithSesori();
    return await _sendPage(
      page: page,
      revision: revision,
      answers: answers,
      store: ({required kept}) => _pages.storeSent(id: pageId, revision: revision, answers: kept, note: checkedNote),
    );
  }

  /// Whether the user sent [page] back and its owner has not changed or closed
  /// it yet.
  static bool _handedBack({required QuestionPage page}) =>
      page.state is QuestionPagePending && page.handedOverAt != null;

  /// Checks [answers] against [page], still waiting at [revision], moves its
  /// secrets to the store and has [store] keep the rest, then hands the page
  /// to its owner and tells who has to hear of it.
  Future<PageSubmitResult> _sendPage({
    required QuestionPage page,
    required int revision,
    required List<PageAnswer> answers,
    required Future<QuestionPage?> Function({required List<PageAnswer> kept}) store,
  }) async {
    final pageId = page.page.id;
    if (page.state is! QuestionPagePending) return const PageSubmitAlreadySettled();
    if (page.revision != revision) return const PageSubmitChanged();
    final invalid = _validator.invalidQuestionIds(
      page: page.page,
      answers: answers,
      // An action runs only on a picked option.
      required: page.action == null ? RequiredAnswers.optional : RequiredAnswers.enforcedWithValue,
    );
    if (invalid.isNotEmpty) return PageSubmitInvalid(questionIds: invalid);
    // Secrets leave the answers before they are stored or told: only
    // Sesori and the agent the page was filed for learn their ids.
    final receivers = await _secretReceivers(page: page);
    final List<PageAnswer> kept;
    try {
      kept = await _secrets.intake(page: page.page, answers: answers, receiverSessionIds: receivers);
    } on SecretNotKeptException catch (error) {
      Log.w("Page $pageId was not answered: $error");
      return switch (error) {
        SecretTooLongException(:final maxBytes) => PageSubmitSecretTooLong(maxBytes: maxBytes),
        SecretStoreRefusedException() => const PageSubmitSecretNotKept(),
      };
    }
    // Stores only at the revision validated above, so a concurrent update
    // or settle makes this write miss instead of mixing two revisions.
    final _HandedOverPage? answered;
    try {
      answered = await _handOverPage(store: () => store(kept: kept));
    } on Object {
      await _secrets.discard(answers: kept);
      rethrow;
    }
    if (answered == null) {
      await _secrets.discard(answers: kept);
      return switch (await _pages.find(id: pageId)) {
        final current? when _handedBack(page: current) => const PageSubmitWithSesori(),
        QuestionPage(state: QuestionPagePending()) => const PageSubmitChanged(),
        _ => const PageSubmitAlreadySettled(),
      };
    }
    Log.i("Question page $pageId was ${_handedBack(page: answered.page) ? "sent back" : "answered"}");
    await _pageHandedOver(handedOver: answered);
    return const PageSubmitAccepted();
  }

  /// [note] trimmed, or null when blank. Refused when too long.
  static String? _checkedPageNote({required String? note}) {
    final trimmed = note?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.length > maxRejectNoteLength) throw const InboxRefusedException(reason: InboxRefusal.noteTooLong);
    return trimmed;
  }

  /// The user rejected the whole page [pageId], with an optional [note] of at
  /// most [maxRejectNoteLength] characters once trimmed; a blank note counts
  /// as none. No answers are applied, and Sesori is told. Null when there is
  /// no such page.
  Future<PageSubmitResult?> rejectPage({required String pageId, required String? note}) async {
    final checkedNote = _checkedPageNote(note: note);
    if (await _pages.find(id: pageId) == null) return null;
    final rejected = await _handOverPage(
      store: () => _pages.reject(id: pageId, note: checkedNote),
    );
    if (rejected == null) return const PageSubmitAlreadySettled();
    Log.i("Question page $pageId was rejected");
    await _pageHandedOver(handedOver: rejected);
    return const PageSubmitAccepted();
  }

  /// The user did To-do [todoId], or rejected it, with an optional note of at
  /// most [maxTodoNoteLength] characters once trimmed. A blank note counts as
  /// none; a rejection without one keeps an empty note. Null when there is no
  /// such To-do. Settling a notification tells no one: dismissing it is not
  /// news to its sender.
  Future<TodoSettleResult?> settleTodo({required String todoId, required TodoOutcome outcome}) =>
      _settleTodo(todoId: todoId, outcome: outcome, byUser: true);

  /// [settleTodo], with [byUser] false when the bridge settles it because what
  /// it asked for happened: that hands nothing to its owner.
  Future<TodoSettleResult?> _settleTodo({
    required String todoId,
    required TodoOutcome outcome,
    required bool byUser,
  }) async {
    final trimmed = switch (outcome) {
      TodoOutcomeDone(:final note) => switch (note?.trim()) {
        final note? when note.isNotEmpty => TodoOutcomeDone(note: note),
        _ => const TodoOutcomeDone(note: null),
      },
      TodoOutcomeCantDo(:final note) => TodoOutcomeCantDo(note: note.trim()),
    };
    final note = switch (trimmed) {
      TodoOutcomeDone(:final note) => note ?? "",
      TodoOutcomeCantDo(:final note) => note,
    };
    if (note.length > maxTodoNoteLength) throw const InboxRefusedException(reason: InboxRefusal.noteTooLong);
    final todo = await _todos.find(id: todoId);
    if (todo == null) return null;
    // COMPATIBILITY 2026-12-14 (v2.0.0): an app that predates approval
    // To-dos shows one as ordinary and offers Done; refusing keeps a tap
    // there from approving or denying a run it never showed. Retire once
    // every supported app answers approvals through `/todo/approval`.
    if (todo.kind is TodoApproval) throw const InboxRefusedException(reason: InboxRefusal.approval);
    final (settled, workItem, toTell) = await _agents.transaction(
      action: () async {
        final settled = await _todos.settle(id: todoId, outcome: trimmed);
        if (settled == null) return (null, null, const <SesoriAgent>[]);
        // An app without the handed-over list still settles a To-do sent back
        // to refine, which overtakes that request.
        final toTell = await _work.completeInboxItem(
          inboxItemId: todoId,
          note: byUser ? "The user settled it instead." : mcpSignedInNote,
          editor: null,
        );
        if (!byUser || !_hasOwner(kind: settled.kind)) return (settled, null, toTell);
        await _todos.handOver(id: settled.id);
        await _relays.forget(id: settled.id);
        return (settled, await _addTodoItem(todo: settled), toTell);
      },
    );
    if (settled == null) return const TodoSettleAlreadySettled();
    Log.i("To-do $todoId was settled");
    _handled(itemId: todoId, announcedAt: settled.announcedAt);
    _work.tell(members: toTell);
    await _emitCounts(profileId: settled.profileId);
    // Sesori's answers notices never list a notification, settled or not.
    if (settled.kind is TodoNotification) {
      await _resolveTodoLinks(todo: settled);
      return const TodoSettleAccepted();
    }
    await _relay(
      id: todoId,
      profileId: settled.profileId,
      forAgentId: settled.forAgentId,
      text: _answerNotices.todoRelay(todo: settled, workItemId: workItem?.id),
    );
    await _resolveTodoLinks(todo: settled);
    unawaited(deliverAnswers(profileId: settled.profileId));
    return const TodoSettleAccepted();
  }

  /// A sign-in to the MCP server [serverKey] succeeded and changed
  /// [inventory], so every open To-do asking for it from a session it covers
  /// settles as done, as if the user marked it: any session of the harness
  /// for a harness-wide sign-in, else only the session it was made for.
  // ponytail: a project-wide sign-in made from a project, not a session,
  // settles nothing; the To-do stays open for the user to mark. Match on the
  // session's project if that ever matters.
  Future<void> settleMcpSignIns({required McpInventoryRequest inventory, required String serverKey}) async {
    for (final todo in await _todos.openMcpSignIns(serverKey: serverKey)) {
      final members = await _agents.membersOfProfile(profileId: todo.profileId);
      final session = _mcpSession(todo: todo, members: members);
      if (session == null || session.pluginId != inventory.pluginId) continue;
      final covered = switch (inventory.scope) {
        McpHarnessScope() => true,
        McpSessionScope(:final sessionId) => sessionId == session.sessionId,
        McpProjectScope() => false,
      };
      if (!covered) continue;
      await _settleTodo(
        todoId: todo.id,
        outcome: const TodoOutcomeDone(note: mcpSignedInNote),
        byUser: false,
      );
    }
  }

  /// Runs [store], which stores what the user sent on a page, and hands the
  /// page it returns to its owner as a work item, both or neither. The bridge
  /// itself runs an action page's action, so nobody owns one.
  Future<_HandedOverPage?> _handOverPage({required Future<QuestionPage?> Function() store}) => _agents.transaction(
    action: () async {
      final stored = await store();
      if (stored == null) return null;
      if (stored.action != null) return (page: stored, workItem: null, toTell: const <SesoriAgent>[]);
      final id = stored.page.id;
      // An app without the handed-over list still settles a page sent back,
      // which overtakes that request.
      final toTell = await _work.completeInboxItem(
        inboxItemId: id,
        note: "The user settled it instead.",
        editor: null,
      );
      final page = await _pages.handOver(id: id);
      if (page == null) return null;
      await _relays.forget(id: id);
      return (page: page, workItem: await _addPageItem(page: page), toTell: toTell);
    },
  );

  /// Tells everyone concerned that the user acted on a page, once stored.
  Future<void> _pageHandedOver({required _HandedOverPage handedOver}) async {
    final (:page, :workItem, :toTell) = handedOver;
    _handled(itemId: page.page.id, announcedAt: page.announcedAt);
    _work.tell(members: toTell);
    await _emitCounts(profileId: page.profileId);
    await _pageResolved(page: page, workItem: workItem);
    _settled(page: page);
  }

  /// Whether what the user did with a To-do of [kind] needs its owner to act:
  /// the bridge itself carries out the rest.
  static bool _hasOwner({required TodoKind kind}) => switch (kind) {
    TodoOrdinary() || TodoMcpSignIn() => true,
    TodoIssueReport() || TodoNotification() || TodoApproval() => false,
  };

  /// Null when nobody can own [page], which is handed over, yet.
  Future<WorkItem?> _addPageItem({required QuestionPage page}) async {
    final outcome = switch (page.state) {
      QuestionPageAnswered() => "The user answered",
      QuestionPageRejected() => "The user rejected",
      QuestionPagePending() => page.sentNow.isEmpty ? "The user asked to refine" : "The user answered part of",
      QuestionPageWithdrawn() => null,
    };
    if (outcome == null) return null;
    return await _work.addInboxItem(
      inboxItemId: page.page.id,
      profileId: page.profileId,
      forAgentId: page.forAgentId,
      name: "$outcome “${page.page.title}”",
    );
  }

  /// As [_addPageItem], for [todo].
  Future<WorkItem?> _addTodoItem({required Todo todo}) async {
    final outcome = switch (todo.state) {
      TodoDone() => "The user did “${todo.title}”",
      TodoCantDo() => "The user rejected “${todo.title}”",
      TodoOpen() => "The user asked to refine “${todo.title}”",
      TodoWithdrawn() => null,
    };
    if (outcome == null) return null;
    return await _work.addInboxItem(
      inboxItemId: todo.id,
      profileId: todo.profileId,
      forAgentId: todo.forAgentId,
      name: outcome,
    );
  }

  /// The user sent the open To-do [todoId] back to refine, with [question] as
  /// their optional message, once trimmed at most [maxTodoQuestionLength]
  /// characters and possibly empty. It replaces any earlier request and hands
  /// the To-do to its owner, who is told, as is Sesori. It ends no wait on the
  /// To-do, which comes back. Null when there is no such To-do.
  Future<TodoSettleResult?> askTodo({required String todoId, required String question}) async {
    final trimmed = question.trim();
    if (trimmed.length > maxTodoQuestionLength) {
      throw const InboxRefusedException(reason: InboxRefusal.questionTooLong);
    }
    final todo = await _todos.find(id: todoId);
    if (todo == null) return null;
    // Only the user edits a report, so Sesori could never answer a refine
    // request on one; an older app still offers Refine there.
    if (todo.kind is TodoIssueReport) throw const InboxRefusedException(reason: InboxRefusal.issueReport);
    if (todo.kind is TodoApproval) throw const InboxRefusedException(reason: InboxRefusal.approval);
    final (asked, workItem) = await _agents.transaction(
      action: () async {
        final asked = await _todos.ask(id: todoId, question: trimmed);
        if (asked == null || !_hasOwner(kind: asked.kind)) return (asked, null);
        await _todos.handOver(id: todoId);
        await _relays.forget(id: todoId);
        return (asked, await _addTodoItem(todo: asked));
      },
    );
    if (asked == null) return const TodoSettleAlreadySettled();
    Log.i("The user sent To-do $todoId back to refine");
    _handled(itemId: todoId, announcedAt: asked.announcedAt);
    await _emitCounts(profileId: asked.profileId);
    await _relay(
      id: todoId,
      profileId: asked.profileId,
      forAgentId: asked.forAgentId,
      text: _answerNotices.todoRelay(todo: asked, workItemId: workItem?.id),
    );
    unawaited(deliverQuestions(profileId: asked.profileId));
    return const TodoSettleAccepted();
  }

  /// Tells [profileId]'s orchestrator, resolved now, each To-do question it
  /// has not heard yet, one notice per question. Completes once the
  /// deliveries end; never throws.
  Future<void> deliverQuestions({required String profileId}) async {
    try {
      final orchestrator = await _agents.orchestratorOf(profileId: profileId);
      if (orchestrator == null) {
        Log.i("To-do questions in profile $profileId wait: it has no orchestrator");
        return;
      }
      // Together, as one its harness never confirms does not end; they still
      // go out in this order.
      await Future.wait([
        for (final waiting in await _todos.unnotifiedQuestions(profileId: profileId))
          _deliverQuestion(orchestrator: orchestrator, todoId: waiting.id),
      ]);
    } on Object catch (error, stackTrace) {
      Log.w("Could not tell profile $profileId's orchestrator about the user's To-do questions", error, stackTrace);
    }
  }

  Future<void> _deliverQuestion({required SesoriAgent orchestrator, required String todoId}) async {
    ({TodoQuestion question, _ToldItem key})? told;
    try {
      final outcome = await _notices.deliver(
        sessionId: orchestrator.sessionId,
        timing: SessionNoticeTiming.derived,
        build: () async {
          // A build run again reads the To-do anew.
          _telling.remove(told?.key);
          told = null;
          // Read on Sesori's lane: another delivery may have told it
          // meanwhile, and the user may have asked again or settled it.
          final unnotified = await _todos.unnotifiedQuestions(profileId: orchestrator.profileId);
          final todo = unnotified.where((candidate) => candidate.id == todoId).firstOrNull;
          final question = todo?.question;
          if (todo == null || question is! TodoQuestionOpen) return null;
          final key = (
            sessionId: orchestrator.sessionId,
            itemId: todoId,
            pending: false,
            questionRevision: question.revision,
          );
          if (!_telling.add(key)) return null;
          told = (question: question, key: key);
          final agentId = todo.forAgentId;
          final agent = agentId == null ? null : await _agents.agentById(agentId: agentId);
          final workItems = await _work.openInboxItems();
          return _answerNotices.question(
            todo: todo,
            question: question,
            agentName: agent?.name,
            relayed: (await _relays.relayed(ids: [todoId])).isNotEmpty,
            workItem: workItems[todoId],
          );
        },
        onSent: () async {
          if (told case (:final question, key: _)?) {
            await _todos.markQuestionNotified(id: todoId, question: question);
          }
        },
      );
      Log.i("Question on To-do $todoId: ${outcome.name}");
    } finally {
      _telling.remove(told?.key);
    }
  }

  /// Tells [profileId]'s orchestrator, resolved now, every answer and To-do
  /// outcome it has not heard yet, in one notice. Completes once the
  /// delivery ends; never throws.
  Future<void> deliverAnswers({required String profileId}) async {
    var told = const <_ToldItem>{};
    try {
      final orchestrator = await _agents.orchestratorOf(profileId: profileId);
      if (orchestrator == null) {
        Log.i("Answers in profile $profileId wait: it has no orchestrator");
        return;
      }
      var pages = const <QuestionPage>[];
      var todos = const <Todo>[];
      _ToldItem keyOf({required String itemId, required bool pending}) =>
          (sessionId: orchestrator.sessionId, itemId: itemId, pending: pending, questionRevision: null);
      _ToldItem pageKey(QuestionPage page) => keyOf(itemId: page.page.id, pending: page.state is QuestionPagePending);
      _ToldItem todoKey(Todo todo) => keyOf(itemId: todo.id, pending: false);
      final outcome = await _notices.deliver(
        sessionId: orchestrator.sessionId,
        timing: SessionNoticeTiming.derived,
        build: () async {
          // Read on Sesori's lane: another delivery may have told some of
          // these meanwhile, and more may have been answered.
          final (unnotifiedPages, unnotifiedTodos) = await (
            _pages.unnotified(profileId: profileId),
            _todos.unnotified(profileId: profileId),
          ).wait;
          // A build run again reads its own items anew.
          _telling.removeAll(told);
          // Whoever runs an action page's action tells Sesori how it went.
          pages = [
            for (final page in unnotifiedPages)
              if (page.action == null && !_telling.contains(pageKey(page))) page,
          ];
          todos = [
            for (final todo in unnotifiedTodos)
              if (!_telling.contains(todoKey(todo))) todo,
          ];
          told = {...pages.map(pageKey), ...todos.map(todoKey)};
          _telling.addAll(told);
          if (pages.isEmpty && todos.isEmpty) return null;
          return _answerNotices.answered(
            pages: pages,
            todos: todos,
            agentNames: {
              for (final member in await _agents.membersOfProfile(profileId: profileId)) member.id: member.name,
            },
            relayed: await _relays.relayed(
              ids: [for (final page in pages) page.page.id, for (final todo in todos) todo.id],
            ),
            workItems: await _work.openInboxItems(),
            failedSetups: _failedSetups,
          );
        },
        onSent: () async {
          for (final pending in [true, false]) {
            await _pages.markNotified(
              ids: [
                for (final page in pages)
                  if ((page.state is QuestionPagePending) == pending) page.page.id,
              ],
              pending: pending,
            );
          }
          await _todos.markNotified(ids: [for (final todo in todos) todo.id]);
          for (final todo in todos) {
            _failedSetups.remove(todo.id);
          }
        },
      );
      Log.i("Answers for profile $profileId: ${outcome.name}");
    } on Object catch (error, stackTrace) {
      Log.w("Could not tell profile $profileId's orchestrator about the user's answers", error, stackTrace);
    } finally {
      _telling.removeAll(told);
    }
  }

  /// Delivers the answers that waited across a restart, in every profile,
  /// after adding the work item of each answer nobody could own when the user
  /// gave it, and of each To-do sent back to refine before that handed it
  /// over. Decides again each action page no one claimed, and ends the waits on
  /// pages and To-dos the user settled before a restart cut the settle short.
  /// Completes once each delivery ends; never throws.
  Future<void> resumePending() async {
    try {
      for (final target in await _work.waitedOn()) {
        switch (target) {
          case WorkLinkTargetQuestionPage(:final pageId):
            if (await _pages.find(id: pageId) case final page?) await _resolvePageLinks(page: page);
          case WorkLinkTargetTodo(:final todoId):
            if (await _todos.find(id: todoId) case final todo?) await _resolveTodoLinks(todo: todo);
          case WorkLinkTargetPullRequest() || WorkLinkTargetWorkItem():
            break;
        }
      }
      await _agents.transaction(
        action: () async {
          await _todos.handOverAsked();
          for (final page in await _pages.handedOver(profileId: null)) {
            await _addPageItem(page: page);
          }
          for (final todo in await _todos.handedOver(profileId: null)) {
            await _addTodoItem(todo: todo);
          }
        },
      );
      final (pageProfiles, todoProfiles, questionProfiles) = await (
        _pages.profileIdsWithUnnotified(),
        _todos.profileIdsWithUnnotified(),
        _todos.profileIdsWithUnnotifiedQuestions(),
      ).wait;
      for (final profileId in pageProfiles) {
        for (final page in await _pages.unnotified(profileId: profileId)) {
          if (page.action != null) _settled(page: page);
        }
      }
      await Future.wait([
        for (final profileId in {...pageProfiles, ...todoProfiles}) deliverAnswers(profileId: profileId),
        for (final profileId in questionProfiles) deliverQuestions(profileId: profileId),
      ]);
    } on Object catch (error, stackTrace) {
      Log.w("Could not resume the waiting inbox answers", error, stackTrace);
    }
  }

  Future<void> dispose() async {
    await _countChanges.close();
    await _filedItems.close();
    await _remindedItems.close();
    await _handledItems.close();
    await _actionDecisions.close();
    await _approvalAnswers.close();
  }

  /// Sends [page]'s answer to the agent it was filed for, then ends the
  /// waits on it. The bridge runs an action page's action and tells whom it
  /// concerns, so an action page relays nothing.
  Future<void> _pageResolved({required QuestionPage page, required WorkItem? workItem}) async {
    if (page.action == null) {
      await _relay(
        id: page.page.id,
        profileId: page.profileId,
        forAgentId: page.forAgentId,
        text: _answerNotices.pageRelay(page: page, workItemId: workItem?.id),
      );
    }
    await _resolvePageLinks(page: page);
  }

  /// Ends the work-item waits on [page] once the user answered or rejected
  /// it. A withdrawal, a refine request or a part of the answers ends no wait. Repeats change nothing. Only the outcome
  /// goes on the waits: a waiter may have moved to another profile, so the
  /// user's note reaches the agent only through the profile-checked relay.
  Future<void> _resolvePageLinks({required QuestionPage page}) async {
    final outcome = switch (page.state) {
      QuestionPageAnswered() => WorkLinkOutcome.answered,
      QuestionPageRejected() => WorkLinkOutcome.rejected,
      QuestionPagePending() || QuestionPageWithdrawn() => null,
    };
    if (outcome == null) return;
    await _work.resolveLinks(
      target: WorkLinkTarget.questionPage(pageId: page.page.id),
      outcome: outcome,
      detail: null,
    );
  }

  /// Ends the work-item waits on [todo] once the user did it or could not,
  /// with the outcome only, as for a page. A withdrawal or a refine request
  /// ends no wait. Repeats change nothing.
  Future<void> _resolveTodoLinks({required Todo todo}) async {
    final outcome = switch (todo.state) {
      TodoDone() => WorkLinkOutcome.done,
      TodoCantDo() => WorkLinkOutcome.cantDo,
      TodoOpen() || TodoWithdrawn() => null,
    };
    if (outcome == null) return;
    await _work.resolveLinks(
      target: WorkLinkTarget.todo(todoId: todo.id),
      outcome: outcome,
      detail: null,
    );
  }

  /// Sends [text], the user's answer on the page or To-do [id], to the agent
  /// [forAgentId] it was filed for, and stores that it did, so Sesori's
  /// notice says so. Never throws: the settle already happened.
  Future<void> _relay({
    required String id,
    required String profileId,
    required String? forAgentId,
    required String? text,
  }) async {
    if ((forAgentId, text) case (final agentId?, final text?)) {
      try {
        final messageId = await _messages.relayToAgent(profileId: profileId, agentId: agentId, text: text);
        if (messageId != null) {
          await _relays.markRelayed(id: id, messageId: messageId);
          Log.i("Sent the answer on $id to agent $agentId");
        } else {
          Log.i("Agent $agentId left; Sesori relays $id");
        }
      } on Object catch (error, stackTrace) {
        Log.w("Could not send the answer on $id to agent $agentId", error, stackTrace);
      }
    }
  }

  /// Tells the agent [forAgentId] that Sesori filed the page or To-do [id]
  /// for it, in [text], so it can wait on it. Never throws: the filing
  /// already happened.
  Future<void> _tellFiled({
    required String id,
    required String profileId,
    required String? forAgentId,
    required String text,
  }) async {
    if (forAgentId == null) return;
    try {
      if (await _messages.relayToAgent(profileId: profileId, agentId: forAgentId, text: text) != null) {
        Log.i("Told agent $forAgentId that $id was filed for it");
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not tell agent $forAgentId that $id was filed for it", error, stackTrace);
    }
  }

  /// Tells Sesori how [page] settled, or for an action page hands the
  /// decision to [actionDecisions].
  void _settled({required QuestionPage page}) {
    final action = page.action;
    if (action == null) {
      // The notice may wait for Sesori's turn to end; the settle does not.
      unawaited(deliverAnswers(profileId: page.profileId));
      return;
    }
    final decision = switch (page.state) {
      QuestionPageAnswered(:final answers) => switch (answers.answers.firstOrNull?.value) {
        PageChoiceAnswer(:final optionId) =>
          QuestionPageActionOption.values.asNameMap()[optionId] ?? QuestionPageActionOption.reject,
        // A submit is checked to answer the one question with an option.
        null ||
        PageAnswerUnknown() ||
        PageChoicesAnswer() ||
        PageTextAnswer() ||
        PageSecretKeyAnswer() ||
        PageSecretLoginAnswer() ||
        PageSecretProvided() => QuestionPageActionOption.reject,
      },
      QuestionPageRejected() || QuestionPageWithdrawn() || QuestionPagePending() => QuestionPageActionOption.reject,
    };
    if (_actionDecisions.isClosed) return;
    _actionDecisions.add(InboxActionDecision(page: page, action: action, decision: decision));
  }

  /// Refreshes open inboxes after a change to an item, and announces one the
  /// change [givenBack] to the user, once. Any other change stays silent.
  Future<void> _changed({
    required bool givenBack,
    required String profileId,
    required SesoriInboxPriority priority,
    required SesoriInboxItemKind kind,
    required String itemId,
    required DateTime? announcedAt,
    required String title,
  }) => givenBack
      ? _announce(
          profileId: profileId,
          priority: priority,
          kind: kind,
          itemId: itemId,
          announcedAt: announcedAt,
          title: title,
        )
      : _emitCounts(profileId: profileId);

  Future<void> _announce({
    required String profileId,
    required SesoriInboxPriority priority,
    required SesoriInboxItemKind kind,
    required String itemId,
    required DateTime? announcedAt,
    required String title,
  }) async {
    await _emitCounts(profileId: profileId);
    final profile = await _profiles.profileById(id: profileId);
    if (profile == null || _filedItems.isClosed) return;
    _filedItems.add(
      InboxItemPush(
        profileId: profileId,
        profileName: profile.name,
        kind: kind,
        itemId: itemId,
        announcedAt: announcedAt,
        title: title,
        priority: priority,
      ),
    );
  }

  /// Tells [handledItems] that a page or To-do no longer asks for the user.
  void _handled({required String itemId, required DateTime? announcedAt}) {
    if (_handledItems.isClosed) return;
    _handledItems.add(InboxItemHandled(itemId: itemId, announcedAt: announcedAt));
  }

  /// Sends [profileId]'s new counts. Never throws: it runs after a change
  /// already took effect, which a failed refresh must not undo or hide.
  Future<void> _emitCounts({required String profileId}) async {
    final counts = await _counts(profileId: profileId);
    if (counts != null && !_countChanges.isClosed) _countChanges.add(counts);
  }

  /// [profileId]'s counts now, or null when reading them failed. Never throws.
  Future<InboxCounts?> _counts({required String profileId}) async {
    final int questions;
    final int todos;
    final int unreadPages;
    final int unreadTodos;
    try {
      (questions, todos, unreadPages, unreadTodos) = await (
        _pages.countPending(profileId: profileId),
        _todos.countOpen(profileId: profileId),
        _pages.countUnread(profileId: profileId),
        _todos.countUnread(profileId: profileId),
      ).wait;
    } on Object catch (error, stackTrace) {
      Log.w("Refreshing the inbox counts of profile $profileId failed", error, stackTrace);
      return null;
    }
    return InboxCounts(profileId: profileId, questions: questions, todos: todos, unread: unreadPages + unreadTodos);
  }

  Future<SesoriAgent> _caller({required SesoriToolCaller caller}) async =>
      await _agents.agentForSession(sessionId: caller.sessionId) ??
      (throw const InboxRefusedException(reason: InboxRefusal.notSesori));

  /// Refuses [editor] a change to an item of another profile, as [unknown],
  /// and an agent one that is not filed for it or not [handedOver].
  static void _requireChangeable({
    required SesoriAgent editor,
    required String? profileId,
    required String? forAgentId,
    required bool handedOver,
    required InboxRefusal unknown,
  }) {
    final refusal = switch (editor.role) {
      SesoriAgentRole.orchestrator => profileId == editor.profileId ? null : unknown,
      SesoriAgentRole.agent =>
        profileId == editor.profileId && forAgentId == editor.id && handedOver ? null : InboxRefusal.notHandedToAgent,
    };
    if (refusal != null) throw InboxRefusedException(reason: refusal);
  }

  /// Refuses giving the handed-over item [id] back until the user's outcome
  /// was told, so none is deleted unseen: to Sesori ([sesoriTold]), and to the
  /// agent [forAgentId] when it was sent to that agent, unless the agent left
  /// since. Runs in the transaction that gives the item back.
  Future<void> _requireTold({
    required SesoriAgent editor,
    required String id,
    required String profileId,
    required String? forAgentId,
    required bool sesoriTold,
  }) async {
    final messageId = await _relays.messageIdOf(id: id);
    final members = await _agents.membersOfProfile(profileId: profileId);
    final agent = members.where((member) => member.id == forAgentId).firstOrNull;
    final untold = [
      if (!sesoriTold)
        InboxOutcomeNotToldException(name: "Sesori", isCaller: editor.role == SesoriAgentRole.orchestrator),
      if ((agent, messageId) case (final agent?, final messageId?) when await _messages.isWaiting(messageId: messageId))
        InboxOutcomeNotToldException(name: agent.name, isCaller: agent.id == editor.id),
    ];
    // What the caller itself has not heard comes first.
    final refusal = untold.where((refusal) => refusal.isCaller).firstOrNull ?? untold.firstOrNull;
    if (refusal != null) throw refusal;
  }

  Future<SesoriAgent> _orchestrator({required SesoriToolCaller caller}) async {
    final member = await _caller(caller: caller);
    if (member.role != SesoriAgentRole.orchestrator) {
      throw const InboxRefusedException(reason: InboxRefusal.orchestratorOnly);
    }
    return member;
  }

  /// Refuses a page draft that asks nothing.
  static void _requireQuestions({required PageDraft draft}) {
    if (draft.sections.every((section) => section.questions.isEmpty)) {
      throw const InboxRefusedException(reason: InboxRefusal.noQuestions);
    }
  }

  /// [serverKey]'s display name in the MCP server list of the session an MCP
  /// sign-in To-do for [forAgentId] signs in from, or null when the harness
  /// names none or the list can't be read in time.
  Future<String?> _mcpServerName({
    required SesoriAgent orchestrator,
    required String? forAgentId,
    required String serverKey,
  }) async {
    final session = forAgentId == null ? orchestrator : await _agents.agentById(agentId: forAgentId);
    if (session == null) return null;
    try {
      final inventory = await _mcp
          .getInventory(
            pluginId: session.pluginId,
            scope: McpSessionScope(sessionId: session.sessionId),
          )
          .timeout(mcpServerNameTimeout);
      if (inventory case McpInventorySnapshot(:final entries)) {
        for (final entry in entries) {
          if (entry case McpServerSnapshot(:final serverTarget, :final name) when serverTarget.serverKey == serverKey) {
            final trimmed = name.trim();
            return trimmed.isEmpty ? null : trimmed;
          }
        }
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not read the display name of MCP server $serverKey", error, stackTrace);
    }
    return null;
  }

  Future<void> _requireAgent({required SesoriAgent orchestrator, required String? agentId}) async {
    if (agentId == null) return;
    final agent = await _agents.agentById(agentId: agentId);
    if (agent == null || agent.profileId != orchestrator.profileId || agent.role != SesoriAgentRole.agent) {
      throw const InboxRefusedException(reason: InboxRefusal.unknownAgent);
    }
  }

  /// The calling orchestrator's To-do [todoId], while it is open.
  Future<Todo> _ownOpenTodo({required SesoriToolCaller caller, required String todoId}) async {
    final orchestrator = await _orchestrator(caller: caller);
    final todo = await _todos.find(id: todoId);
    if (todo == null || todo.profileId != orchestrator.profileId) {
      throw const InboxRefusedException(reason: InboxRefusal.unknownTodo);
    }
    if (todo.state is! TodoOpen) throw const InboxRefusedException(reason: InboxRefusal.todoSettled);
    if (todo.kind is TodoApproval) throw const InboxRefusedException(reason: InboxRefusal.approval);
    return todo;
  }

  static void _requireDetailsLength({required String details}) {
    if (details.length > maxTodoDetailsLength) throw const InboxRefusedException(reason: InboxRefusal.detailsTooLong);
  }

  static void _requireSummaryLength({required String? summary}) {
    if (summary != null && summary.length > maxTodoSummaryLength) {
      throw const InboxRefusedException(reason: InboxRefusal.summaryTooLong);
    }
  }

  /// The sessions that hear [page]'s answers: Sesori's, and the agent's it
  /// was filed for.
  Future<Set<String>> _secretReceivers({required QuestionPage page}) async {
    final forAgentId = page.forAgentId;
    final (orchestrator, forAgent) = await (
      _agents.orchestratorOf(profileId: page.profileId),
      forAgentId == null ? Future<SesoriAgent?>.value() : _agents.agentById(agentId: forAgentId),
    ).wait;
    return {?orchestrator?.sessionId, ?forAgent?.sessionId};
  }

  /// The calling orchestrator's page [pageId], while it still waits and is
  /// its own rather than the bridge's.
  Future<QuestionPage> _ownPendingPage({required SesoriToolCaller caller, required String pageId}) async {
    final orchestrator = await _orchestrator(caller: caller);
    final page = await _pages.find(id: pageId);
    if (page == null || page.profileId != orchestrator.profileId) {
      throw const InboxRefusedException(reason: InboxRefusal.unknownPage);
    }
    if (page.action != null) throw const InboxRefusedException(reason: InboxRefusal.bridgePage);
    if (page.state is! QuestionPagePending) throw const InboxRefusedException(reason: InboxRefusal.pageSettled);
    return page;
  }
}
