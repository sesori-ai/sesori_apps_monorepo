import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

/// [child] with a chevron after it, opening what it is about on a tap. Its
/// text stays selectable under a pointer when [selectableText], as a message
/// line's is worth copying.
class const TranscriptLinkRow({
  super.key,
  required final bool selectableText,
  required final VoidCallback onTap,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final target = InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      borderRadius: BorderRadius.circular(PregoRadius.xs),
      onTap: onTap,
      // A button's minimum tap target, which the step row already has.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            Expanded(child: child),
            Icon(TablerRegular.chevron_right, size: PregoIconSize.md, color: context.prego.colors.textSecondary),
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: selectableText
            ? PregoSelectableTapTarget(tappable: true, child: target)
            : SelectionContainer.disabled(child: target),
      ),
    );
  }
}
