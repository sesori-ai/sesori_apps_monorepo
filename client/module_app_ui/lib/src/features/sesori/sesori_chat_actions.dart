import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriInboxPage, SesoriInboxTodo;
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";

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

/// Opens the page an answered-pages card names, from [inbox]'s With Sesori or
/// Answered list. Several pages, or one the lists no longer hold, show the
/// Inbox through [showInbox], with the lists that hold them unfolded.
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
  _unfoldWithSesori(inbox: inbox, ids: pageIds);
  inbox.setExpanded(section: InboxSettledSection.answeredPages, expanded: true);
  showInbox();
}

/// Unfolds With Sesori when it holds any of the items [ids].
void _unfoldWithSesori({required InboxCubit inbox, required List<String> ids}) {
  if (inbox.state case final InboxLoaded loaded when ids.any((id) => loaded.isWithSesori(id: id))) {
    inbox.setExpanded(section: InboxSettledSection.withSesori, expanded: true);
  }
}

/// Opens the To-do [todoId] from [inbox]'s lists, where a closed one opens
/// read-only. One the loaded lists don't hold while older closed To-dos are
/// still to load shows them through [showClosedTodos], the Inbox with Closed
/// unfolded, where "Show older" reaches it. One missing with nothing older
/// left says so through [showGone], so the tap still answers. Lists still
/// loading, or failed, show the Inbox through [showInbox], with its spinner
/// or Retry.
void openInboxTodo({
  required InboxState inbox,
  required String todoId,
  required void Function({required SesoriInboxTodo todo}) openTodo,
  required VoidCallback showInbox,
  required VoidCallback showClosedTodos,
  required VoidCallback showGone,
}) {
  switch (inbox) {
    case final InboxLoaded loaded:
      final todo = loaded.todoById(id: todoId);
      if (todo != null) return openTodo(todo: todo);
      if (loaded.olderTodos is InboxOlderNone) return showGone();
      showClosedTodos();
    case InboxLoading() || InboxLoadFailed():
      showInbox();
  }
}

/// Opens the To-do a settled-To-dos card names, as [openInboxTodo]. Several
/// show the Inbox with Closed unfolded through [showClosedTodos], and With
/// Sesori too when it holds any, as several answered pages do with Answered.
void openSettledInboxTodos({
  required InboxCubit inbox,
  required List<String> todoIds,
  required void Function({required SesoriInboxTodo todo}) openTodo,
  required VoidCallback showClosedTodos,
  required VoidCallback showGone,
}) {
  if (todoIds case [final todoId]) {
    // The card names a closed To-do, so lists still loading show Closed.
    return openInboxTodo(
      inbox: inbox.state,
      todoId: todoId,
      openTodo: openTodo,
      showInbox: showClosedTodos,
      showClosedTodos: showClosedTodos,
      showGone: showGone,
    );
  }
  _unfoldWithSesori(inbox: inbox, ids: todoIds);
  showClosedTodos();
}

/// Tells the user the To-do a card names is no longer in the lists.
void showSesoriTodoGone({required BuildContext context}) => PregoPopupAlertPresenter.of(context).show(
  title: context.loc.sesoriChatTodoGone,
  content: const PregoPopupAlertContent(),
  variant: PregoPopupAlertsNotificationsVariant.info,
);
