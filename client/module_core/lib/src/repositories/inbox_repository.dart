import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/inbox_api.dart";
import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../foundation/models/inbox_todo_placement.dart";
import "../logging/logging.dart";
import "models/inbox_counts.dart";
import "models/mcp_server_setup_outcome.dart";

/// A page [InboxRepository.findPage] found, and whether its bridge keeps read
/// state.
typedef InboxPageFound = ({SesoriInboxPage page, bool tracksRead});

/// How many settled items of a kind each load brings: the newest slice with
/// the inbox, then one more per "Show older".
const _settledSlice = 20;

const _answerTimeout = Duration(seconds: 30);

/// Above the 50 seconds the bridge tries a server for.
const _setupTryTimeout = Duration(seconds: 75);

/// The question pages and To-dos Sesori filed for the user on the connected
/// computer, and how many of them wait, per profile.
@lazySingleton
class InboxRepository({required final InboxApi _api, required final ConnectionService _connectionService}) {
  /// The waiting counts of every profile whose inbox changes on the connected
  /// computer, as the bridge sends them. Changes made while disconnected are
  /// not replayed, so a reconnect calls [loadCounts] again.
  Stream<InboxCounts> get countChanges => _connectionService.events.expand(
    (event) => switch (event.data) {
      SesoriInboxCounts(:final profileId, :final questions, :final todos, :final unread) => [
        InboxCounts(profileId: profileId, questions: questions, todos: todos, unread: unread),
      ],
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
      SesoriTuiToastShow() => const <InboxCounts>[],
    },
  );

  /// [profileId]'s waiting question pages and To-dos, and the newest slice of
  /// its settled ones.
  Future<ApiResponse<SesoriInbox>> loadInbox({required String profileId}) =>
      _api.getInbox(profileId: profileId, settledLimit: _settledSlice);

  /// The next slice of [profileId]'s settled pages, older than [before].
  Future<ApiResponse<SesoriInboxSettledPages>> loadOlderPages({required String profileId, required String before}) =>
      _api.getSettledPages(profileId: profileId, before: before, limit: _settledSlice);

  /// The next slice of [profileId]'s settled To-dos, older than [before].
  Future<ApiResponse<SesoriInboxSettledTodos>> loadOlderTodos({required String profileId, required String before}) =>
      _api.getSettledTodos(profileId: profileId, before: before, limit: _settledSlice);

  /// Page [pageId] in [profileId]'s inbox, or null when it has none, and
  /// whether the bridge keeps read state. A settled page older than the
  /// inbox's newest slice and no longer handed over is found in the older
  /// slices, as "Show older" lists them.
  Future<ApiResponse<InboxPageFound?>> findPage({required String profileId, required String pageId}) async {
    final List<SesoriInboxPage> pages;
    final String? older;
    final bool tracksRead;
    switch (await loadInbox(profileId: profileId)) {
      case SuccessResponse(:final data):
        pages = [...data.pages, ...?data.handedOverPages];
        older = data.olderPages;
        tracksRead = data.unread != null;
      case ErrorResponse(:final error):
        return ApiResponse.error(error);
    }
    final entry = pages.where((page) => page.page.id == pageId).firstOrNull;
    if (entry != null) return ApiResponse.success((page: entry, tracksRead: tracksRead));
    if (older == null) return ApiResponse.success(null);
    return switch (await findOlderPage(profileId: profileId, pageId: pageId, before: older)) {
      SuccessResponse(data: final page?) => ApiResponse.success((page: page, tracksRead: tracksRead)),
      SuccessResponse() => ApiResponse.success(null),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }

  /// The settled page [pageId] in the slices of [profileId]'s pages older than
  /// [before], or null when none has it.
  Future<ApiResponse<SesoriInboxPage?>> findOlderPage({
    required String profileId,
    required String pageId,
    required String before,
  }) => _findOlder(
    before: before,
    isIt: (page) => page.page.id == pageId,
    load: ({required before}) async => switch (await loadOlderPages(profileId: profileId, before: before)) {
      SuccessResponse(:final data) => ApiResponse.success((items: data.pages, older: data.older)),
      ErrorResponse(:final error) => ApiResponse.error(error),
    },
  );

  /// The settled To-do [todoId] in the slices of [profileId]'s To-dos older
  /// than [before], or null when none has it.
  Future<ApiResponse<SesoriInboxTodo?>> findOlderTodo({
    required String profileId,
    required String todoId,
    required String before,
  }) => _findOlder(
    before: before,
    isIt: (todo) => todo.id == todoId,
    load: ({required before}) async => switch (await loadOlderTodos(profileId: profileId, before: before)) {
      SuccessResponse(:final data) => ApiResponse.success((items: data.todos, older: data.older)),
      ErrorResponse(:final error) => ApiResponse.error(error),
    },
  );

  Future<ApiResponse<T?>> _findOlder<T>({
    required String before,
    required bool Function(T item) isIt,
    required Future<ApiResponse<({List<T> items, String? older})>> Function({required String before}) load,
  }) async {
    String? older = before;
    while (older != null) {
      switch (await load(before: older)) {
        case SuccessResponse(:final data):
          final found = data.items.where(isIt).firstOrNull;
          if (found != null) return ApiResponse.success(found);
          older = data.older;
        case ErrorResponse(:final error):
          return ApiResponse.error(error);
      }
    }
    return ApiResponse.success(null);
  }

  /// Stops Sesori adding questions to page [pageId], which the user opened.
  Future<ApiResponse<SuccessEmptyResponse>> openPage({required OnlyComputer computer, required String pageId}) =>
      _api.openPage(
        computer: computer,
        request: OpenInboxPageRequest(pageId: pageId),
      );

  /// The user's answers to page [pageId] as of [revision], the page's
  /// revision when the user loaded it; some answers may be missing.
  Future<ApiResponse<PageSubmitResult>> submitPage({
    required OnlyComputer computer,
    required String pageId,
    required int revision,
    required List<PageAnswer> answers,
    required String? note,
  }) => _api.submitPage(
    request: SubmitInboxPageRequest(pageId: pageId, revision: revision, answers: answers, note: note),
    computer: computer,
  );

  /// The user rejects the whole page [pageId], with an optional [note] for
  /// Sesori, instead of answering it.
  Future<ApiResponse<PageSubmitResult>> rejectPage({
    required OnlyComputer computer,
    required String pageId,
    required String? note,
  }) => _api.rejectPage(
    request: RejectInboxPageRequest(pageId: pageId, note: note),
    computer: computer,
  );

  /// Sends page [pageId], as of [revision], back to Sesori without ending it:
  /// to refine with a [note] and no [answers], or with some of its answers.
  Future<ApiResponse<PageSubmitResult>> returnPage({
    required OnlyComputer computer,
    required String pageId,
    required int revision,
    required List<PageAnswer> answers,
    required String? note,
  }) => _api.returnPage(
    request: ReturnInboxPageRequest(pageId: pageId, revision: revision, answers: answers, note: note),
    computer: computer,
  );

  Future<ApiResponse<TodoSettleResult>> settleTodo({
    required OnlyComputer computer,
    required String todoId,
    required SesoriTodoOutcome outcome,
  }) => _api.settleTodo(
    computer: computer,
    request: SettleTodoRequest(todoId: todoId, outcome: outcome),
  );

  /// Answers the open approval To-do [todoId] with the user's [decision];
  /// [allowFor] is how long an allowForTime one allows, null with every other.
  Future<ApiResponse<TodoSettleResult>> answerApproval({
    required OnlyComputer computer,
    required String todoId,
    required SesoriApprovalDecision decision,
    required Duration? allowFor,
  }) => _api.answerApproval(
    computer: computer,
    request: AnswerApprovalRequest(
      todoId: todoId,
      decision: decision,
      allowForSeconds: allowFor?.inSeconds,
      note: null,
      key: null,
      attemptId: null,
    ),
    timeout: _answerTimeout,
  );

  /// Allows the open MCP server setup request [todoId], with the [key] the
  /// server needs, if any: the computer tries the server first. Sent once; the
  /// key goes nowhere else.
  Future<McpServerSetupOutcome> allowSetup({
    required OnlyComputer computer,
    required String todoId,
    required String? note,
    required String? key,
    required String attemptId,
  }) => _answerSetup(
    computer: computer,
    request: AnswerApprovalRequest(
      todoId: todoId,
      decision: SesoriApprovalDecision.approve,
      allowForSeconds: null,
      note: note,
      key: key,
      attemptId: attemptId,
    ),
    timeout: _setupTryTimeout,
  );

  /// Declines the open MCP server setup request [todoId].
  Future<McpServerSetupOutcome> declineSetup({
    required OnlyComputer computer,
    required String todoId,
    required String? note,
  }) => _answerSetup(
    computer: computer,
    request: AnswerApprovalRequest(
      todoId: todoId,
      decision: SesoriApprovalDecision.deny,
      allowForSeconds: null,
      note: note,
      key: null,
      attemptId: null,
    ),
    timeout: _answerTimeout,
  );

  Future<McpServerSetupOutcome> _answerSetup({
    required OnlyComputer computer,
    required AnswerApprovalRequest request,
    required Duration timeout,
  }) async {
    switch (await _api.answerApproval(computer: computer, request: request, timeout: timeout)) {
      case SuccessResponse(data: TodoSettleAccepted()):
        return const McpServerSetupAnswered();
      case SuccessResponse(data: TodoSettleAlreadySettled()):
        return const McpServerSetupNotOpen();
      case SuccessResponse(data: TodoSettleTryFailed(:final problem)):
        return McpServerSetupTryFailed(problem: problem);
      case SuccessResponse(data: TodoSettleUnknown()):
        logw("The bridge answered setup request ${request.todoId} in a way this app doesn't know");
        return const McpServerSetupUnconfirmed();
      case ErrorResponse(:final NonSuccessCodeError error):
        logw("The bridge refused the answer to setup request ${request.todoId}", error);
        return const McpServerSetupTryFailed(problem: AddedMcpServerProblem.unknown);
      case ErrorResponse(:final error):
        logw("The answer to setup request ${request.todoId} was not confirmed", error);
        return const McpServerSetupUnconfirmed();
    }
  }

  /// Asks Sesori [question] about the open To-do [todoId], replacing any
  /// earlier question and its answer.
  Future<ApiResponse<TodoSettleResult>> askTodo({
    required OnlyComputer computer,
    required String todoId,
    required String question,
  }) => _api.askTodo(
    computer: computer,
    request: AskTodoRequest(todoId: todoId, question: question),
  );

  /// Marks the [kind] item [id] read, or unread when [read] is false, on
  /// every surface. Only a bridge that keeps read state has the route.
  Future<ApiResponse<SuccessEmptyResponse>> setRead({
    required OnlyComputer computer,
    required SesoriInboxItemKind kind,
    required String id,
    required bool read,
  }) => _api.setItemRead(
    computer: computer,
    request: SetInboxItemReadRequest(kind: kind, id: id, read: read),
  );

  /// Puts the [kind] item [id] away until [until], when it comes back unread
  /// on every surface. Only a bridge that keeps read state has the route.
  Future<ApiResponse<SuccessEmptyResponse>> snooze({
    required OnlyComputer computer,
    required SesoriInboxItemKind kind,
    required String id,
    required DateTime until,
  }) => _api.snoozeItem(
    computer: computer,
    request: SnoozeInboxItemRequest(kind: kind, id: id, until: until.millisecondsSinceEpoch),
  );

  /// How many of [profileId]'s question pages and To-dos wait for the user.
  /// One handed back to Sesori does not, though it is not settled either.
  Future<ApiResponse<InboxCounts>> loadCounts({required String profileId}) async {
    return switch (await loadInbox(profileId: profileId)) {
      SuccessResponse(:final data) => ApiResponse.success(
        InboxCounts(
          profileId: profileId,
          questions: data.pages
              .where((page) => page.state is SesoriInboxPagePending && page.handedOverAt == null)
              .length,
          todos: data.todos
              .where(
                (todo) =>
                    todo.state is SesoriInboxTodoOpen &&
                    todo.handedOverAt == null &&
                    InboxTodoPlacement.of(kind: todo.kind).counts,
              )
              .length,
          unread: data.unread,
        ),
      ),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }
}
