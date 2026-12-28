import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../foundation/models/inbox_settled_section.dart";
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
    /// [handedOverPages]; the Answered list shows the others.
    required List<SesoriInboxPage> answeredPages,

    /// How many settled pages the profile has in all, loaded or not.
    required int settledPageCount,

    /// Whether settled pages older than [answeredPages] are left to load.
    required InboxOlder olderPages,

    /// The To-dos that wait, most urgent first, then oldest first.
    required List<SesoriInboxTodo> openTodos,

    /// The settled To-dos loaded so far, newest first. Some may still be in
    /// [handedOverTodos]; the Closed list shows the others.
    required List<SesoriInboxTodo> settledTodos,

    /// How many settled To-dos the profile has in all, loaded or not.
    required int settledTodoCount,

    /// Whether settled To-dos older than [settledTodos] are left to load.
    required InboxOlder olderTodos,

    /// The settled lists the user unfolded; the others show only their
    /// heading.
    required Set<InboxSettledSection> expandedSections,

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

/// What an open item in the list asks of the user's attention.
enum InboxItemMark() {
  /// Read, snoozed, or the bridge keeps no read state.
  none,

  /// Unread, with no change since the user last read it, if they ever did.
  unread,

  /// The user read it, and Sesori changed it since.
  changed,
}

extension InboxLoadedTodos on InboxLoaded {
  /// Whether [item] shows as unread: the bridge keeps read state, the item is
  /// not snoozed, and the user has not read it since it was filed, changed or
  /// back from a snooze.
  bool isUnread({required InboxOpenItem item}) => tracksRead && item.readAt == null && item.snoozedUntil == null;

  /// How [item] is marked in the list.
  InboxItemMark markOf({required InboxOpenItem item}) {
    if (!isUnread(item: item)) return InboxItemMark.none;
    return switch ((item.lastReadAt, item.updatedAt)) {
      (final lastReadAt?, final updatedAt?) when updatedAt >= lastReadAt => InboxItemMark.changed,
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

  /// The settled page [id], with Sesori or loaded into the Answered list, or
  /// null when neither has it.
  SesoriInboxPage? settledPageById({required String id}) =>
      [...handedOverPages, ...answeredPages].where((page) => page.page.id == id).firstOrNull;

  /// Whether the user's part of page or To-do [id] is over and Sesori or an
  /// agent still acts on it.
  bool isWithSesori({required String id}) => withSesoriItems.any((item) => item.id == id);

  /// What Sesori or an agent still acts on, the newest handed over first.
  List<InboxOpenItem> get withSesoriItems => [
    for (final page in handedOverPages) InboxOpenPage(page: page),
    for (final todo in handedOverTodos) InboxOpenTodo(todo: todo),
  ]..sort((a, b) => (b.handedOverAt ?? 0).compareTo(a.handedOverAt ?? 0));

  /// The loaded settled pages nobody acts on any more, newest first.
  List<SesoriInboxPage> get closedPages {
    final handedOver = {for (final page in handedOverPages) page.page.id};
    return [
      for (final page in answeredPages)
        if (!handedOver.contains(page.page.id)) page,
    ];
  }

  /// The loaded settled To-dos nobody acts on any more, newest first.
  List<SesoriInboxTodo> get closedTodos {
    final handedOver = {for (final todo in handedOverTodos) todo.id};
    return [
      for (final todo in settledTodos)
        if (!handedOver.contains(todo.id)) todo,
    ];
  }

  /// The waiting pages and the open To-dos in one list, most urgent first,
  /// then oldest first. Approvals are left out: the Inbox pins them on top.
  /// Issue reports are left out too: they are agents' bug reports for Sesori,
  /// not the user's work, and wait in [issueReports]. Snoozed items wait in
  /// [snoozedItems].
  List<InboxOpenItem> get openItems => [
    for (final item in _waitingItems)
      if (item.snoozedUntil == null && !item.isIssueReport) item,
  ]..sort((a, b) => byInboxUrgency(a: a._urgency, b: b._urgency));

  /// The open issue reports that are not snoozed, oldest first.
  List<InboxOpenTodo> get issueReports => [
    for (final item in _waitingItems)
      if (item case final InboxOpenTodo todo when item.snoozedUntil == null && item.isIssueReport) todo,
  ]..sort((a, b) => a.todo.createdAt.compareTo(b.todo.createdAt));

  /// How many pages and To-dos wait for the user, approvals included and
  /// issue reports left out.
  int get waitingCount =>
      waitingPages.length + openTodos.where((todo) => InboxTodoPlacement.of(kind: todo.kind).counts).length;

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
  ];
}

/// A question page or a To-do that waits on the user or is with Sesori, as the
/// Inbox lists them together.
sealed class const InboxOpenItem() {
  String get id => switch (this) {
    InboxOpenPage(:final page) => page.page.id,
    InboxOpenTodo(:final todo) => todo.id,
  };

  SesoriInboxItemKind get kind => switch (this) {
    InboxOpenPage() => SesoriInboxItemKind.page,
    InboxOpenTodo() => SesoriInboxItemKind.todo,
  };

  /// Whether it is an agent's bug report for Sesori rather than the user's work.
  bool get isIssueReport => switch (this) {
    InboxOpenPage() => false,
    InboxOpenTodo(:final todo) => switch (InboxTodoPlacement.of(kind: todo.kind)) {
      InboxTodoPlacement.bugReport => true,
      InboxTodoPlacement.approval || InboxTodoPlacement.usersWork => false,
    },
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

  (SesoriInboxPriority, int) get _urgency => switch (this) {
    InboxOpenPage(:final page) => (page.priority, page.createdAt),
    InboxOpenTodo(:final todo) => (todo.priority, todo.createdAt),
  };
}

final class const InboxOpenPage({required final SesoriInboxPage page}) extends InboxOpenItem;

final class const InboxOpenTodo({required final SesoriInboxTodo todo}) extends InboxOpenItem;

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
