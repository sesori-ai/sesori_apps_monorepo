import "package:material_ui/material_ui.dart";

import "../../theme/prego_theme.dart";
import "../../utils/text_growth.dart";

/// A sheet's two buttons: side by side, or [primary] above [secondary] where
/// large text on a narrow screen would cut their labels off.
class const PregoSheetActions({
  required final Widget secondary,
  required final Widget primary,

  /// The least width the two need side by side at normal text size. Longer
  /// labels than "Cancel" and "Remove" need more.
  final double minWidthForRow = 240,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // The buttons' label style, at the size sheets use.
      final growth = MediaQuery.textScalerOf(context).growthOf(style: context.prego.textTheme.textMd.bold);
      if (constraints.maxWidth < minWidthForRow * growth) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: PregoSpacing.md,
          children: [primary, secondary],
        );
      }
      return Row(
        spacing: PregoSpacing.md,
        children: [
          Expanded(child: secondary),
          Expanded(child: primary),
        ],
      );
    },
  );
}
