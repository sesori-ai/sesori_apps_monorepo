import "dart:math";

import "package:material_ui/material_ui.dart";

/// A [SafeArea] that insets both sides by the larger side inset, so centred
/// content stays centred on the screen where the safe area is one-sided, such
/// as beside a foldable's camera.
class const PregoCentredSafeArea({super.key, final bool top = true, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return SafeArea(
      top: top,
      left: false,
      right: false,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: max(padding.left, padding.right)),
        child: child,
      ),
    );
  }
}
