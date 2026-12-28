import "package:flutter/rendering.dart";
import "package:material_ui/material_ui.dart";

/// One entry of a [PregoPressMenuActions].
class const PregoPressMenuAction({
  required final String label,
  required final IconData icon,

  /// May run once the widget that offers it is gone, as a streaming message
  /// rebuilds under its open menu.
  required final VoidCallback onPressed,
});

/// Actions that [child], such as a link in a message, adds ahead of the entries
/// of the context menu opened on it: the [PregoContextMenu] around it, or the
/// right-click menu of the [PregoReadableSelectionArea] it stands in.
class const PregoPressMenuActions({
  super.key,

  /// Builds the actions as the press lands.
  required final ValueGetter<List<PregoPressMenuAction>> actionsBuilder,
  required final Widget child,
}) extends StatelessWidget {
  /// The actions of the innermost widget with some at [globalPosition] inside
  /// [context]'s render box.
  static List<PregoPressMenuAction> at({required BuildContext context, required Offset globalPosition}) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return const [];
    final result = BoxHitTestResult();
    box.hitTest(result, position: box.globalToLocal(globalPosition));
    for (final entry in result.path) {
      if (entry.target case RenderMetaData(metaData: final PregoPressMenuActions actions)) {
        return actions.actionsBuilder();
      }
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) => MetaData(metaData: this, child: child);
}
