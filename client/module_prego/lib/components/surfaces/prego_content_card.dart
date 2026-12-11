import "package:material_ui/material_ui.dart";

import "../../theme/prego_theme.dart";

/// A bordered card in a list of cards, such as an agent's work items, with
/// room below it for the next one.
class const PregoContentCard({super.key, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Container(
      margin: const EdgeInsets.only(bottom: PregoSpacing.lg),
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

/// A line of small text led by an icon, such as a step of a work item; the
/// text wraps beside the icon.
class const PregoIconTextLine({super.key, required final IconData icon, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: PregoSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: prego.colors.textSecondary),
          const SizedBox(width: PregoSpacing.md),
          Expanded(
            child: Text(text, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
