import "package:sesori_shared/sesori_shared.dart";

/// An inbox as the bridge sends one with nothing older left: the settled
/// totals count the settled [pages] and [todos], and there are no cursors.
SesoriInbox completeInbox({required List<SesoriInboxPage> pages, required List<SesoriInboxTodo> todos}) {
  return SesoriInbox(
    pages: pages,
    todos: todos,
    settledPageCount: pages.where((page) => page.state is! SesoriInboxPagePending).length,
    settledTodoCount: todos.where((todo) => todo.state is! SesoriInboxTodoOpen).length,
    olderPages: null,
    olderTodos: null,
    unread: null,
    handedOverPages: null,
    handedOverTodos: null,
  );
}
