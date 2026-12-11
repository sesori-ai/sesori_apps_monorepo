import "package:material_ui/material_ui.dart";

import "../../theme/prego_theme.dart";

/// A bordered card for a block of content, such as one of an agent's work
/// items. Whoever lists several spaces them.
class const PregoContentCard({super.key, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Container(
      padding: const EdgeInsets.all(PregoSpacing.xl),
      decoration: BoxDecoration(
        color: prego.colors.bgSurface3,
        borderRadius: BorderRadius.circular(PregoRadius.x2l),
        border: Border.all(color: prego.colors.borderSecondary),
      ),
      child: child,
    );
  }
}
