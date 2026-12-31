import "package:material_ui/material_ui.dart";

import "../../theme/prego_theme.dart";

/// The room two buttons side by side need for their labels, at normal text size.
const _minWidthForRow = 240.0;

/// A sheet's two buttons: side by side, or [primary] above [secondary] where
/// large text on a narrow screen would cut their labels off.
class const PregoSheetActions({
  required final Widget secondary,
  required final Widget primary,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < MediaQuery.textScalerOf(context).scale(_minWidthForRow)) {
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
