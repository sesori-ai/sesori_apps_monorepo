import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../foundation/models/inbox_todo_placement.dart";

part "inbox_state.freezed.dart";

/// The open profile's Questions and To-dos.
@Freezed()
sealed class InboxState with _$InboxState {
  const factory loading() = InboxLoading;

  /// The first load failed; a list already shown stays through later failures.
  const factory loadFailed() = InboxLoadFailed;

  const factory loaded({
    /// The pages that wait for an answer, most urgent first, then oldest first.
    required List<SesoriInboxPage> waitingPages,

    /// The settled pages loaded so far, newest first: answered, rejected by
    /// the user, or withdrawn by Sesori. Some may still be in
    /// [handedOverPages]; Done shows the others.
    required List<SesoriInboxPage> answeredPages,

    /// Whether settled pages older than [answeredPages] are left to load.
    required InboxOlder olderPages,

    /// The To-dos that wait, most urgent first, then oldest first.
    required List<SesoriInboxTodo> openTodos,

    /// The settled To-dos loaded so far, newest first. Some may still be in
    /// [handedOverTodos]; Done shows the others.
    required List<SesoriInboxTodo> settledTodos,

    /// Whether settled To-dos older than [settledTodos] are left to load.
    required InboxOlder olderTodos,

    /// Which items the Inbox lists. Only the user changes it, here or with a
    /// card in the chat; a reload keeps it, and it is stored nowhere.
    required InboxFilter filter,

    /// Which of [filter]'s items show. Every list and count here follows it;
    /// the Inbox badge does not. Kept and changed as [filter] is.
    required InboxItemFilter itemFilter,

    /// To-do outcomes sent from the list, by To-do id, until the bridge takes
    /// them.
    required Map<String, InboxSend> todoOutcomes,

    /// Whether the bridge keeps read state. One that doesn't sends no
    /// `readAt`, so nothing shows unread and nothing is marked read.
    required bool tracksRead,

    /// Whether the bridge says which settled items Sesori or an agent still
    /// acts on. One that doesn't lists none in [handedOverPages] and
    /// [handedOverTodos].
    required bool handsOver,

    /// The pages and To-dos Sesori or an agent still acts on, all of them:
    /// settled ones, and those the user sent back without ending them.
    required List<SesoriInboxPage> handedOverPages,
    required List<SesoriInboxTodo> handedOverTodos,
  }) = InboxLoaded;
}

/// The Inbox's lists, one shown at a time.
enum InboxFilter() {
  /// What waits for the user: the approvals pinned on top, then
  /// [InboxLoadedTodos.openItems].
  open,

  /// [InboxLoadedTodos.withSesoriItems].
  withSesori,

  /// [InboxLoadedTodos.snoozedItems].
  snoozed,

  /// [InboxLoadedTodos.doneItems].
  done,
}

/// Narrows the Inbox's lists to the items that match all of its choices.
@Freezed()
sealed class const InboxItemFilter._() with _$InboxItemFilter {
  const factory({
    /// The one type to show, or null for all.
    required InboxItemType? type,
    required InboxAgentFilter agent,

    /// The one priority to show, or null for all.
    required SesoriInboxPriority? priority,
  }) = _InboxItemFilter;

  /// Everything shows.
  static const none = InboxItemFilter(type: null, agent: InboxAgentFilter.everyone(), priority: null);

  /// How many of the three choices leave something out.
  int get activeCount => [type != null, agent is! InboxAgentFilterEveryone, priority != null].where((on) => on).length;

  bool matches({required InboxOpenItem item}) =>
      (type == null || item.type == type) &&
      (priority == null || item.priority == priority) &&
      switch (agent) {
        InboxAgentFilterEveryone() => true,
        InboxAgentFilterSesori() => item.agent == null,
        InboxAgentFilterAgent(:final agent) => item.agent?.id == agent.id,
      };
}

/// Whose items the Inbox shows.
@Freezed()
sealed class InboxAgentFilter with _$InboxAgentFilter {
  const factory everyone() = InboxAgentFilterEveryone;

  /// Sesori's own: the items that name no agent.
  const factory sesori() = InboxAgentFilterSesori;

  /// [agent]'s, named as when the user chose it, so its choice can still be
  /// shown and removed once no item names it.
  const factory agent({required SesoriInboxAgentTag agent}) = InboxAgentFilterAgent;
}

/// What an item is to the user, as its glyph in the list says.
enum InboxItemType() {
  question,
  todo,
  approval,
  bugReport,
}

/// The two lists the bridge pages separately and Done shows as one.
enum InboxDoneList() {
  pages,
  todos,
}

/// What an open item in the list asks of the user's attention.
enum InboxItemMark() {
  /// Read, snoozed, or the bridge keeps no read state.
  none,

  /// Unread, with no change since the user last read it, if they ever did.
  unread,

  /// The user read it, and Sesori changed it since.
  changed,

  /// Unread since it came back from a snooze, with no change after that.
  returned,
}

extension InboxLoadedTodos on InboxLoaded {
  /// Whether [item] shows as unread: the bridge keeps read state, the item is
  /// not snoozed, and the user has not read it since it was filed, changed or
  /// back from a snooze.
  bool isUnread({required InboxOpenItem item}) => tracksRead && item.readAt == null && item.snoozedUntil == null;

  /// How [item] is marked in the list.
  InboxItemMark markOf({required InboxOpenItem item}) {
    if (!isUnread(item: item)) return InboxItemMark.none;
    return switch ((item.lastReadAt, item.updatedAt, item.returnedAt)) {
      (final lastReadAt, final updatedAt, final returnedAt?)
          when returnedAt > (lastReadAt ?? 0) && returnedAt >= (updatedAt ?? 0) =>
        InboxItemMark.returned,
      (final lastReadAt?, final updatedAt?, _) when updatedAt >= lastReadAt => InboxItemMark.changed,
      _ => InboxItemMark.unread,
    };
  }

  /// The waiting page or To-do [id] as shown, or null when it no longer
  /// waits. Approvals count: they wait too.
  InboxOpenItem? waitingItem({required SesoriInboxItemKind kind, required String id}) => switch (kind) {
    SesoriInboxItemKind.page => [
      for (final page in waitingPages)
        if (page.page.id == id) InboxOpenPage(page: page),
    ].firstOrNull,
    SesoriInboxItemKind.todo => [
      for (final todo in openTodos)
        if (todo.id == id) InboxOpenTodo(todo: todo),
    ].firstOrNull,
    SesoriInboxItemKind.unknown => null,
  };

  /// The To-do [id], open, with Sesori or recently settled, or null when no
  /// list has it.
  SesoriInboxTodo? todoById({required String id}) =>
      [...openTodos, ...handedOverTodos, ...settledTodos].where((todo) => todo.id == id).firstOrNull;

  /// The settled page [id], with Sesori or loaded into [answeredPages], or
  /// null when neither has it.
  SesoriInboxPage? settledPageById({required String id}) =>
      [...handedOverPages, ...answeredPages].where((page) => page.page.id == id).firstOrNull;

  /// Whether the user's part of page or To-do [id] is over and Sesori or an
  /// agent still acts on it.
  bool isWithSesori({required String id}) => _handedOverItems.any((item) => item.id == id);

  /// What Sesori or an agent still acts on, the newest handed over first.
  List<InboxOpenItem> get withSesoriItems => [
    for (final item in _handedOverItems)
      if (itemFilter.matches(item: item)) item,
  ]..sort((a, b) => (b.handedOverAt ?? 0).compareTo(a.handedOverAt ?? 0));

  Iterable<InboxOpenItem> get _handedOverItems => [
    for (final page in handedOverPages) InboxOpenPage(page: page),
    for (final todo in handedOverTodos) InboxOpenTodo(todo: todo),
  ];

  /// The settled pages and To-dos nobody acts on any more in one list, newest
  /// settled first, down to where both loaded lists are complete. What is
  /// older waits for [olderDone], so a loaded slice only ever adds below. One
  /// that waits for the user again or is with Sesori shows only there: a slice
  /// asked for before that may still hold it as settled.
  List<InboxOpenItem> get doneItems {
    final notDone = {
      for (final page in waitingPages) page.page.id,
      for (final todo in openTodos) todo.id,
      for (final item in _handedOverItems) item.id,
    };
    final end = _doneEnd;
    return [
      for (final item in <InboxOpenItem>[
        for (final page in answeredPages) InboxOpenPage(page: page),
        for (final todo in settledTodos) InboxOpenTodo(todo: todo),
      ])
        if (itemFilter.matches(item: item) &&
            !notDone.contains(item.id) &&
            (end == null || _byNewestSettled(a: item, b: end.last) <= 0))
          item,
    ]..sort((a, b) => _byNewestSettled(a: a, b: b));
  }

  /// The list to load more of for [doneItems] to go on, and how that stands;
  /// null once every settled item is loaded.
  ({InboxDoneList list, InboxOlder older})? get olderDone => switch (_doneEnd) {
    (list: InboxDoneList.pages, last: _) => (list: InboxDoneList.pages, older: olderPages),
    (list: InboxDoneList.todos, last: _) => (list: InboxDoneList.todos, older: olderTodos),
    null => null,
  };

  /// Of the settled lists with older items left to load, the one that reaches
  /// back the least, and its last loaded item. Items with Sesori count: they
  /// are part of what the bridge pages.
  ({InboxDoneList list, InboxOpenItem last})? get _doneEnd {
    final ends = [
      if (answeredPages.lastOrNull case final page? when olderPages is! InboxOlderNone)
        (list: InboxDoneList.pages, last: InboxOpenPage(page: page)),
      if (settledTodos.lastOrNull case final todo? when olderTodos is! InboxOlderNone)
        (list: InboxDoneList.todos, last: InboxOpenTodo(todo: todo)),
    ]..sort((a, b) => _byNewestSettled(a: a.last, b: b.last));
    return ends.firstOrNull;
  }

  /// The waiting pages, the open To-dos and the agents' issue reports in one
  /// list, the newest arrived first; a change keeps an item's place. Approvals are
  /// left out: the Inbox pins them on top. Snoozed items wait in [snoozedItems].
  List<InboxOpenItem> get openItems => [
    for (final item in _waitingItems)
      if (item.snoozedUntil == null) item,
  ]..sort((a, b) => _byNewest(a: a, b: b));

  /// The open approvals, which the Inbox pins on top.
  List<SesoriInboxTodo> get openApprovals => [
    for (final todo in openTodos)
      if (todo.kind is SesoriInboxApproval && itemFilter.matches(item: InboxOpenTodo(todo: todo))) todo,
  ];

  /// How many items Open lists: the approvals and the bug reports count. The
  /// Inbox badge counts what is unread instead.
  int get openCount => openApprovals.length + openItems.length;

  /// The waiting items the user snoozed, the first back first.
  List<InboxOpenItem> get snoozedItems => [
    for (final item in _waitingItems)
      if (item.snoozedUntil != null) item,
  ]..sort((a, b) => (a.snoozedUntil ?? 0).compareTo(b.snoozedUntil ?? 0));

  Iterable<InboxOpenItem> get _waitingItems => [
    for (final page in waitingPages) InboxOpenPage(page: page),
    for (final todo in openTodos)
      ?switch (InboxTodoPlacement.of(kind: todo.kind)) {
        // Pinned on top instead.
        InboxTodoPlacement.approval => null,
        InboxTodoPlacement.usersWork || InboxTodoPlacement.bugReport => InboxOpenTodo(todo: todo),
      },
  ].where((item) => itemFilter.matches(item: item));

  /// How many items [filter] lists; of Done, how many are loaded.
  int countOf({required InboxFilter filter}) => switch (filter) {
    InboxFilter.open => openCount,
    InboxFilter.withSesori => withSesoriItems.length,
    InboxFilter.snoozed => snoozedItems.length,
    InboxFilter.done => doneItems.length,
  };

  /// The agents to narrow the lists to: Sesori, then those the loaded items
  /// name, by name. The chosen one stays even when no item names it.
  List<InboxAgentFilter> get agentChoices {
    final agents = {
      for (final page in [...waitingPages, ...handedOverPages, ...answeredPages]) ?page.forAgent?.id: ?page.forAgent,
      for (final todo in [...openTodos, ...handedOverTodos, ...settledTodos]) ?todo.forAgent?.id: ?todo.forAgent,
      if (itemFilter.agent case InboxAgentFilterAgent(:final agent)) agent.id: agent,
    };
    return [
      const InboxAgentFilter.sesori(),
      for (final agent in agents.values.toList()..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())))
        InboxAgentFilter.agent(agent: agent),
    ];
  }
}

/// A question page or a To-do as the Inbox lists them together: waiting on the
/// user, with Sesori or settled.
sealed class const InboxOpenItem() {
  String get id => switch (this) {
    InboxOpenPage(:final page) => page.page.id,
    InboxOpenTodo(:final todo) => todo.id,
  };

  SesoriInboxItemKind get kind => switch (this) {
    InboxOpenPage() => SesoriInboxItemKind.page,
    InboxOpenTodo() => SesoriInboxItemKind.todo,
  };

  InboxItemType get type => switch (this) {
    InboxOpenPage() => InboxItemType.question,
    InboxOpenTodo(:final todo) => switch (InboxTodoPlacement.of(kind: todo.kind)) {
      InboxTodoPlacement.usersWork => InboxItemType.todo,
      InboxTodoPlacement.approval => InboxItemType.approval,
      InboxTodoPlacement.bugReport => InboxItemType.bugReport,
    },
  };

  /// Whether it is an agent's bug report for Sesori rather than the user's work.
  bool get isIssueReport => type == InboxItemType.bugReport;

  /// The agent that asks, sent it or waits on it, or null when it is Sesori.
  SesoriInboxAgentTag? get agent => switch (this) {
    InboxOpenPage(:final page) => page.forAgent,
    InboxOpenTodo(:final todo) => todo.forAgent,
  };

  /// Its priority to the user. An agent's bug report is not the user's work,
  /// so whatever it was filed with, it is a normal one to them.
  SesoriInboxPriority get priority => switch (this) {
    _ when isIssueReport => SesoriInboxPriority.normal,
    InboxOpenPage(:final page) => page.priority,
    InboxOpenTodo(:final todo) => todo.priority,
  };

  /// When the user last read it, or null while unread.
  int? get readAt => switch (this) {
    InboxOpenPage(:final page) => page.readAt,
    InboxOpenTodo(:final todo) => todo.readAt,
  };

  /// When the user last read it, unread since or not; null when they never did.
  int? get lastReadAt => switch (this) {
    InboxOpenPage(:final page) => page.lastReadAt,
    InboxOpenTodo(:final todo) => todo.lastReadAt,
  };

  /// When Sesori last changed it, or null when it never did.
  int? get updatedAt => switch (this) {
    InboxOpenPage(:final page) => page.updatedAt,
    InboxOpenTodo(:final todo) => todo.updatedAt,
  };

  /// When it went to Sesori or an agent to act on, or null when it is not
  /// with them.
  int? get handedOverAt => switch (this) {
    InboxOpenPage(:final page) => page.handedOverAt,
    InboxOpenTodo(:final todo) => todo.handedOverAt,
  };

  /// When it comes back, or null when it is not snoozed.
  int? get snoozedUntil => switch (this) {
    InboxOpenPage(:final page) => page.snoozedUntil,
    InboxOpenTodo(:final todo) => todo.snoozedUntil,
  };

  /// When it was settled, or null while it is open or its state is one this
  /// app doesn't know.
  int? get settledAt => switch (this) {
    InboxOpenPage(:final page) => switch (page.state) {
      SesoriInboxPageAnswered(:final settledAt) ||
      SesoriInboxPageRejected(:final settledAt) ||
      SesoriInboxPageWithdrawn(:final settledAt) => settledAt,
      SesoriInboxPagePending() || SesoriInboxPageUnknown() => null,
    },
    InboxOpenTodo(:final todo) => switch (todo.state) {
      SesoriInboxTodoDone(:final settledAt) ||
      SesoriInboxTodoCantDo(:final settledAt) ||
      SesoriInboxTodoWithdrawn(:final settledAt) => settledAt,
      SesoriInboxTodoOpen() || SesoriInboxTodoUnknown() => null,
    },
  };

  /// When it was filed.
  int get createdAt => switch (this) {
    InboxOpenPage(:final page) => page.createdAt,
    InboxOpenTodo(:final todo) => todo.createdAt,
  };

  /// When it last came back from a snooze, or null when it never did.
  int? get returnedAt => switch (this) {
    InboxOpenPage(:final page) => page.returnedAt,
    InboxOpenTodo(:final todo) => todo.returnedAt,
  };

  /// When it arrived in the list: filed, or back from its last snooze.
  int get arrivedAt => returnedAt ?? createdAt;
}

final class const InboxOpenPage({required final SesoriInboxPage page}) extends InboxOpenItem;

final class const InboxOpenTodo({required final SesoriInboxTodo todo}) extends InboxOpenItem;

/// The newest arrived first; items that arrived together keep a fixed order by id.
int _byNewest({required InboxOpenItem a, required InboxOpenItem b}) {
  final byTime = b.arrivedAt.compareTo(a.arrivedAt);
  return byTime != 0 ? byTime : a.id.compareTo(b.id);
}

/// The newest settled first; items settled in the same millisecond keep the
/// bridge's order, highest id first.
int _byNewestSettled({required InboxOpenItem a, required InboxOpenItem b}) {
  final byTime = (b.settledAt ?? 0).compareTo(a.settledAt ?? 0);
  return byTime != 0 ? byTime : b.id.compareTo(a.id);
}

/// Orders items by priority and creation time: most urgent first, then oldest
/// first. An unknown priority sorts last.
int byInboxUrgency({required (SesoriInboxPriority, int) a, required (SesoriInboxPriority, int) b}) {
  final byPriority = a.$1.index.compareTo(b.$1.index);
  return byPriority != 0 ? byPriority : a.$2.compareTo(b.$2);
}

/// Where a settled list continues past what is loaded.
@Freezed()
sealed class InboxOlder with _$InboxOlder {
  /// Every settled item of the kind is loaded.
  const factory none() = InboxOlderNone;

  /// Older items continue at [cursor], ready to load.
  const factory available({required String cursor}) = InboxOlderAvailable;

  /// The slice at [cursor] is on its way.
  const factory loading({required String cursor}) = InboxOlderLoading;

  /// The last try to load the slice at [cursor] failed; it may be tried again.
  const factory failed({required String cursor}) = InboxOlderFailed;

  /// Older items continue at [cursor], or none are left when it is null.
  static InboxOlder of({required String? cursor}) => switch (cursor) {
    final cursor? => InboxOlder.available(cursor: cursor),
    null => const InboxOlder.none(),
  };
}

/// A To-do outcome the user sent from the list, until the bridge takes it.
@Freezed()
sealed class InboxSend with _$InboxSend {
  const factory sending({required TodoOutcomeKind choice}) = InboxSending;

  /// The bridge could not be reached or answered in a way this app doesn't
  /// know; the item still waits.
  const factory failed({required TodoOutcomeKind choice}) = InboxSendFailed;
}

/// What the user did with a To-do. Done and reject close it; refine sends it
/// back to Sesori to change, and it stays open.
enum TodoOutcomeKind() {
  done,

  /// Sent on the wire as "can't do".
  reject,

  /// Sent on the wire as a question about the To-do.
  refine,

  /// An approval's answers.
  approve,
  deny,
  allowForTime,
  alwaysAllow,
}

/// What came of sending a To-do's outcome.
enum TodoOutcomeResult() {
  /// The bridge took the outcome.
  sent,

  /// Sesori, or another surface, closed the To-do first, so the outcome was
  /// not taken. The lists show how it closed once reloaded.
  alreadySettled,

  /// The computer could not be reached, or answered in a way this app
  /// doesn't know; the To-do waits, marked failed.
  failed,
}

/// What came of sending a To-do back to Sesori to refine.
enum TodoRefineResult() {
  /// Sesori has the request.
  sent,

  /// The To-do was settled before the request reached the computer, so it
  /// was not sent.
  settled,

  /// The computer could not be reached, or answered in a way this app
  /// doesn't know; the To-do is marked failed.
  failed,
}

/// What looking for the item of a tapped notification found.
sealed class const InboxItemLookup();

/// The item, waiting or settled.
final class const InboxItemFound({required final InboxOpenItem item}) extends InboxItemLookup;

/// The open profile has no such item.
final class const InboxItemGone() extends InboxItemLookup;

/// The lists could not be loaded or searched for it.
final class const InboxItemLookupFailed() extends InboxItemLookup;

/// How a read or snooze change from the Inbox went.
enum InboxItemChangeResult() {
  /// The bridge took it.
  sent,

  /// The bridge could not be reached or refused it; the item shows as before.
  failed,

  /// Another change to the item is still on its way; this one was not sent.
  busy,

  /// The item no longer waits, such as after another device settled it.
  gone,
}
