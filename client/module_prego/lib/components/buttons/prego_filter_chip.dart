import "package:material_ui/material_ui.dart";

import "../../motion/prego_reduced_motion.dart";
import "../../theme/prego_theme.dart";
import "../../utils/text_growth.dart";

/// How much room a [PregoFilterChip] takes.
enum PregoFilterChipSize() {
  /// For a row of names that scrolls, as the calendar's.
  wide,

  /// For a few fixed filters side by side on a phone.
  regular,

  /// For a narrow panel under a pointer.
  small,
}

/// One choice of a filter row, with how many items it has when [count] is
/// given.
class const PregoFilterChip({
  super.key,
  required final String text,
  required final int? count,
  required final bool isSelected,
  required final PregoFilterChipSize size,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  /// The least height a chip answers taps in on touch, the platforms' minimum
  /// touch target.
  static const double tapHeight = 44;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final duration = prefersReducedMotion(context) ? Duration.zero : const Duration(milliseconds: 200);
    final foreground = isSelected ? prego.colors.textWhite : prego.colors.textPrimary;
    final (horizontalPadding, textStyle, minHeight) = switch (size) {
      PregoFilterChipSize.wide => (PregoSpacing.xl, prego.textTheme.textSm.medium, tapHeight),
      PregoFilterChipSize.regular => (PregoSpacing.lg, prego.textTheme.textSm.medium, tapHeight),
      PregoFilterChipSize.small => (PregoSpacing.md, prego.textTheme.textXs.medium, 0.0),
    };
    // Fully round on one line. A label that wraps keeps these corners, so its
    // text stays clear of the curve.
    final lineHeight = (textStyle.fontSize ?? kDefaultFontSize) * (textStyle.height ?? 1);
    final growth = MediaQuery.textScalerOf(context).growthOf(style: textStyle);
    final borderRadius = BorderRadius.circular((lineHeight * growth).ceilToDouble() / 2 + PregoSpacing.sm + 1);
    // A chip is a control: a drag over the page selects around its label.
    return SelectionContainer.disabled(
      // One button to a screen reader, its label included.
      child: MergeSemantics(
        child: Semantics(
          selected: isSelected,
          button: true,
          // The tap target is taller than the chip, so a tap just above or
          // below it still lands.
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight),
                child: Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      mouseCursor: WidgetStateMouseCursor.clickable,
                      onTap: onTap,
                      borderRadius: borderRadius,
                      child: AnimatedContainer(
                        duration: duration,
                        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: PregoSpacing.sm),
                        decoration: BoxDecoration(
                          color: isSelected ? prego.colors.bgBrandSolid : prego.colors.bgSurface3,
                          borderRadius: borderRadius,
                          border: Border.all(
                            color: isSelected ? prego.colors.bgBrandSolid : prego.colors.borderSecondary,
                          ),
                        ),
                        child: AnimatedDefaultTextStyle(
                          duration: duration,
                          style: textStyle.copyWith(color: foreground),
                          child: Text.rich(
                            TextSpan(
                              text: text,
                              children: [
                                if (count case final count?)
                                  TextSpan(
                                    text: " $count",
                                    style: isSelected ? null : TextStyle(color: prego.colors.textTertiary),
                                  ),
                              ],
                            ),
                            textWidthBasis: TextWidthBasis.longestLine,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
