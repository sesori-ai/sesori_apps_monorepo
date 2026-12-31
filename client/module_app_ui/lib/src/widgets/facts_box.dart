import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";

/// Named values under each other in a bordered box.
class const FactsBox({
  super.key,
  required final List<(String, String)> facts,

  /// Room for the longest name.
  required final double labelWidth,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: prego.colors.bgSurface3,
        borderRadius: BorderRadius.circular(PregoRadius.lg),
        border: Border.all(color: prego.colors.borderSecondary),
      ),
      child: Padding(
        padding: const EdgeInsets.all(PregoSpacing.md),
        child: Column(
          spacing: PregoSpacing.sm,
          children: [
            for (final (label, value) in facts)
              _Fact(
                labelWidth: labelWidth,
                label: Text(label, style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textTertiary)),
                value: Text(value, style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary)),
              ),
          ],
        ),
      ),
    );
  }
}

/// A fact's label beside its value, or above it at large text, where a column
/// of its own would break the label's word.
class const _Fact({
  required final double labelWidth,
  required final Widget label,
  required final Widget value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => context.hasLargeText
      ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [label, value])
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: labelWidth, child: label),
            Expanded(child: value),
          ],
        );
}
