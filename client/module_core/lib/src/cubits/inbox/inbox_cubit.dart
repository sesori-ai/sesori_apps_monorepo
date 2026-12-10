import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../foundation/models/product_analytics/product_analytics_event.dart";
import "../../logging/logging.dart";
import "../../repositories/inbox_repository.dart";
import "../../repositories/models/analytics_delivery_result.dart";
import "../../repositories/models/inbox_counts.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/product_analytics_service.dart";
import "../../services/sesori_profile_service.dart";
import "inbox_state.dart";

/// The open profile's Questions and To-dos. It loads them again whenever the
/// bridge says they changed, on every connect, and when another profile
/// opens. One-tap answers and To-do outcomes are sent from here; full pages
/// open in their own [QuestionPageSource].
class InboxCubit({
  required final SesoriProfileService _profileService,
  required final InboxRepository _inboxRepository,
  required final ConnectionService _connectionService,
  required final ProductAnalyticsService _productAnalyticsService,
}) extends Cubit<InboxState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<InboxCounts> _countsSubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;

  /// The profile shown, or null while the computer has no open profile.
  String? _profileId;

  /// Bumped by every load, so only the newest one lands.
  int _loads = 0;

  this : super(const InboxState.loading()) {
    _computerSubscription = _profileService.computer.listen(_onComputer);
    _countsSubscription = _inboxRepository.countChanges
        .where((counts) => counts.profileId == _profileId)
        .listen((_) => unawaited(_load()));
    // Changes made while the app was away are not replayed.
    _statusSubscription = _connectionService.status
        .skip(1)
        .where((status) => status is ConnectionConnected)
        .listen((_) => unawaited(_load()));
  }

  /// Loads the lists again, such as after a failed first load or once a page
  /// the user opened closes.
  Future<void> refresh() async {
    if (state is InboxLoadFailed) emit(const InboxState.loading());
    await _load();
  }

  /// Answers [page]'s only question with [optionId] and sends the page.
  Future<void> quickAnswer({
    required SesoriInboxPage page,
    required String questionId,
    required String optionId,
  }) async {
    final pageId = page.page.id;
    final current = state;
    if (current is! InboxLoaded || current.quickAnswers[pageId] is InboxSending) return;
    emit(
      current.copyWith(
        quickAnswers: {
          ...current.quickAnswers,
          pageId: InboxSending(choice: optionId),
        },
      ),
    );
    final answers = [
      PageAnswer(
        questionId: questionId,
        value: PageChoiceAnswer(optionId: optionId),
        note: null,
      ),
    ];
    final response = await _inboxRepository.submitPage(
      pageId: pageId,
      revision: page.revision,
      answers: answers,
      note: null,
    );
    // Reported before the disposal check: an accepted answer counts even when the user left the screen.
    if (response case SuccessResponse(data: PageSubmitAccepted())) {
      _report(
        event: ProductAnalyticsEvent.inboxQuestionPageFinished(
          outcome: AnalyticsQuestionPageOutcome.answered,
          surface: AnalyticsInboxPageSurface.oneTap,
          questionCount: AnalyticsQuestionCountBucket.ofPage(page: page.page),
        ),
      );
    }
    if (isClosed) return;
    switch (response) {
      case SuccessResponse(data: PageSubmitAccepted()):
        _update(
          change: (loaded) => loaded.copyWith(
            waitingPages: [
              for (final waiting in loaded.waitingPages)
                if (waiting.page.id != pageId) waiting,
            ],
            answeredPages: [
              page.copyWith(
                state: SesoriInboxPageState.answered(
                  answers: answers,
                  note: null,
                  settledAt: DateTime.now().millisecondsSinceEpoch,
                ),
              ),
              ...loaded.answeredPages,
            ],
            quickAnswers: _without(map: loaded.quickAnswers, id: pageId),
          ),
        );
      // Answered on another surface: the next load shows how.
      case SuccessResponse(data: PageSubmitAlreadySettled()):
        _update(
          change: (loaded) => loaded.copyWith(
            quickAnswers: _without(map: loaded.quickAnswers, id: pageId),
          ),
        );
      // Sesori changed the page since it was shown: the load below shows the
      // new one, and the card says why the tap was not sent.
      case SuccessResponse(data: PageSubmitChanged()):
        logi("Sesori's page $pageId changed before the one-tap answer reached it");
        _mark(
          pageId: pageId,
          send: InboxSendChanged(choice: optionId),
        );
      case SuccessResponse(data: PageSubmitInvalid() || PageSubmitUnknown()):
        logw("Sesori's page $pageId refused the one-tap answer: ${response.data}");
        _mark(
          pageId: pageId,
          send: InboxSendFailed(choice: optionId),
        );
      case ErrorResponse(:final error):
        logw("Could not send the one-tap answer to Sesori's page $pageId", error);
        _mark(
          pageId: pageId,
          send: InboxSendFailed(choice: optionId),
        );
    }
    unawaited(_load());
  }

  /// Marks To-do [todoId] done, with the user's optional [note]; a blank one
  /// is none.
  Future<TodoOutcomeResult> markDone({required String todoId, required String note}) => _settle(
    todoId: todoId,
    outcome: SesoriTodoOutcome.done(note: note.trim().isEmpty ? null : note.trim()),
    kind: TodoOutcomeKind.done,
    analyticsOutcome: AnalyticsInboxTodoOutcome.done,
  );

  /// Tells Sesori the user rejected To-do [todoId], with their optional
  /// [note], empty when they left none. The wire still calls it "can't do".
  Future<TodoOutcomeResult> reject({required String todoId, required String note}) => _settle(
    todoId: todoId,
    outcome: SesoriTodoOutcome.cantDo(note: note.trim()),
    kind: TodoOutcomeKind.reject,
    analyticsOutcome: AnalyticsInboxTodoOutcome.dismissed,
  );

  Future<TodoOutcomeResult> _settle({
    required String todoId,
    required SesoriTodoOutcome outcome,
    required TodoOutcomeKind kind,
    required AnalyticsInboxTodoOutcome analyticsOutcome,
  }) async {
    final current = state;
    if (current is! InboxLoaded || current.todoOutcomes[todoId] is InboxSending) return TodoOutcomeResult.failed;
    emit(
      current.copyWith(
        todoOutcomes: {
          ...current.todoOutcomes,
          todoId: InboxSending(choice: kind),
        },
      ),
    );
    final response = await _inboxRepository.settleTodo(todoId: todoId, outcome: outcome);
    // Reported before the disposal check: an accepted outcome counts even when the user left the screen.
    if (response case SuccessResponse(data: TodoSettleAccepted())) {
      _report(event: ProductAnalyticsEvent.inboxTodoFinished(outcome: analyticsOutcome));
    }
    if (isClosed) return TodoOutcomeResult.failed;
    switch (response) {
      case SuccessResponse(data: TodoSettleAccepted()):
        final settledAt = DateTime.now().millisecondsSinceEpoch;
        _update(
          change: (loaded) {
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
              settledTodos: switch ((outcome, loaded.todoById(id: todoId))) {
                (SesoriTodoDone(:final note), final todo?) => [
                  todo.copyWith(
                    state: SesoriInboxTodoState.done(note: note, settledAt: settledAt),
                  ),
                  ...settledOthers,
                ],
                (SesoriTodoCantDo(:final note), final todo?) => [
                  todo.copyWith(
                    state: SesoriInboxTodoState.cantDo(note: note, settledAt: settledAt),
                  ),
                  ...settledOthers,
                ],
                _ => loaded.settledTodos,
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
      case SuccessResponse(data: TodoSettleUnknown()):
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
    if (current is! InboxLoaded || current.todoOutcomes[todoId] is InboxSending) return TodoRefineResult.failed;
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
    final response = await _inboxRepository.askTodo(todoId: todoId, question: question);
    // Reported before the disposal check: an accepted request counts even when the user left the screen.
    if (response case SuccessResponse(data: TodoSettleAccepted())) {
      _report(event: const ProductAnalyticsEvent.inboxTodoRefineRequested());
    }
    if (isClosed) return TodoRefineResult.failed;
    final result = switch (response) {
      SuccessResponse(data: TodoSettleAccepted()) => TodoRefineResult.sent,
      SuccessResponse(data: TodoSettleAlreadySettled()) => TodoRefineResult.settled,
      SuccessResponse(data: TodoSettleUnknown()) => TodoRefineResult.failed,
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
                switch (todo) {
                  SesoriInboxTodo(:final id) when id != todoId => todo,
                  // A reload that landed first may already hold Sesori's answer to it:
                  // an answer the To-do didn't have before this request.
                  SesoriInboxTodo(question: final SesoriInboxTodoQuestionAnswered answered)
                      when answered.question == question && answered != previous =>
                    todo,
                  _ => todo.copyWith(
                    question: SesoriInboxTodoQuestion.asked(question: question, askedAt: askedAt),
                  ),
                },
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
    final profileId = switch (computer) {
      SesoriComputerReady(:final openProfile) => openProfile.id,
      _ => null,
    };
    if (profileId == _profileId) return;
    _profileId = profileId;
    emit(const InboxState.loading());
    // Without an open profile there is nothing to list, and a load still on
    // its way belongs to the profile that closed.
    if (profileId == null) {
      _loads++;
      return;
    }
    unawaited(_load());
  }

  Future<void> _load() async {
    final profileId = _profileId;
    if (profileId == null) return;
    final load = ++_loads;
    final response = await _inboxRepository.loadInbox(profileId: profileId);
    if (isClosed || load != _loads) return;
    switch (response) {
      case SuccessResponse(:final data):
        emit(_loaded(inbox: data, previous: state));
      case ErrorResponse(:final error):
        logw("Could not load the inbox of Sesori profile $profileId", error);
        if (state is! InboxLoaded) emit(const InboxState.loadFailed());
    }
  }

  void _mark({required String pageId, required InboxSend<String> send}) => _update(
    change: (loaded) => loaded.copyWith(
      quickAnswers: {...loaded.quickAnswers, pageId: send},
    ),
  );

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

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _countsSubscription.cancel();
    await _statusSubscription.cancel();
    await super.close();
  }
}

/// [inbox] in the order the lists show, keeping [previous]'s sends for the
/// items that still wait.
InboxLoaded _loaded({required SesoriInbox inbox, required InboxState previous}) {
  final waitingPages = [
    for (final page in inbox.pages)
      if (page.state is SesoriInboxPagePending) page,
  ];
  final openTodos = [
    for (final todo in inbox.todos)
      if (todo.state is SesoriInboxTodoOpen) todo,
  ];
  final settledTodos = [
    for (final todo in inbox.todos)
      if (_settledAt(state: todo.state) != null) todo,
  ]..sort((a, b) => (_settledAt(state: b.state) ?? 0).compareTo(_settledAt(state: a.state) ?? 0));
  final (quickAnswers, todoOutcomes) = switch (previous) {
    InboxLoaded(:final quickAnswers, :final todoOutcomes) => (quickAnswers, todoOutcomes),
    InboxLoading() ||
    InboxLoadFailed() => (const <String, InboxSend<String>>{}, const <String, InboxSend<TodoOutcomeKind>>{}),
  };
  final waitingPageIds = {for (final page in waitingPages) page.page.id};
  final openTodoIds = {for (final todo in openTodos) todo.id};
  return InboxLoaded(
    waitingPages: waitingPages..sort((a, b) => _byUrgency(a: (a.priority, a.createdAt), b: (b.priority, b.createdAt))),
    answeredPages: [
      for (final page in inbox.pages)
        if (page.state case SesoriInboxPageAnswered() || SesoriInboxPageRejected() || SesoriInboxPageWithdrawn()) page,
    ],
    openTodos: openTodos..sort((a, b) => _byUrgency(a: (a.priority, a.createdAt), b: (b.priority, b.createdAt))),
    settledTodos: settledTodos,
    quickAnswers: {
      for (final MapEntry(:key, :value) in quickAnswers.entries)
        if (waitingPageIds.contains(key)) key: value,
    },
    todoOutcomes: {
      for (final MapEntry(:key, :value) in todoOutcomes.entries)
        if (openTodoIds.contains(key)) key: value,
    },
  );
}

/// When a To-do in [state] was settled, or null while it is open or its
/// state is one this app doesn't know.
int? _settledAt({required SesoriInboxTodoState state}) => switch (state) {
  SesoriInboxTodoDone(:final settledAt) ||
  SesoriInboxTodoCantDo(:final settledAt) ||
  SesoriInboxTodoWithdrawn(:final settledAt) => settledAt,
  SesoriInboxTodoOpen() || SesoriInboxTodoUnknown() => null,
};

/// Orders items by priority and creation time: most urgent first, then oldest
/// first. An unknown priority sorts last.
int _byUrgency({required (SesoriInboxPriority, int) a, required (SesoriInboxPriority, int) b}) {
  final byPriority = a.$1.index.compareTo(b.$1.index);
  return byPriority != 0 ? byPriority : a.$2.compareTo(b.$2);
}

Map<String, T> _without<T>({required Map<String, T> map, required String id}) => {
  for (final MapEntry(:key, :value) in map.entries)
    if (key != id) key: value,
};
