import "package:material_ui/material_ui.dart";

import "../components/prego_readable_selection_area.dart";
import "prego_interaction_scope.dart";

/// A tap target whose text is worth copying, such as a To-do row's title, an
/// option's description or a card in a chat.
///
/// Under a pointer a drag over its text selects it, with the page's text
/// around it, while a click still goes to the target, and the pointer keeps
/// the target's hand over the text. Under touch a tappable target's text stays
/// out of the selection, so a long press is the target's alone; an inert one's
/// text selects with the page's, as plain text does.
class const PregoSelectableTapTarget({
  super.key,

  /// Whether the target takes a tap now. An inert target's text is plain text.
  required final bool tappable,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return switch (PregoInteractionScope.of(context)) {
      PregoInteractionMode.pointer => PregoReadableSelectionArea(
        child: tappable ? DefaultSelectionStyle.merge(mouseCursor: SystemMouseCursors.click, child: child) : child,
      ),
      PregoInteractionMode.touch => tappable ? SelectionContainer.disabled(child: child) : child,
    };
  }
}
