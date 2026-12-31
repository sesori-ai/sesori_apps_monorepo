import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart"
    show
        SesoriInboxApproval,
        SesoriInboxIssueReport,
        SesoriInboxPage,
        SesoriInboxPageAnswered,
        SesoriInboxPagePending,
        SesoriInboxPageRejected,
        SesoriInboxPageUnknown,
        SesoriInboxPageWithdrawn,
        SesoriInboxTodo,
        SesoriInboxTodoCantDo,
        SesoriInboxTodoDone,
        SesoriInboxTodoMcpSignIn,
        SesoriInboxTodoNotification,
        SesoriInboxTodoOpen,
        SesoriInboxTodoOrdinary,
        SesoriInboxTodoUnknown,
        SesoriInboxTodoWithdrawn;
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";

/// What Sesori's chat can do beyond the transcript, given by the shell that
/// shows it. A chat without it, such as an ordinary session's, leaves its
/// Sesori cards plain: answered pages, settled To-dos and To-do questions do
/// not open, and Undo is hidden.
class const SesoriChatActions({
  super.key,

  /// Shows the question pages [pageIds] the user answered.
  required final void Function({required List<String> pageIds}) openAnsweredPages,

  /// Shows the To-do [todoId], as a card about the user's question on it.
  required final void Function({required String todoId}) openTodo,

  /// Shows the To-dos [todoIds] the user settled, read-only, from an answers
  /// card that names no question page.
  required final void Function({required List<String> todoIds}) openSettledTodos,

  /// Takes back Sesori sharing the skill [skillId] with everyone; what came
  /// of it.
  required final Future<SkillShareUndo> Function({required String skillId}) undoSkillShare,

  /// Opens the profile's question page [pageId], for the one-tap card the
  /// chat's opening shows.
  required final PendingPageCubit Function({required String pageId}) createPendingPageCubit,

  /// Whether the composer takes the keyboard as the chat opens and whenever
  /// text lands in it, with the caret at its
  /// end. Desktop does, where the user types next; the phone does not, where
  /// focusing raises the on-screen keyboard over the chat.
  required final bool composerTakesKeyboard,
  required super.child,
}) extends InheritedWidget {
  static SesoriChatActions? maybeOf(BuildContext context) => context.getInheritedWidgetOfExactType<SesoriChatActions>();

  @override
  bool updateShouldNotify(SesoriChatActions oldWidget) => false;
}

/// Opens the page an answered-pages card names, from [inbox]'s settled pages.
/// Several pages, or one the lists no longer hold, show the Inbox through
/// [showInbox], on the filter that lists them.
void openAnsweredInboxPages({
  required InboxCubit inbox,
  required List<String> pageIds,
  required void Function({required SesoriInboxPage page}) openPage,
  required VoidCallback showInbox,
}) {
  if ((pageIds, inbox.state) case ([final pageId], final InboxLoaded loaded)) {
    final page = loaded.settledPageById(id: pageId);
    if (page != null) return openPage(page: page);
  }
  _filterFor(inbox: inbox, ids: pageIds);
  showInbox();
}

/// Shows With Sesori when it holds all of the settled items [ids], and Done
/// otherwise.
void _filterFor({required InboxCubit inbox, required List<String> ids}) => _showWhole(
  inbox: inbox,
  filter: switch (inbox.state) {
    final InboxLoaded loaded when ids.every((id) => loaded.isWithSesori(id: id)) => InboxFilter.withSesori,
    InboxLoaded() || InboxLoading() || InboxLoadFailed() => InboxFilter.done,
  },
);

/// Shows [filter]'s list with nothing filtered out, so what the user came for
/// is in it.
void _showWhole({required InboxCubit inbox, required InboxFilter filter}) => inbox
  ..filterItems(itemFilter: InboxItemFilter.none)
  ..showFilter(filter: filter);

/// Opens the To-do [todoId] from [inbox]'s lists, where a closed one opens
/// read-only. One the loaded lists don't hold while older closed To-dos are
/// still to load shows the Inbox through [showInbox] on Done, where scrolling
/// reaches it. One missing with nothing older left says so through [showGone],
/// so the tap still answers. Lists still loading, or failed, show the Inbox
/// with its spinner or Retry.
void openInboxTodo({
  required InboxCubit inbox,
  required String todoId,
  required void Function({required SesoriInboxTodo todo}) openTodo,
  required VoidCallback showInbox,
  required VoidCallback showGone,
}) {
  switch (inbox.state) {
    case final InboxLoaded loaded:
      final todo = loaded.todoById(id: todoId);
      if (todo != null) return openTodo(todo: todo);
      if (loaded.olderTodos is InboxOlderNone) return showGone();
      _showWhole(inbox: inbox, filter: InboxFilter.done);
      showInbox();
    case InboxLoading() || InboxLoadFailed():
      showInbox();
  }
}

/// Opens the To-do a settled-To-dos card names, as [openInboxTodo]. Several
/// show the Inbox through [showInbox], on the filter that lists them.
void openSettledInboxTodos({
  required InboxCubit inbox,
  required List<String> todoIds,
  required void Function({required SesoriInboxTodo todo}) openTodo,
  required VoidCallback showInbox,
  required VoidCallback showGone,
}) {
  if ((todoIds, inbox.state) case ([final todoId], InboxLoaded())) {
    return openInboxTodo(
      inbox: inbox,
      todoId: todoId,
      openTodo: openTodo,
      showInbox: showInbox,
      showGone: showGone,
    );
  }
  // The card names closed To-dos, so lists still loading show Done.
  _filterFor(inbox: inbox, ids: todoIds);
  showInbox();
}

/// Tells the user the To-do a card names is no longer in the lists.
void showSesoriTodoGone({required BuildContext context}) => PregoPopupAlertPresenter.of(context).show(
  title: context.loc.sesoriChatTodoGone,
  content: const PregoPopupAlertContent(),
  variant: PregoPopupAlertsNotificationsVariant.info,
);

/// What to say as the item of a tapped notification opens and no longer waits
/// for the user, or did not turn up; null for one that waits.
String? inboxItemLookupNote({required InboxItemLookup lookup, required AppLocalizations loc}) => switch (lookup) {
  InboxItemFound(item: InboxOpenItem(handedOverAt: _?)) => loc.sesoriInboxItemWithSesori,
  InboxItemFound(item: InboxOpenPage(:final page)) => switch (page.state) {
    SesoriInboxPageAnswered() => loc.sesoriPageAlreadyAnswered,
    SesoriInboxPageRejected() || SesoriInboxPageWithdrawn() => loc.sesoriPageAlreadyClosed,
    // An unknown one says on its page that the app needs an update.
    SesoriInboxPagePending() || SesoriInboxPageUnknown() => null,
  },
  InboxItemFound(item: InboxOpenTodo(:final todo)) => switch (todo.state) {
    SesoriInboxTodoDone() || SesoriInboxTodoCantDo() || SesoriInboxTodoWithdrawn() => switch (todo.kind) {
      SesoriInboxApproval() => loc.sesoriApprovalAlreadyAnswered,
      SesoriInboxTodoOrdinary() ||
      SesoriInboxTodoMcpSignIn() ||
      SesoriInboxTodoNotification() ||
      SesoriInboxIssueReport() => loc.sesoriTodoAlreadyClosed,
    },
    SesoriInboxTodoOpen() || SesoriInboxTodoUnknown() => null,
  },
  InboxItemGone() => loc.sesoriInboxItemGone,
  InboxItemLookupFailed() => loc.sesoriInboxLoadFailed,
};
