import "package:flutter/rendering.dart";
import "package:material_ui/material_ui.dart";

/// An action that [child], such as a link in a message, adds ahead of the
/// entries of the context menu opened on it: the [PregoContextMenu] around it,
/// or the right-click menu of the [PregoReadableSelectionArea] it stands in.
class const PregoPressMenuAction({
  super.key,
  required final String label,
  required final IconData icon,

  /// May run once [child] is gone, as a streaming message rebuilds under its
  /// open menu.
  required final VoidCallback onPressed,
  required final Widget child,
}) extends StatelessWidget {
  /// The innermost action at [globalPosition] inside [context]'s render box.
  static PregoPressMenuAction? at({required BuildContext context, required Offset globalPosition}) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final result = BoxHitTestResult();
    box.hitTest(result, position: box.globalToLocal(globalPosition));
    for (final entry in result.path) {
      if (entry.target case RenderMetaData(metaData: final PregoPressMenuAction action)) return action;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => MetaData(metaData: this, child: child);
}
