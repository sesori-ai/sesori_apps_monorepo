import "dart:math" as math;

import "package:material_ui/material_ui.dart";

import "../../interactions/prego_interaction_scope.dart";
import "../../theme/prego_theme.dart";
import "../../utils/text_growth.dart";
import "../surfaces/prego_surfaces.dart";

/// Quiet pill in the composer's model row: a glyph and a short label on the
/// composer surface, for session states the user may want to inspect. Without
/// [showLabel] it is a square glyph button that keeps [label] as its tooltip
/// and accessible name, for rows too narrow to spare the text. [isWarning]
/// tints the glyph and label for a state that trades safety for speed.
class const PregoComposerChip({
  super.key,
  required final IconData icon,
  required final String label,
  required final bool showLabel,
  required final bool isWarning,
  required final PregoComposerSurfaceStyle surfaceStyle,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  /// A control's label is no text to select: a drag over it selects around it.
  @override
  Widget build(BuildContext context) => SelectionContainer.disabled(child: _build(context: context));

  Widget _build({required BuildContext context}) {
    final prego = context.prego;
    final foreground = isWarning ? prego.colors.textWarningPrimary : prego.colors.textSecondary;
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    final labelStyle = prego.textTheme.textXs.medium;
    final baseHeight = pointer ? 28.0 : 36.0;
    // Large text can make the label's line, inside the border, the taller one.
    final height = showLabel
        ? math.max(baseHeight, MediaQuery.textScalerOf(context).lineHeightOf(style: labelStyle) + 2)
        : baseHeight;
    final borderRadius = BorderRadius.circular(pointer ? PregoRadius.md : PregoRadius.full);
    final glyph = Icon(
      icon,
      size: PregoIconSize.sm,
      color: isWarning ? prego.colors.fgWarningPrimary : prego.colors.textSecondary,
    );
    final pill = DecoratedBox(
      decoration: pregoComposerSurfaceDecoration(prego: prego, style: surfaceStyle, borderRadius: borderRadius),
      child: Padding(
        padding: const EdgeInsets.all(1),
        child: Material(
          color: Colors.transparent,
          borderRadius: borderRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            onTap: onPressed,
            borderRadius: borderRadius,
            child: showLabel
                ? Padding(
                    padding: EdgeInsets.symmetric(horizontal: pointer ? 8 : 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        glyph,
                        // Ends in an ellipsis when the chip's place is narrower than its label.
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: labelStyle.copyWith(color: foreground),
                          ),
                        ),
                      ],
                    ),
                  )
                : Center(child: glyph),
          ),
        ),
      ),
    );
    if (showLabel) {
      return Semantics(
        button: true,
        child: SizedBox(height: height, child: pill),
      );
    }
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: label,
        child: SizedBox.square(dimension: height, child: pill),
      ),
    );
  }
}
