import "package:material_ui/material_ui.dart";

import "../theme/prego_theme.dart";

/// A line of small text led by an icon, such as a step of a work item; the
/// text wraps beside the icon. [iconLabel] is what a screen reader says for
/// the icon before the text, for an icon that carries a state such as done.
class const PregoIconTextLine({
  super.key,
  required final IconData icon,
  required final String? iconLabel,
  required final String text,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: PregoSpacing.xxs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: prego.colors.textSecondary, semanticLabel: iconLabel),
            const SizedBox(width: PregoSpacing.md),
            Expanded(
              child: Text(text, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textPrimary)),
            ),
          ],
        ),
      ),
    );
  }
}
