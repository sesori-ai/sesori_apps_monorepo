import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

/// One row's slice of its group's rounded card, so the card is built row by
/// row with the list.
class const GroupedCardSegment({
  super.key,
  required final bool isFirst,
  required final bool isLast,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final radius = Radius.circular(PregoGroupedRows.cornerRadiusOf(context));
    final borderRadius = BorderRadius.vertical(
      top: isFirst ? radius : Radius.zero,
      bottom: isLast ? radius : Radius.zero,
    );
    final edge = PregoGroupedRows.edgeOf(context);
    return PregoGroupedRowPosition(
      isLast: isLast,
      // Each slice draws its part of the card's edge, so the slices read as
      // one card.
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: Border(
            left: edge,
            right: edge,
            top: isFirst ? edge : BorderSide.none,
            bottom: isLast ? edge : BorderSide.none,
          ),
        ),
        child: Material(
          color: context.prego.colors.bgSurface3,
          clipBehavior: Clip.antiAlias,
          borderRadius: borderRadius,
          child: child,
        ),
      ),
    );
  }
}
