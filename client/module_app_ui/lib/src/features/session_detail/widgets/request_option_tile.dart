import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

/// A tappable answer card, shared by the question sheet and question pages.
/// A null [onTap] shows the card without answering taps, as a read-only page
/// does.
class const RequestChoiceTile({
  super.key,
  required final Color color,
  required final ShapeBorder shape,
  required final VoidCallback? onTap,
  required final Widget child,
  final Key? materialKey,
  final double bottomSpacing = 0,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final inkWell = InkWell(
      mouseCursor: onTap == null ? SystemMouseCursors.basic : WidgetStateMouseCursor.clickable,
      customBorder: shape,
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: child),
    );
    final tile = Material(
      key: materialKey,
      color: color,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: PregoSelectableTapTarget(tappable: onTap != null, child: inkWell),
    );
    return bottomSpacing == 0
        ? tile
        : Padding(
            padding: EdgeInsetsDirectional.only(bottom: bottomSpacing),
            child: tile,
          );
  }
}

/// An option card's shape. The edge keeps an unpicked card visible on a
/// background of its own colour, as in dark mode.
ShapeBorder requestOptionShape({required PregoDesignSystem prego, required bool isSelected}) => RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(PregoRadius.xl),
  side: BorderSide(color: isSelected ? prego.colors.borderBrand : prego.colors.borderSecondary),
);

/// An option's radio or checkbox colour, visible on the card in both modes.
Color requestOptionMarkColor({required PregoDesignSystem prego, required bool isSelected}) =>
    switch ((isSelected, prego.colors.brightness)) {
      (false, _) => prego.colors.fgQuaternary,
      (true, Brightness.light) => prego.colors.fgBrandPrimaryAlt,
      // On the solid blue card.
      (true, Brightness.dark) => prego.colors.textPrimary,
    };

/// The text style of an option's description, below its label. A selected
/// option's card is solid blue in dark mode, too close to the secondary grey.
TextStyle requestOptionDescriptionStyle({required PregoDesignSystem prego, required bool isSelected}) =>
    prego.textTheme.textXs.regular.copyWith(
      color: isSelected ? prego.colors.textPrimary : prego.colors.textSecondary,
    );

/// How a link in an option's description differs from the page's links: blue
/// can't be read on a selected card's solid blue in dark mode.
TextStyle? requestOptionLinkStyle({required PregoDesignSystem prego, required bool isSelected}) =>
    isSelected && prego.colors.brightness == Brightness.dark
    ? TextStyle(
        color: prego.colors.textPrimary,
        decoration: TextDecoration.underline,
        decorationColor: prego.colors.textPrimary,
      )
    : null;

/// One option of a question: a radio for a single choice, a checkbox for a
/// multiple choice. [description] sits below the label, set in
/// [requestOptionDescriptionStyle]; [badge] sits beside the label, and
/// [footer] below the description, such as the option's image. The radio
/// stays level with the label's first line however tall the card grows.
class const RequestOptionTile({
  super.key,
  required final String label,
  required final Widget? description,
  required final bool isMultiple,
  required final bool isSelected,
  required final VoidCallback? onTap,
  required final Widget? badge,
  required final Widget? footer,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final labelStyle = prego.textTheme.textSm.bold.copyWith(fontWeight: .bold);
    // The label's first line as its Text draws it, accessibility line-height
    // override included, so the radio centres on it rather than on the whole
    // card.
    final drawnLabel = resolveTextStyle(context: context, style: labelStyle);
    final labelLineHeight =
        MediaQuery.textScalerOf(context).scale(drawnLabel.fontSize ?? 14) * (drawnLabel.height ?? 1);

    return Semantics(
      selected: isSelected,
      child: RequestChoiceTile(
        bottomSpacing: 8,
        // bgSurface1 so the card reads as raised against the sheet's
        // bgSecondary surface (bgSecondary here would vanish into it). A
        // question page's background is bgSurface1 itself, so the edge is
        // what shows the card there.
        color: isSelected ? prego.colors.bgBrandPrimary : prego.colors.bgSurface1,
        shape: requestOptionShape(prego: prego, isSelected: isSelected),
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: labelLineHeight,
              // The radio may be a little taller than the line; it overflows
              // it evenly into the card's padding.
              child: OverflowBox(
                maxHeight: double.infinity,
                fit: .deferToChild,
                child: Icon(
                  isMultiple
                      ? (isSelected ? TablerSolid.square_rounded_check : TablerRegular.square_rounded)
                      : (isSelected ? TablerRegular.circle_dot : TablerRegular.circle),
                  color: requestOptionMarkColor(prego: prego, isSelected: isSelected),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Wrap(
                    spacing: PregoSpacing.md,
                    runSpacing: PregoSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(label, style: labelStyle),
                      ?badge,
                    ],
                  ),
                  if (description case final description?) ...[
                    const SizedBox(height: 2),
                    description,
                  ],
                  if (footer case final footer?) ...[
                    const SizedBox(height: PregoSpacing.md),
                    footer,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
