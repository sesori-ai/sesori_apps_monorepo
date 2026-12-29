import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginOperationException;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/agent_page_repository.dart";
import "../repositories/mappers/agent_page_mapper.dart";
import "../repositories/models/agent_page.dart";
import "../repositories/models/kept_notice.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/persistent_secret_repository.dart"
    show SecretNotKeptException, SecretStoreRefusedException, SecretTooLongException;
import "../repositories/session_repository.dart";
import "agent_page_answer_notice_builder.dart";
import "archived_session_validator.dart";
import "kept_notice_service.dart";
import "page_draft_service.dart";
import "page_submission_validator.dart";
import "secret_service.dart";
import "session_notice_service.dart";

/// The pages agents send the user through Sesori's MCP server.
///
/// A page rides the pending-question pipeline as a marker, so every surface
/// shows its session as needing the user. Its images are copied when it is
/// sent, so the page keeps them however the originals change. Logs carry ids
/// and outcomes, never page content or answers.
class AgentPageService({
  required final AgentPageRepository _pages,
  required final SessionRepository _sessions,
  required final PageDraftService _pageDrafts,
  required final PageSubmissionValidator _validator,
  required final ArchivedSessionValidator _archive,
  required final KeptNoticeService _notices,
  required final AgentPageAnswerNoticeBuilder _noticeBuilder,
  required final SecretService _secrets,
}) {
  /// Copies the page's images and shows the page to the user. Returns at
  /// once: the answer reaches the session as a notice.
  Future<AgentPageSendResult> send({required SesoriToolCaller caller, required PageDraft draft}) async {
    final String rootSessionId;
    try {
      rootSessionId = (await _sessions.resolveSessionFamily(
        sessionId: caller.sessionId,
        operation: SessionOperation.sendPage,
      )).rootSessionId;
    } on PluginOperationException {
      return const AgentPageCallerGone();
    }
    final PageComposed composed;
    switch (await _pageDrafts.compose(sessionId: caller.sessionId, draft: draft)) {
      case final PageDraftProblem problem:
        return AgentPageRejected(problem: problem);
      case final PageComposed result:
        composed = result;
    }
    try {
      final page = await _pages.add(
        sessionId: caller.sessionId,
        // Sub-agent pages show on the root session, like plugin questions.
        displaySessionId: rootSessionId == caller.sessionId ? null : rootSessionId,
        title: draft.title,
        intro: draft.intro,
        sections: composed.sections,
      );
      Log.i("Session ${caller.sessionId} sent page ${page.id} with ${composed.copies.length} images");
      return AgentPageSent(page: page);
    } on Object {
      await _pageDrafts.discard(composed: composed);
      rethrow;
    }
  }

  /// The markers of the pages to show on [sessionId]'s screen, leaving out
  /// pages of archived sessions.
  Future<List<PendingQuestion>> pendingQuestions({required String sessionId}) async {
    final shown = <String, bool>{};
    return [
      for (final page in await _pages.pendingPages(sessionId: sessionId))
        if (shown[page.sessionId] ??= await _isShown(sessionId: page.sessionId)) page.toPendingQuestion(),
    ];
  }

  /// The page [requestId] names, pending or settled, when [sessionId] is its
  /// session or the root session it shows on. A pending page of an archived
  /// session is missing, as it is from the session's questions; the page
  /// isn't settled, so the agent hears nothing. A settled page keeps its
  /// outcome when archived.
  Future<PageLookupResponse> lookup({required String sessionId, required String requestId}) async {
    final stored = await _find(requestId: requestId, sessionId: sessionId);
    if (stored == null) return const PageLookupMissing();
    return switch (stored.outcome) {
      null when !await _isShown(sessionId: stored.page.sessionId) => const PageLookupMissing(),
      null => PageLookupPending(page: stored.page),
      AgentPageAnswered(:final answers, :final note) => PageLookupAnswered(
        page: stored.page,
        answers: answers,
        note: note,
      ),
      AgentPageDismissed() => PageLookupDismissed(page: stored.page),
    };
  }

  /// Settles [request]'s page with its answers and tells the session that
  /// sent it. The first submit wins; later ones get
  /// [PageSubmitAlreadySettled]. Null when no page in the request's session
  /// has that id.
  ///
  /// Throws [SessionArchivedReadOnlyException] when the page's session is
  /// archived.
  Future<PageSubmitResult?> submit({required SubmitPageRequest request}) async {
    final stored = await _find(requestId: request.requestId, sessionId: request.sessionId);
    if (stored == null) return null;
    await _archive.requireNotArchived(sessionId: stored.page.sessionId);
    if (stored.outcome != null) return const PageSubmitAlreadySettled();
    final invalid = _validator.invalidQuestionIds(
      page: stored.page,
      answers: request.answers,
      required: RequiredAnswers.enforced,
    );
    if (invalid.isNotEmpty) return PageSubmitInvalid(questionIds: invalid);

    // Secrets leave the answers before they are stored or told: only the
    // session the notice goes to learns their ids.
    final List<PageAnswer> answers;
    try {
      answers = await _secrets.intake(
        page: stored.page,
        answers: request.answers,
        receiverSessionIds: {stored.page.displaySessionId ?? stored.page.sessionId},
      );
    } on SecretNotKeptException catch (error) {
      Log.w("Page ${request.requestId} was not answered: $error");
      return switch (error) {
        SecretTooLongException(:final maxBytes) => PageSubmitSecretTooLong(maxBytes: maxBytes),
        SecretStoreRefusedException() => const PageSubmitSecretNotKept(),
      };
    }
    final PendingPage? settled;
    try {
      settled = await _pages.settle(
        id: request.requestId,
        outcome: AgentPageAnswered(answers: answers, note: request.note),
        store: ({required page}) => _storeNotice(
          page: page,
          notice: _noticeBuilder.answered(page: page, answers: answers, note: request.note),
        ),
      );
    } on Object {
      await _secrets.discard(answers: answers);
      rethrow;
    }
    if (settled == null) {
      await _secrets.discard(answers: answers);
      return const PageSubmitAlreadySettled();
    }
    Log.i("Page ${request.requestId} was answered");
    await _notices.resume(sessionId: _recipientOf(page: settled));
    return const PageSubmitAccepted();
  }

  /// Dismisses [requestId] when it names a page shown on [sessionId]. The
  /// question routes can only cancel a page, so a reply dismisses it too.
  ///
  /// Throws [SessionArchivedReadOnlyException] when the page's session is
  /// archived.
  Future<AgentPageInterception> dismiss({required String requestId, required String sessionId}) async {
    final stored = await _find(requestId: requestId, sessionId: sessionId);
    if (stored == null) return const NotAgentPage();
    final page = stored.page;
    await _archive.requireNotArchived(sessionId: page.sessionId);
    final settled = await _pages.settle(
      id: requestId,
      outcome: const AgentPageDismissed(),
      store: ({required page}) => _storeNotice(
        page: page,
        notice: _noticeBuilder.dismissed(page: page),
      ),
    );
    if (settled == null) return const AgentPageAlreadySettled();
    Log.i("Page $requestId was dismissed");
    await _notices.resume(sessionId: _recipientOf(page: settled));
    return const AgentPageReplyDismissed();
  }

  static String _recipientOf({required PendingPage page}) => page.displaySessionId ?? page.sessionId;

  Future<void> _storeNotice({required PendingPage page, required SessionNotice notice}) => _notices.store(
    sessionId: _recipientOf(page: page),
    timing: SessionNoticeTiming.derived,
    kind: KeptNoticeKind.page,
    notice: notice,
    secretId: null,
  );

  /// The page [requestId] names when [sessionId] is its session or the root
  /// session it shows on, where the notice about it sits too.
  Future<StoredAgentPage?> _find({required String requestId, required String sessionId}) async {
    final stored = await _pages.find(id: requestId);
    if (stored == null) return null;
    final page = stored.page;
    return sessionId == page.sessionId || sessionId == (page.displaySessionId ?? page.sessionId) ? stored : null;
  }

  Future<bool> _isShown({required String sessionId}) async {
    final stored = await _sessions.getStoredSession(sessionId: sessionId);
    return stored != null && stored.archivedAt == null;
  }
}

sealed class const AgentPageSendResult();

final class const AgentPageSent({required final PendingPage page}) extends AgentPageSendResult;

/// The calling session is no longer known.
final class const AgentPageCallerGone() extends AgentPageSendResult;

/// The page breaks a page rule.
final class const AgentPageRejected({required final PageDraftProblem problem}) extends AgentPageSendResult;

/// What a question route's reply or reject did with its request id.
sealed class const AgentPageInterception();

/// A plugin's question; the plugin answers it.
final class const NotAgentPage() extends AgentPageInterception;

final class const AgentPageReplyDismissed() extends AgentPageInterception;

/// Answered or dismissed already, on this or another surface.
final class const AgentPageAlreadySettled() extends AgentPageInterception;
