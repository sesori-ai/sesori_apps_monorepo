import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriInboxPage;

/// What Sesori's chat can do beyond the transcript, given by the shell that
/// shows it. A chat without it, such as an ordinary session's, leaves its
/// Sesori cards plain: answered pages do not open and Undo is hidden.
class const SesoriChatActions({
  super.key,

  /// Shows the question pages [pageIds] the user answered.
  required final void Function({required List<String> pageIds}) openAnsweredPages,

  /// Takes back Sesori sharing the skill [skillId] with everyone; what came
  /// of it.
  required final Future<SkillShareUndo> Function({required String skillId}) undoSkillShare,

  /// Whether the composer takes the keyboard as the chat opens and whenever
  /// text lands in it, such as an agent's Ask Sesori, with the caret at its
  /// end. Desktop does, where the user types next; the phone does not, where
  /// focusing raises the on-screen keyboard over the chat.
  required final bool composerTakesKeyboard,
  required super.child,
}) extends InheritedWidget {
  static SesoriChatActions? maybeOf(BuildContext context) => context.getInheritedWidgetOfExactType<SesoriChatActions>();

  @override
  bool updateShouldNotify(SesoriChatActions oldWidget) => false;
}

/// Opens the page an answered-pages card names, from [inbox]'s Answered list.
/// Several pages, or one the list no longer holds, show the Questions tab
/// through [showQuestions], where Answered lists them.
void openAnsweredInboxPages({
  required InboxState inbox,
  required List<String> pageIds,
  required void Function({required SesoriInboxPage page}) openPage,
  required VoidCallback showQuestions,
}) {
  final answered = switch (inbox) {
    InboxLoaded(:final answeredPages) => answeredPages,
    InboxLoading() || InboxLoadFailed() => const <SesoriInboxPage>[],
  };
  if (pageIds case [final pageId]) {
    final page = answered.where((page) => page.page.id == pageId).firstOrNull;
    if (page != null) return openPage(page: page);
  }
  showQuestions();
}
