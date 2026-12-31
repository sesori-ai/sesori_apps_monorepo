import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../foundation/models/page_draft.dart";
import "models/question_page_lookup.dart";
import "pending_page_service.dart";
import "question_page_source.dart";

/// An agent's question page [requestId], asked in session [sessionId] through
/// the question pipeline.
@injectable
class AgentQuestionPageSource({
  required final PendingPageService _service,
  required final ConnectionService _connectionService,
  @factoryParam required final String requestId,
  @factoryParam required final String sessionId,
}) implements RejectableQuestionPageSource {
  OnlyComputer? _foundOn;

  @override
  OnlyComputer get computer => _foundOn ?? _connectionService.currentComputer;

  @override
  String get pageId => requestId;

  @override
  bool get requiresAnswers => true;

  @override
  Stream<PageSettledElsewhere> get settledElsewhere => _connectionService.events.expand(
    (event) => switch (event.data) {
      SesoriQuestionReplied(requestID: final id) when id == requestId => const [PageSettledElsewhere.answered],
      SesoriQuestionRejected(requestID: final id) when id == requestId => const [PageSettledElsewhere.dismissed],
      SesoriServerConnected() ||
      SesoriServerHeartbeat() ||
      SesoriServerInstanceDisposed() ||
      SesoriGlobalDisposed() ||
      SesoriCatalogImportProgress() ||
      SesoriPluginManagementChanged() ||
      SesoriMcpInventoryChanged() ||
      SesoriMcpAuthenticationChanged() ||
      SesoriScheduledTasksChanged() ||
      SesoriPullRequestWatchesChanged() ||
      SesoriWorkListChanged() ||
      SesoriInboxCounts() ||
      SesoriProfilesChanged() ||
      SesoriDesktopUpdateChanged() ||
      SesoriDesktopUpdateRestartStarted() ||
      SesoriHostUpdateChanged() ||
      SesoriPluginInstallProgress() ||
      SesoriWeeklyAllowanceChanged() ||
      SesoriPluginAuthenticationProgress() ||
      SesoriSessionOptionsUpdated() ||
      SesoriSessionCreated() ||
      SesoriSessionUpdated() ||
      SesoriSessionDeleted() ||
      SesoriSessionError() ||
      SesoriSessionCompacted() ||
      SesoriSessionPromptSettled() ||
      SesoriSessionPromptDefaultsChanged() ||
      SesoriSessionHistoryRefreshed() ||
      SesoriSessionStatus() ||
      SesoriCommandExecuted() ||
      SesoriSessionQueuedPrompts() ||
      SesoriSessionEditsAutoAccepted() ||
      SesoriMessageUpdated() ||
      SesoriMessageRemoved() ||
      SesoriMessagePartUpdated() ||
      SesoriMessagePartDelta() ||
      SesoriMessagePartRemoved() ||
      SesoriPermissionAsked() ||
      SesoriPermissionReplied() ||
      SesoriPermissionUpdated() ||
      SesoriQuestionAsked() ||
      SesoriQuestionReplied() ||
      SesoriQuestionRejected() ||
      SesoriTodoUpdated() ||
      SesoriProjectsSummary() ||
      SesoriProjectUpdated() ||
      SesoriVcsBranchUpdated() ||
      SesoriSessionUnseenChanged() ||
      SesoriFileEdited() ||
      SesoriInstallationUpdateAvailable() ||
      SesoriTuiToastShow() => const <PageSettledElsewhere>[],
    },
  );

  /// An agent's page never changes; [settledElsewhere] says how it ends.
  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<QuestionPageLookup> lookup() async {
    final askedOn = _connectionService.currentComputer;
    final found = await _service.lookup(computer: askedOn, requestId: requestId, sessionId: sessionId);
    if (found is! PageLookupMissing && found is! PageLookupUnknown) _foundOn = askedOn;
    return switch (found) {
      PageLookupPending(:final page) => QuestionPageLookupPending(
        page: page,
        round: QuestionPageRound.whole,
      ),
      PageLookupAnswered(:final page, :final answers, :final note) => QuestionPageLookupAnswered(
        page: page,
        answers: answers,
        note: note,
        sentEarlier: const [],
        followUp: null,
      ),
      // The harness's reject carries no note.
      PageLookupDismissed(:final page) => QuestionPageLookupRejected(
        page: page,
        note: null,
        sentEarlier: const [],
        followUp: null,
      ),
      PageLookupMissing() => const QuestionPageLookupMissing(),
      PageLookupUnknown() => const QuestionPageLookupUnknown(),
    };
  }

  @override
  Future<PageSubmitResult> submit({required PendingPage page, required PageDraft draft}) =>
      _service.submit(page: page, draft: draft, computer: computer);

  /// The harness's question reject has no room for text.
  @override
  bool get takesRejectNote => false;

  @override
  Future<PageSubmitResult> reject({required PendingPage page, required String? note}) async {
    await _service.dismiss(computer: computer, page: page);
    return const PageSubmitResult.accepted();
  }
}
