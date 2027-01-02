import "dart:async";

import "package:bloc/bloc.dart";
import "package:meta/meta.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/request_computer.dart";
import "../../foundation/models/file_reference/file_reference.dart";
import "../../foundation/models/product_analytics/product_analytics_event.dart";
import "../../logging/logging.dart";
import "../../platform/notification_canceller.dart";
import "../../repositories/inbox_repository.dart";
import "../../repositories/models/analytics_delivery_result.dart";
import "../../repositories/models/inbox_counts.dart";
import "../../repositories/page_draft_repository.dart";
import "../../repositories/todo_note_draft_repository.dart";
import "../../services/file_reference_open_service.dart";
import "../../services/models/file_reference_open_outcome.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/product_analytics_service.dart";
import "../../services/sesori_profile_service.dart";
import "../voice_fields/voice_field_id.dart";
import "../voice_fields/voice_round.dart";
import "inbox_snooze_choice.dart";
import "inbox_state.dart";
import "sesori_opening_card.dart";

/// The open profile's Questions and To-dos. It loads them again whenever the
/// bridge says they changed, on every connect, and when another profile
/// opens. One-tap answers and To-do outcomes are sent from here; full pages
/// open in their own [QuestionPageSource].
class InboxCubit({
  required final SesoriProfileService _profileService,
  required final InboxRepository _inboxRepository,
  required final ConnectionService _connectionService,
  required final ProductAnalyticsService _productAnalyticsService,
  required final TodoNoteDraftRepository _noteDrafts,
  required final PageDraftRepository _pageDrafts,
  required final FileReferenceOpenService _fileReferenceOpener,
  required final FailureReporter _failureReporter,
  required final NotificationCanceller _notificationCanceller,
  @visibleForTesting final ClockProvider _clock = const ClockProvider(),
}) extends Cubit<InboxState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<InboxCounts> _countsSubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;

  /// The profile shown, or null while the computer has no open profile.
  SesoriProfileSelection? _profile;

  /// The computer the lists shown are from.
  OnlyComputer get computer => switch (_profile) {
    SesoriProfileSelection(:final bridgeId) => OnlyComputer(bridgeId: bridgeId),
    null => _connectionService.currentComputer,
  };

  /// The items with a read or snooze change on its way to the bridge.
  final Set<(SesoriInboxItemKind, String)> _changingItems = {};

  /// The To-dos whose read on opening is on its way. Mark as unread waits for
  /// it, so the read's rollback can't restore a stamp the user replaced; a
  /// snooze sets another field and goes ahead.
  final Set<String> _readingTodos = {};

  /// The lists each load landed, or null for one that failed while connected,
  /// with lists shown that hide it.
  final StreamController<InboxLoaded?> _landed = StreamController.broadcast();

  /// The notifications the last load found dealt with, so the next one clears
  /// only what is new.
  Set<int> _clearedNotifications = {};

  /// Bumped by every load, so only the newest one lands.
  int _loads = 0;

  /// The list chosen while the shown profile's lists still loaded, shown once
  /// they land.
  InboxFilter? _pendingFilter;

  /// Pages marked for the chat's opening that can't show there, reported once each.
  final Set<String> _reportedOpeningPages = {};

  /// Take the words spoken for a To-do's note, by its id, until it closes.
  final Map<String, VoiceSurface> _noteSurfaces = {};

  /// The boxes on screen that show a To-do's note, by its id.
  final Map<String, SpokenWordsInserter> _noteBoxes = {};

  this : super(const InboxState.loading()) {
    _computerSubscription = _profileService.computer.listen(_onComputer);
    _countsSubscription = _inboxRepository.countChanges
        .where((counts) => counts.profileId == _profile?.profileId)
        .listen((_) => unawaited(_load()));
    _statusSubscription = _connectionService.status.skip(1).listen(_onStatus);
  }

  void _onStatus(ConnectionStatus status) {
    switch (status) {
      case ConnectionConnected():
        // Changes made while the app was away are not replayed, and a
        // notification may have arrived meanwhile for an item cleared before.
        _clearedNotifications = {};
        unawaited(_load());
      case ConnectionReconnecting():
        // A first load can fail just before the reconnect starts, such as when
        // a notification tap opens another profile before the app resumes.
        if (_profile != null && state is InboxLoadFailed) emit(const InboxState.loading());
      case ConnectionLost() || ConnectionBridgeOffline() || ConnectionDisconnected():
        // No connect is on its way to end a first load that waits for one.
        if (_profile != null && state is InboxLoading) emit(const InboxState.loadFailed());
    }
  }

  /// Loads the lists again, such as after a failed first load or once a page
  /// the user opened closes.
  Future<void> refresh() async {
    if (state is InboxLoadFailed) emit(const InboxState.loading());
    await _load();
  }

  /// Shows [filter]'s list. A choice made while the lists still load is kept
  /// for when they land.
  void showFilter({required InboxFilter filter}) {
    if (state is! InboxLoaded) _pendingFilter = filter;
    _update(change: (loaded) => loaded.copyWith(filter: filter));
  }

  /// Shows only the items [itemFilter] matches, in every list.
  void filterItems({required InboxItemFilter itemFilter}) =>
      _update(change: (loaded) => loaded.copyWith(itemFilter: itemFilter));

  /// Loads the next slice of [list], one of the two Done shows as one.
  Future<void> showOlder({required InboxDoneList list}) async {
    final profile = _profile;
    final current = state;
    if (profile == null || current is! InboxLoaded) return;
    final profileId = profile.profileId;
    final cursor = switch (_olderOf(loaded: current, list: list)) {
      InboxOlderAvailable(:final cursor) || InboxOlderFailed(:final cursor) => cursor,
      InboxOlderNone() || InboxOlderLoading() => null,
    };
    if (cursor == null) return;
    emit(
      _withOlder(
        loaded: current,
        list: list,
        older: InboxOlder.loading(cursor: cursor),
      ),
    );
    // The slice, added to the list it continues; null when it failed.
    InboxLoaded Function(InboxLoaded loaded)? append;
    switch (list) {
      case InboxDoneList.pages:
        switch (await _inboxRepository.loadOlderPages(profileId: profileId, before: cursor)) {
          case SuccessResponse(:final data):
            append = (loaded) => loaded.copyWith(
              answeredPages: _newestFirst(
                items: [...loaded.answeredPages, ...data.pages],
                idOf: (page) => page.page.id,
                settledAtOf: (page) => InboxOpenPage(page: page).settledAt,
              ),
              olderPages: InboxOlder.of(cursor: data.older),
            );
          case ErrorResponse(:final error):
            logw("Could not load older settled pages of Sesori profile $profileId", error);
        }
      case InboxDoneList.todos:
        switch (await _inboxRepository.loadOlderTodos(profileId: profileId, before: cursor)) {
          case SuccessResponse(:final data):
            append = (loaded) => loaded.copyWith(
              settledTodos: _newestFirst(
                items: [...loaded.settledTodos, ...data.todos],
                idOf: (todo) => todo.id,
                settledAtOf: (todo) => InboxOpenTodo(todo: todo).settledAt,
              ),
              olderTodos: InboxOlder.of(cursor: data.older),
            );
          case ErrorResponse(:final error):
            logw("Could not load older settled To-dos of Sesori profile $profileId", error);
        }
    }
    // A slice for a profile or computer no longer shown never lands.
    if (isClosed || _profile != profile) return;
    _update(
      change: (loaded) {
        // A reload or a profile switch that landed meanwhile decided where
        // the list continues; this slice no longer follows on from it.
        if (_olderOf(loaded: loaded, list: list) != InboxOlder.loading(cursor: cursor)) return loaded;
        return append?.call(loaded) ??
            _withOlder(
              loaded: loaded,
              list: list,
              older: InboxOlder.failed(cursor: cursor),
            );
      },
    );
  }

  /// The [kind] item [id] of a tapped notification, as the bridge has it now:
  /// the lists shown can be older than the notification. While they can't
  /// load, this waits for the connect or Retry that brings them. A settled item
  /// past the newest slice is looked for in the older ones. Null once this
  /// cubit closes.
  Future<InboxItemLookup?> findItem({required SesoriInboxItemKind kind, required String id}) async {
    final landed = _landed.stream.take(1).toList();
    unawaited(refresh());
    final landings = await landed;
    final profileId = _profile?.profileId;
    if (landings.isEmpty || profileId == null) return null;
    final loaded = landings.first;
    if (loaded == null) return const InboxItemLookupFailed();
    final ApiResponse<InboxOpenItem?> found;
    switch (kind) {
      case SesoriInboxItemKind.page:
        final page = [...loaded.waitingPages, ?loaded.settledPageById(id: id)].where((page) => page.page.id == id);
        if (page.firstOrNull case final page?) return InboxItemFound(item: InboxOpenPage(page: page));
        final before = _cursorOf(older: loaded.olderPages);
        if (before == null) return const InboxItemGone();
        found = switch (await _inboxRepository.findOlderPage(profileId: profileId, pageId: id, before: before)) {
          SuccessResponse(data: final page?) => ApiResponse.success(InboxOpenPage(page: page)),
          SuccessResponse() => ApiResponse.success(null),
          ErrorResponse(:final error) => ApiResponse.error(error),
        };
      case SesoriInboxItemKind.todo:
        if (loaded.todoById(id: id) case final todo?) return InboxItemFound(item: InboxOpenTodo(todo: todo));
        final before = _cursorOf(older: loaded.olderTodos);
        if (before == null) return const InboxItemGone();
        found = switch (await _inboxRepository.findOlderTodo(profileId: profileId, todoId: id, before: before)) {
          SuccessResponse(data: final todo?) => ApiResponse.success(InboxOpenTodo(todo: todo)),
          SuccessResponse() => ApiResponse.success(null),
          ErrorResponse(:final error) => ApiResponse.error(error),
        };
      case SesoriInboxItemKind.unknown:
        return const InboxItemGone();
    }
    switch (found) {
      case SuccessResponse(data: final item?):
        return InboxItemFound(item: item);
      case SuccessResponse():
        return const InboxItemGone();
      case ErrorResponse(:final error):
        logw("Could not look for ${kind.name} $id among the older settled items", error);
        return const InboxItemLookupFailed();
    }
  }

  /// The note written on To-do [todoId] and not yet sent.
  String? todoNote({required String todoId}) => _noteDrafts.get(todoId: todoId);

  void setTodoNote({required String todoId, required String note}) => _noteDrafts.save(todoId: todoId, note: note);

  /// The detail of To-do [todoId] opened, with its note in a box. Words spoken
  /// in an earlier opening don't go into this one.
  void attachTodoNote({required String todoId, required SpokenWordsInserter insertAtCursor}) {
    // This opening gets its own, which goes on with what was said for the last.
    _noteSurfaces.remove(todoId);
    _noteBoxes[todoId] = insertAtCursor;
  }

  void detachTodoNote({required String todoId, required SpokenWordsInserter insertAtCursor}) {
    if (_noteBoxes[todoId] == insertAtCursor) _noteBoxes.remove(todoId);
  }

  VoiceSurface todoVoiceSurface({required String todoId}) => _noteSurfaces[todoId] ??= VoiceSurface(
    item: todoId,
    take: _takeNoteWords,
    round: () => _todoRound(todoId: todoId),
  );

  VoiceRound? _todoRound({required String todoId}) {
    final current = state;
    if (current is! InboxLoaded) return null;
    final todo = current.todoById(id: todoId);
    return todo != null && todo.state is SesoriInboxTodoOpen ? VoiceRound.todo(updatedAt: todo.updatedAt) : null;
  }

  /// Puts [words] into the note of the To-do they were spoken for, or at the end
  /// of the unsent one after its detail closed.
  bool _takeNoteWords({required VoiceFieldId field, required String words}) {
    // Nothing tells any more whether the To-do still waits.
    if (isClosed) return false;
    final todoId = field.id;
    final inBox = _noteBoxes[todoId]?.call(kind: field.kind, id: todoId, words: words);
    // Text set in a box from there never reaches its own onChanged.
    setTodoNote(
      todoId: todoId,
      note:
          inBox ??
          appendSpokenWords(
            text: todoNote(todoId: todoId),
            words: words,
          ),
    );
    return true;
  }

  /// A To-do that closed can come back under its id, as a new one to the user.
  @override
  void onChange(Change<InboxState> change) {
    super.onChange(change);
    if (change.nextState case final InboxLoaded loaded) {
      _noteSurfaces.removeWhere((todoId, surface) {
        if (loaded.todoById(id: todoId)?.state is SesoriInboxTodoOpen) return false;
        surface.close();
        return true;
      });
    }
  }

  /// Drops the unsent note of To-do [todoId], which is open on screen, once the
  /// lists hold it as closed: it isn't there should the To-do come back.
  /// Without that knowledge it stays, because the user may still be typing.
  void dropClosedTodoNote({required String todoId}) {
    if (state case final InboxLoaded loaded) {
      final todo = loaded.todoById(id: todoId);
      if (todo != null && InboxOpenTodo(todo: todo).settledAt != null) _noteDrafts.remove(todoId: todoId);
    }
  }

  /// Marks To-do [todoId] done, with the user's optional [note]; a blank one
  /// is none.
  Future<TodoOutcomeResult> markDone({required String todoId, required String note}) {
    final trimmed = note.trim().isEmpty ? null : note.trim();
    return _settle(
      todoId: todoId,
      send: () => _inboxRepository.settleTodo(
        computer: computer,
        todoId: todoId,
        outcome: SesoriTodoOutcome.done(note: trimmed),
      ),
      settledState: ({required settledAt}) => SesoriInboxTodoState.done(note: trimmed, settledAt: settledAt),
      kind: TodoOutcomeKind.done,
      analyticsOutcome: AnalyticsInboxTodoOutcome.done,
    );
  }

  /// Tells Sesori the user rejected To-do [todoId], with their optional
  /// [note], empty when they left none. The wire still calls it "can't do".
  Future<TodoOutcomeResult> reject({required String todoId, required String note}) => _settle(
    todoId: todoId,
    send: () => _inboxRepository.settleTodo(
      computer: computer,
      todoId: todoId,
      outcome: SesoriTodoOutcome.cantDo(note: note.trim()),
    ),
    settledState: ({required settledAt}) => SesoriInboxTodoState.cantDo(note: note.trim(), settledAt: settledAt),
    kind: TodoOutcomeKind.reject,
    analyticsOutcome: AnalyticsInboxTodoOutcome.dismissed,
  );

  /// Answers the approval To-do [todoId]. The bridge closes an approved one
  /// as done and a denied one as "can't do", as shown here until the reload.
  /// [allowFor] is as in [InboxRepository.answerApproval].
  Future<TodoOutcomeResult> answerApproval({
    required String todoId,
    required SesoriApprovalDecision decision,
    required Duration? allowFor,
  }) {
    final (kind, approved) = switch (decision) {
      SesoriApprovalDecision.approve => (TodoOutcomeKind.approve, true),
      SesoriApprovalDecision.allowForTime => (TodoOutcomeKind.allowForTime, true),
      SesoriApprovalDecision.alwaysAllow => (TodoOutcomeKind.alwaysAllow, true),
      SesoriApprovalDecision.deny || SesoriApprovalDecision.unknown => (TodoOutcomeKind.deny, false),
    };
    return _settle(
      todoId: todoId,
      send: () =>
          _inboxRepository.answerApproval(computer: computer, todoId: todoId, decision: decision, allowFor: allowFor),
      settledState: ({required settledAt}) => approved
          ? SesoriInboxTodoState.done(note: null, settledAt: settledAt)
          : SesoriInboxTodoState.cantDo(note: "", settledAt: settledAt),
      kind: kind,
      // Approvals are not To-do outcomes Sesori asked for, so they are not
      // reported as such.
      analyticsOutcome: null,
    );
  }

  /// Whether the To-do is still in the lists shown, and so on [computer], with
  /// nothing on its way: one opened before the app moved to another computer is not.
  bool _canSend({required InboxLoaded loaded, required String todoId}) =>
      loaded.todoById(id: todoId) != null && loaded.todoOutcomes[todoId] is! InboxSending;

  Future<TodoOutcomeResult> _settle({
    required String todoId,
    required Future<ApiResponse<TodoSettleResult>> Function() send,

    /// How the To-do shows as settled here until the next load.
    required SesoriInboxTodoState Function({required int settledAt}) settledState,
    required TodoOutcomeKind kind,
    required AnalyticsInboxTodoOutcome? analyticsOutcome,
  }) async {
    final current = state;
    if (current is! InboxLoaded || !_canSend(loaded: current, todoId: todoId)) return TodoOutcomeResult.failed;
    final sending = InboxSending(choice: kind);
    emit(current.copyWith(todoOutcomes: {...current.todoOutcomes, todoId: sending}));
    final unsent = _noteDrafts.get(todoId: todoId);
    _noteDrafts.sendStarted(todoId: todoId);
    final response = await send();
    // Also before the disposal check: a closed To-do's note is no draft anymore,
    // unless the To-do came back and the user wrote a new one meanwhile.
    if (response case SuccessResponse(data: TodoSettleAccepted() || TodoSettleAlreadySettled())) {
      _noteDrafts.sendAnswered(todoId: todoId);
      if (_noteDrafts.get(todoId: todoId) == unsent) _noteDrafts.remove(todoId: todoId);
    }
    // Reported before the disposal check: an accepted outcome counts even when the user left the screen.
    if ((response, analyticsOutcome) case (SuccessResponse(data: TodoSettleAccepted()), final analyticsOutcome?)) {
      _report(event: ProductAnalyticsEvent.inboxTodoFinished(outcome: analyticsOutcome));
    }
    if (isClosed) return TodoOutcomeResult.failed;
    switch (response) {
      case SuccessResponse(data: TodoSettleAccepted()):
        final settledAt = DateTime.now().millisecondsSinceEpoch;
        _update(
          change: (loaded) {
            // A reload saw it closed since, and it may be open again: the next one tells.
            if (!identical(loaded.todoOutcomes[todoId], sending)) return loaded;
            // A reload that landed first may already hold it as settled; it shows once.
            final settledOthers = [
              for (final todo in loaded.settledTodos)
                if (todo.id != todoId) todo,
            ];
            return loaded.copyWith(
              openTodos: [
                for (final todo in loaded.openTodos)
                  if (todo.id != todoId) todo,
              ],
              settledTodos: switch (loaded.todoById(id: todoId)) {
                final todo? => [todo.copyWith(state: settledState(settledAt: settledAt)), ...settledOthers],
                null => loaded.settledTodos,
              },
              // Straight to With Sesori, where the reload shows it too.
              handedOverTodos: switch (loaded.todoById(id: todoId)) {
                final todo? when loaded.handsOver && _isHandedOver(kind: todo.kind) => [
                  todo.copyWith(
                    state: settledState(settledAt: settledAt),
                    handedOverAt: settledAt,
                  ),
                  for (final other in loaded.handedOverTodos)
                    if (other.id != todoId) other,
                ],
                _ => loaded.handedOverTodos,
              },
              todoOutcomes: _without(map: loaded.todoOutcomes, id: todoId),
            );
          },
        );
        unawaited(_load());
        return TodoOutcomeResult.sent;
      case SuccessResponse(data: TodoSettleAlreadySettled()):
        // Sesori, or another surface, closed it first. The To-do stays as it
        // is, its outcome waiting, until the reload brings how it closed.
        logi("Sesori's To-do $todoId was already settled when the user's outcome reached it");
        await _load();
        if (isClosed) return TodoOutcomeResult.alreadySettled;
        _update(
          change: (loaded) => loaded.copyWith(
            todoOutcomes: _without(map: loaded.todoOutcomes, id: todoId),
          ),
        );
        return TodoOutcomeResult.alreadySettled;
      case SuccessResponse(data: TodoSettleUnknown() || TodoSettleTryFailed()):
        logw("Sesori's To-do $todoId was settled with a result this app doesn't know");
      case ErrorResponse(:final error):
        logw("Could not settle Sesori's To-do $todoId", error);
    }
    _update(
      change: (loaded) => loaded.copyWith(
        todoOutcomes: {
          ...loaded.todoOutcomes,
          todoId: InboxSendFailed(choice: kind),
        },
      ),
    );
    unawaited(_load());
    return TodoOutcomeResult.failed;
  }

  /// Sends the open To-do [todoId] back to Sesori to refine, with the
  /// user's optional [note], empty when they left none. It replaces any
  /// earlier request and its answer, and the To-do stays open. The wire still
  /// calls it a question.
  Future<TodoRefineResult> refine({required String todoId, required String note}) async {
    final current = state;
    if (current is! InboxLoaded || !_canSend(loaded: current, todoId: todoId)) return TodoRefineResult.failed;
    emit(
      current.copyWith(
        todoOutcomes: {
          ...current.todoOutcomes,
          todoId: const InboxSending(choice: TodoOutcomeKind.refine),
        },
      ),
    );
    final question = note.trim();
    // The request it replaces, so an answer to that one never passes for one to this.
    final previous = current.todoById(id: todoId)?.question;
    final unsent = _noteDrafts.get(todoId: todoId);
    _noteDrafts.sendStarted(todoId: todoId);
    final response = await _inboxRepository.askTodo(computer: computer, todoId: todoId, question: question);
    if (response case SuccessResponse(data: TodoSettleAccepted() || TodoSettleAlreadySettled())) {
      _noteDrafts.sendAnswered(todoId: todoId);
    }
    // Reported before the disposal check: an accepted request counts even when the user left the screen.
    if (response case SuccessResponse(data: TodoSettleAccepted())) {
      _report(event: const ProductAnalyticsEvent.inboxTodoRefineRequested());
      // A sign-in To-do's request for help sends a text of its own, which leaves the user's note unsent.
      if (_noteDrafts.get(todoId: todoId)?.trim() == question) _noteDrafts.remove(todoId: todoId);
    }
    if (response case SuccessResponse(data: TodoSettleAlreadySettled())) {
      if (_noteDrafts.get(todoId: todoId) == unsent) _noteDrafts.remove(todoId: todoId);
    }
    if (isClosed) return TodoRefineResult.failed;
    final result = switch (response) {
      SuccessResponse(data: TodoSettleAccepted()) => TodoRefineResult.sent,
      SuccessResponse(data: TodoSettleAlreadySettled()) => TodoRefineResult.settled,
      SuccessResponse(data: TodoSettleUnknown() || TodoSettleTryFailed()) => TodoRefineResult.failed,
      ErrorResponse() => TodoRefineResult.failed,
    };
    _update(
      change: (loaded) => loaded.copyWith(
        todoOutcomes: switch (result) {
          TodoRefineResult.failed => {
            ...loaded.todoOutcomes,
            todoId: const InboxSendFailed(choice: TodoOutcomeKind.refine),
          },
          TodoRefineResult.sent || TodoRefineResult.settled => _without(map: loaded.todoOutcomes, id: todoId),
        },
      ),
    );
    switch (result) {
      case TodoRefineResult.sent:
        final askedAt = DateTime.now().millisecondsSinceEpoch;
        _update(
          change: (loaded) => loaded.copyWith(
            openTodos: [
              for (final todo in loaded.openTodos)
                if (todo.id != todoId)
                  todo
                // A reload that landed first may already hold Sesori's answer to it:
                // an answer the To-do didn't have before this request.
                else if (todo.question case final SesoriInboxTodoQuestionAnswered answered
                    when answered.question == question && answered != previous)
                  todo
                else
                  todo.copyWith(
                    question: SesoriInboxTodoQuestion.asked(question: question, askedAt: askedAt),
                  ),
            ],
          ),
        );
      case TodoRefineResult.settled:
        logi("Sesori's To-do $todoId was settled before the user's refine request reached it");
      case TodoRefineResult.failed:
        if (response case ErrorResponse(:final error)) {
          logw("Could not send Sesori's To-do $todoId back to refine", error);
        } else {
          logw("Sending Sesori's To-do $todoId back to refine got a result this app doesn't know");
        }
    }
    unawaited(_load());
    return result;
  }

  void _onComputer(SesoriComputerState computer) {
    final profile = switch (computer) {
      SesoriComputerReady(:final bridgeId, :final openProfile) => SesoriProfileSelection(
        bridgeId: bridgeId,
        profileId: openProfile.id,
      ),
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerNotSetUp() => null,
    };
    if (profile == _profile) return;
    _profile = profile;
    _pendingFilter = null;
    emit(const InboxState.loading());
    // Without an open profile there is nothing to list, and a load still on
    // its way belongs to the profile that closed.
    if (profile == null) {
      _loads++;
      return;
    }
    unawaited(_load());
  }

  Future<void> _load() async {
    final profile = _profile;
    if (profile == null) return;
    final load = ++_loads;
    final response = await _inboxRepository.loadInbox(profileId: profile.profileId);
    if (isClosed || load != _loads) return;
    switch (response) {
      case SuccessResponse(:final data):
        _dropClosedDrafts(inbox: data);
        final loaded = _loaded(inbox: data, previous: state, chosenFilter: _pendingFilter);
        _pendingFilter = null;
        emit(loaded);
        _landed.add(loaded);
        _reportInvalidOpeningPages(pages: loaded.waitingPages);
        _clearNotifications(inbox: data);
      case ErrorResponse(:final error):
        logw("Could not load the inbox of Sesori profile ${profile.profileId}", error);
        final showsLists = state is InboxLoaded;
        switch (_connectionService.status.value) {
          case ConnectionConnected():
            if (showsLists) {
              _landed.add(null);
            } else {
              emit(const InboxState.loadFailed());
            }
          case ConnectionReconnecting():
            // The connect brings the next load, so a first one keeps loading.
            break;
          case ConnectionLost() || ConnectionBridgeOffline() || ConnectionDisconnected():
            if (!showsLists) emit(const InboxState.loadFailed());
        }
    }
  }

  /// Clears the notifications of the items in [inbox] that don't ask for the
  /// user now: settled, sent to Sesori or snoozed. The bridge's silent push
  /// does the same sooner, but a phone can delay or drop it.
  void _clearNotifications({required SesoriInbox inbox}) {
    final items = <(InboxOpenItem, int?)>[
      for (final page in [...inbox.pages, ...?inbox.handedOverPages]) (InboxOpenPage(page: page), page.notificationId),
      for (final todo in [...inbox.todos, ...?inbox.handedOverTodos]) (InboxOpenTodo(todo: todo), todo.notificationId),
    ];
    final handled = {
      for (final (item, notificationId) in items)
        if (item.settledAt != null || item.handedOverAt != null || item.snoozedUntil != null) ...{
          // On iOS the number of the filing is also that of the app's own banner.
          inboxNotificationId(itemId: item.id, announcedAt: null),
          ?notificationId,
        },
    };
    for (final notificationId in handled.difference(_clearedNotifications)) {
      unawaited(_notificationCanceller.cancelForInboxItem(notificationId: notificationId));
    }
    _clearedNotifications = handled;
  }

  /// What is unsent for an item closed meanwhile, such as on another device, is
  /// no draft anymore. One that is still with Sesori can come back, so it keeps
  /// its draft, as does one open here or with an outcome sending or failed.
  void _dropClosedDrafts({required SesoriInbox inbox}) {
    bool isClosedForGood(InboxOpenItem item) => item.settledAt != null && item.handedOverAt == null;
    _pageDrafts.removeClosed(
      requestIds: {
        for (final page in inbox.pages)
          if (isClosedForGood(InboxOpenPage(page: page))) page.page.id,
      },
    );
    _noteDrafts.removeClosed(
      todoIds: {
        for (final todo in inbox.todos)
          if (isClosedForGood(InboxOpenTodo(todo: todo)) && !_noteBoxes.containsKey(todo.id)) todo.id,
      },
    );
  }

  /// A page marked for the opening that isn't a one-tap question stays in the
  /// Inbox; the bridge that filed it has a bug, so it is reported once.
  void _reportInvalidOpeningPages({required List<SesoriInboxPage> pages}) {
    for (final page in pages) {
      if (sesoriOpeningCardOf(page: page) case SesoriOpeningCardInvalid(:final reason)) {
        reportInvalidOpeningPage(pageId: page.page.id, opening: page.opening, reason: reason);
      }
    }
  }

  /// Reports, once per page, that page [pageId], marked [opening] for the
  /// chat's opening, can't show there as a card and stays in the Inbox, such
  /// as a revision opened from the card that is no longer one choice.
  void reportInvalidOpeningPage({
    required String pageId,
    required SesoriOpeningPage? opening,
    required String reason,
  }) {
    if (!_reportedOpeningPages.add(pageId)) return;
    final error = StateError("Opening page $pageId (${opening.toString()}) can't show as a card: $reason");
    loge("Sesori opening page shown in the Inbox instead", error);
    unawaited(
      _failureReporter
          .recordFailure(
            error: error,
            stackTrace: StackTrace.current,
            uniqueIdentifier: "sesori_opening_page_invalid",
            fatal: false,
            reason: "Opening page can't show as a card",
            information: [reason, opening.toString()],
          )
          .catchError((Object error, StackTrace stackTrace) {
            logw("Failed to record an invalid opening page", error, stackTrace);
          }),
    );
  }

  /// Changes the shown lists. A send ends after the bridge answers, so a load
  /// started before it may still land; the load that follows every send
  /// brings the lists up to date.
  void _update({required InboxLoaded Function(InboxLoaded loaded) change}) {
    if (state case final InboxLoaded loaded) emit(change(loaded));
  }

  /// Best effort: a failed report never changes what the user sent.
  void _report({required ProductAnalyticsEvent event}) {
    unawaited(
      _productAnalyticsService
          .logEvent(event: event, occurredAtUtc: DateTime.now().toUtc())
          .then<void>((delivery) {
            if (delivery == AnalyticsDeliveryResult.failed && _productAnalyticsService.state.isActive) {
              logw("Failed to deliver ${event.wireName} analytics event");
            }
          })
          .catchError((Object error, StackTrace stackTrace) {
            logw("Failed to report ${event.wireName} analytics event", error, stackTrace);
          }),
    );
  }

  /// The user opened the To-do [todoId]: an unread open one is read from
  /// now on, here at once and on every surface once the bridge has it. An
  /// approval stays unread: it waits on the user until answered. Nothing
  /// happens with a bridge that keeps no read state.
  Future<void> markTodoRead({required String todoId}) async {
    final loaded = state;
    if (loaded is! InboxLoaded) return;
    final todo = loaded.openTodos.where((todo) => todo.id == todoId).firstOrNull;
    if (todo == null || todo.kind is SesoriInboxApproval || !loaded.isUnread(item: InboxOpenTodo(todo: todo))) return;
    final profileId = _profile?.profileId;
    final readAt = DateTime.now().millisecondsSinceEpoch;
    _setField(kind: SesoriInboxItemKind.todo, id: todoId, field: _ItemField.readAt, from: null, to: readAt);
    _readingTodos.add(todoId);
    final response = await _inboxRepository.setRead(
      computer: computer,
      kind: SesoriInboxItemKind.todo,
      id: todoId,
      read: true,
    );
    _readingTodos.remove(todoId);
    if (response case ErrorResponse(:final error)) {
      logw("Could not mark To-do $todoId read", error);
      if (isClosed) return;
      // Shows it unread again, as the bridge still has it, even when the
      // reload fails too, so the next open tries again. A later stamp or
      // another profile's lists are left alone.
      if (_profile?.profileId == profileId) {
        _setField(kind: SesoriInboxItemKind.todo, id: todoId, field: _ItemField.readAt, from: readAt, to: null);
      }
      unawaited(_load());
    }
  }

  /// The user marked [item] unread: here at once, and on every surface once
  /// the bridge has it.
  Future<InboxItemChangeResult> markUnread({required InboxOpenItem item}) async {
    if (item.kind == SesoriInboxItemKind.todo && _readingTodos.contains(item.id)) return InboxItemChangeResult.busy;
    return await _changeItem(
      item: item,
      field: _ItemField.readAt,
      to: null,
      send: () => _inboxRepository.setRead(computer: computer, kind: item.kind, id: item.id, read: false),
      action: "mark ${item.kind.name} ${item.id} unread",
    );
  }

  /// The user put [item] away until [choice]'s time, when the bridge brings
  /// it back unread.
  Future<InboxItemChangeResult> snooze({required InboxOpenItem item, required InboxSnoozeChoice choice}) {
    final until = choice.until(now: _clock());
    return _changeItem(
      item: item,
      field: _ItemField.snoozedUntil,
      to: until.millisecondsSinceEpoch,
      send: () => _inboxRepository.snooze(computer: computer, kind: item.kind, id: item.id, until: until),
      action: "snooze ${item.kind.name} ${item.id} until ${until.toString()}",
    );
  }

  /// Shows the item's [field] changed to [to] at once, then sends the
  /// change. A failed send puts back that field alone, unless it changed again
  /// since or another profile shows, and reloads what the bridge has. Undoing
  /// only its own field keeps a concurrent change, such as the read stamp of
  /// opening the item, from leaving this one shown. An item no longer waiting,
  /// or with a change still on its way, is left alone.
  Future<InboxItemChangeResult> _changeItem({
    required InboxOpenItem item,
    required _ItemField field,
    required int? to,
    required Future<ApiResponse<SuccessEmptyResponse>> Function() send,
    required String action,
  }) async {
    final shown = switch (state) {
      final InboxLoaded loaded => loaded.waitingItem(kind: item.kind, id: item.id),
      InboxLoading() || InboxLoadFailed() => null,
    };
    if (shown == null) return InboxItemChangeResult.gone;
    // ponytail: one change per item at a time, so a user's quick second
    // change is refused rather than queued; queue them if users hit this.
    final key = (item.kind, item.id);
    if (!_changingItems.add(key)) return InboxItemChangeResult.busy;
    try {
      final profileId = _profile?.profileId;
      final from = field.of(shown);
      _setField(kind: item.kind, id: item.id, field: field, from: from, to: to);
      switch (await send()) {
        case SuccessResponse():
          return InboxItemChangeResult.sent;
        case ErrorResponse(:final error):
          logw("Could not $action", error);
          if (isClosed) return InboxItemChangeResult.failed;
          if (_profile?.profileId == profileId) {
            _setField(kind: item.kind, id: item.id, field: field, from: to, to: from);
          }
          unawaited(_load());
          return InboxItemChangeResult.failed;
      }
    } finally {
      _changingItems.remove(key);
    }
  }

  /// Sets [field] of the waiting item [id] to [to], while it still holds
  /// [from]; the item's other fields stay as they are now.
  void _setField({
    required SesoriInboxItemKind kind,
    required String id,
    required _ItemField field,
    required int? from,
    required int? to,
  }) => _update(
    change: (loaded) => switch (kind) {
      SesoriInboxItemKind.page => loaded.copyWith(
        waitingPages: [
          for (final page in loaded.waitingPages)
            page.page.id == id && field.of(InboxOpenPage(page: page)) == from
                ? switch (field) {
                    _ItemField.readAt => page.copyWith(readAt: to),
                    _ItemField.snoozedUntil => page.copyWith(snoozedUntil: to),
                  }
                : page,
        ],
      ),
      SesoriInboxItemKind.todo => loaded.copyWith(
        openTodos: [
          for (final todo in loaded.openTodos)
            todo.id == id && field.of(InboxOpenTodo(todo: todo)) == from
                ? switch (field) {
                    _ItemField.readAt => todo.copyWith(readAt: to),
                    _ItemField.snoozedUntil => todo.copyWith(snoozedUntil: to),
                  }
                : todo,
        ],
      ),
      SesoriInboxItemKind.unknown => loaded,
    },
  );

  /// Opens the file [raw] names in a Question's or To-do's Markdown, which
  /// must be an absolute path: the lists have no directory to resolve a
  /// relative one against. Returns how it opened, or `null` when [raw] is not
  /// an absolute file path.
  Future<FileReferenceOpenOutcome?> openFileReference({required String raw, required OnlyComputer computer}) async {
    final reference = parseAbsoluteFileReference(raw: raw);
    if (reference == null) return null;
    return await _fileReferenceOpener.open(reference: reference, computer: computer);
  }

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _countsSubscription.cancel();
    await _statusSubscription.cancel();
    await _landed.close();
    await super.close();
  }
}

/// [inbox] in the order the lists show, keeping [previous]'s sends for the
/// items that still wait, its filter, or else [chosenFilter], its item filter,
/// and the older settled items it already showed.
InboxLoaded _loaded({
  required SesoriInbox inbox,
  required InboxState previous,
  required InboxFilter? chosenFilter,
}) {
  final handedOverPages = inbox.handedOverPages ?? const <SesoriInboxPage>[];
  final handedOverTodos = inbox.handedOverTodos ?? const <SesoriInboxTodo>[];
  // A page sent back is still pending, but no longer the user's.
  final handedOverPageIds = {for (final page in handedOverPages) page.page.id};
  final waitingPages = [
    for (final page in inbox.pages)
      if (page.state is SesoriInboxPagePending && !handedOverPageIds.contains(page.page.id)) page,
  ];
  // A To-do sent back to refine is still open, but no longer the user's.
  final handedOverTodoIds = {for (final todo in handedOverTodos) todo.id};
  final openTodos = [
    for (final todo in inbox.todos)
      if (todo.state is SesoriInboxTodoOpen && !handedOverTodoIds.contains(todo.id)) todo,
  ];
  final openTodoIds = {for (final todo in openTodos) todo.id};
  final shown = switch (previous) {
    final InboxLoaded loaded => loaded,
    InboxLoading() || InboxLoadFailed() => null,
  };
  final (answeredPages, olderPages) = _settledAfterReload(
    fresh: [
      for (final page in inbox.pages)
        if (InboxOpenPage(page: page).settledAt != null) page,
    ],
    freshOlder: inbox.olderPages,
    shown: shown?.answeredPages,
    shownOlder: shown?.olderPages,
    waiting: {for (final page in waitingPages) page.page.id},
    idOf: (page) => page.page.id,
    settledAtOf: (page) => InboxOpenPage(page: page).settledAt,
  );
  final (settledTodos, olderTodos) = _settledAfterReload(
    fresh: [
      for (final todo in inbox.todos)
        if (InboxOpenTodo(todo: todo).settledAt != null) todo,
    ],
    freshOlder: inbox.olderTodos,
    shown: shown?.settledTodos,
    shownOlder: shown?.olderTodos,
    waiting: openTodoIds,
    idOf: (todo) => todo.id,
    settledAtOf: (todo) => InboxOpenTodo(todo: todo).settledAt,
  );
  return InboxLoaded(
    waitingPages: waitingPages
      ..sort((a, b) => byInboxUrgency(a: (a.priority, a.createdAt), b: (b.priority, b.createdAt))),
    answeredPages: answeredPages,
    olderPages: olderPages,
    openTodos: openTodos..sort((a, b) => byInboxUrgency(a: (a.priority, a.createdAt), b: (b.priority, b.createdAt))),
    settledTodos: settledTodos,
    olderTodos: olderTodos,
    filter: shown?.filter ?? chosenFilter ?? InboxFilter.open,
    itemFilter: shown?.itemFilter ?? InboxItemFilter.none,
    todoOutcomes: {
      for (final MapEntry(:key, :value) in (shown?.todoOutcomes ?? const {}).entries)
        if (openTodoIds.contains(key)) key: value,
    },
    tracksRead: inbox.unread != null,
    handsOver: inbox.handedOverPages != null && inbox.handedOverTodos != null,
    handedOverPages: handedOverPages,
    handedOverTodos: handedOverTodos,
  );
}

/// The [fresh] settled items a reload brought, with the older ones the list
/// had [shown] kept below them, and where the list continues. An item Sesori
/// finished moves to the top, so [fresh] has it, and one given back to the
/// user is [waiting] again and leaves; the others never change. A list that reached further back than [fresh] keeps
/// its own [shownOlder], which marks where its oldest item ends. A [fresh]
/// slice that shares no unmoved item with [shown] and continues elsewhere leaves a
/// gap between them, so the list starts over from [fresh].
(List<T>, InboxOlder) _settledAfterReload<T>({
  required List<T> fresh,
  required String? freshOlder,
  required List<T>? shown,
  required InboxOlder? shownOlder,
  required Set<String> waiting,
  required String Function(T item) idOf,
  required int? Function(T item) settledAtOf,
}) {
  if (shown == null || shownOlder == null) {
    return (_newestFirst(items: fresh, idOf: idOf, settledAtOf: settledAtOf), InboxOlder.of(cursor: freshOlder));
  }
  // A slice still loading from the same cursor follows on from either list.
  final sameCursor = _cursorOf(older: shownOlder) == freshOlder;
  // One that moved to the top since says nothing about what lies between.
  final shownPlaces = {for (final item in shown) (idOf(item), settledAtOf(item))};
  if (!sameCursor && !fresh.any((item) => shownPlaces.contains((idOf(item), settledAtOf(item))))) {
    return (_newestFirst(items: fresh, idOf: idOf, settledAtOf: settledAtOf), InboxOlder.of(cursor: freshOlder));
  }
  final kept = shown.where((item) => !waiting.contains(idOf(item)));
  final merged = _newestFirst(items: [...fresh, ...kept], idOf: idOf, settledAtOf: settledAtOf);
  final keepsShownOlder = merged.length > fresh.length || sameCursor;
  return (merged, keepsShownOlder ? shownOlder : InboxOlder.of(cursor: freshOlder));
}

/// [items] newest settled first, each id once: the first of [items] to carry
/// it wins. Items settled in the same millisecond keep the bridge's order,
/// highest id first.
List<T> _newestFirst<T>({
  required List<T> items,
  required String Function(T item) idOf,
  required int? Function(T item) settledAtOf,
}) {
  final seen = <String>{};
  return [
    for (final item in items)
      if (seen.add(idOf(item))) item,
  ]..sort(
    (a, b) => switch ((settledAtOf(b) ?? 0).compareTo(settledAtOf(a) ?? 0)) {
      0 => idOf(b).compareTo(idOf(a)),
      final order => order,
    },
  );
}

String? _cursorOf({required InboxOlder older}) => switch (older) {
  InboxOlderAvailable(:final cursor) || InboxOlderLoading(:final cursor) || InboxOlderFailed(:final cursor) => cursor,
  InboxOlderNone() => null,
};

InboxOlder _olderOf({required InboxLoaded loaded, required InboxDoneList list}) => switch (list) {
  InboxDoneList.pages => loaded.olderPages,
  InboxDoneList.todos => loaded.olderTodos,
};

InboxLoaded _withOlder({
  required InboxLoaded loaded,
  required InboxDoneList list,
  required InboxOlder older,
}) => switch (list) {
  InboxDoneList.pages => loaded.copyWith(olderPages: older),
  InboxDoneList.todos => loaded.copyWith(olderTodos: older),
};

/// Whether the bridge hands a To-do of [kind] to its owner once the user is
/// done with it; it carries out the others itself.
bool _isHandedOver({required SesoriInboxTodoKind kind}) => switch (kind) {
  SesoriInboxTodoOrdinary() || SesoriInboxTodoMcpSignIn() => true,
  SesoriInboxIssueReport() || SesoriInboxTodoNotification() || SesoriInboxApproval() => false,
};

Map<String, T> _without<T>({required Map<String, T> map, required String id}) => {
  for (final MapEntry(:key, :value) in map.entries)
    if (key != id) key: value,
};

/// The item fields a user change sets, each rolled back on its own.
enum _ItemField() {
  readAt,
  snoozedUntil;

  int? of(InboxOpenItem item) => switch (this) {
    _ItemField.readAt => item.readAt,
    _ItemField.snoozedUntil => item.snoozedUntil,
  };
}
