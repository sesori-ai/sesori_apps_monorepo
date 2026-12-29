import "package:material_ui/material_ui.dart";

import "prego_interaction_scope.dart";

/// A control that works while it is held under a finger, and that a mouse
/// clicks on and off again. Assistive technologies cannot express the hold, so
/// they toggle it too.
class const PregoHoldOrClick({
  super.key,
  required final bool enabled,
  required final String semanticLabel,

  /// Under a pointer, which presses it itself.
  required final Widget clicked,

  /// Under a finger, whose touches come to the callbacks below.
  required final Widget held,
  required final VoidCallback onToggle,
  required final PointerDownEventListener onPointerDown,
  required final PointerMoveEventListener onPointerMove,
  required final PointerUpEventListener onPointerUp,
  required final PointerCancelEventListener onPointerCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (PregoInteractionScope.of(context)) {
    PregoInteractionMode.pointer => clicked,
    PregoInteractionMode.touch => Semantics(
      button: true,
      label: semanticLabel,
      enabled: enabled,
      excludeSemantics: true,
      onTap: enabled ? onToggle : null,
      // Claims vertical drags that start on it, so a hold that drifts neither
      // scrolls nor dismisses what the control is on.
      child: GestureDetector(
        onVerticalDragStart: (_) {},
        child: Listener(
          onPointerDown: enabled ? onPointerDown : null,
          onPointerMove: onPointerMove,
          onPointerUp: onPointerUp,
          onPointerCancel: onPointerCancel,
          child: held,
        ),
      ),
    ),
  };
}
