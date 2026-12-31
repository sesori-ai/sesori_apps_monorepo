import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

/// One of several choices of which at most one is [selected], as a row of
/// [PregoGroupedRows].
class const ChoiceRow({
  super.key,
  required final String title,
  required final Widget subtitle,
  required final bool selected,

  /// Shown before the mark, such as what a tap on the selected choice does.
  required final Widget? action,

  /// The choice is on its way to the computer: a spinner takes the mark's place.
  required final bool busy,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: PregoGroupedRow(
        iconDot: null,
        title: Text(title),
        subtitle: DefaultTextStyle.merge(
          style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
          child: subtitle,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: PregoSpacing.md,
          children: [
            ?action,
            if (busy)
              const PregoActivityIndicator(color: null)
            else
              Icon(
                selected ? TablerRegular.circle_check : TablerRegular.circle,
                color: selected ? prego.colors.fgBrandPrimary : prego.colors.textTertiary,
              ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
