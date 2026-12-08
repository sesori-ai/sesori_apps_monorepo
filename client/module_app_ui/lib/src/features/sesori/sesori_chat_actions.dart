import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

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
  required super.child,
}) extends InheritedWidget {
  static SesoriChatActions? maybeOf(BuildContext context) => context.getInheritedWidgetOfExactType<SesoriChatActions>();

  @override
  bool updateShouldNotify(SesoriChatActions oldWidget) => false;
}
