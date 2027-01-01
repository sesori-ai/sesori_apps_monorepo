import "package:material_ui/material_ui.dart";

import "../../theme/prego_theme.dart";

/// A small bordered label chip matching the Figma `pregoTags` component.
///
/// Renders an optional 14px leading glyph and a tertiary `text-xs` caption
/// inside a hairline-bordered rounded rectangle, e.g. the auth-provider badge
/// beside the account name in settings. An [accent] tag stands out instead:
/// its glyph and caption take the colour, over a light tint of it.
class const PregoTag({
  super.key,

  /// Optional leading glyph, rendered at 14px in the caption's colour.
  final IconData? icon,

  /// What the glyph says to a screen reader; null when it says no more than
  /// the caption.
  final String? iconSemanticLabel,

  /// The tag caption.
  required final String label,

  /// The colour of an accent tag; null for the plain, tertiary one.
  required final Color? accent,

  /// The caption's colour on a plain tag; null for the tertiary one.
  final Color? foreground,
}) extends StatelessWidget {
  /// How strongly an accent tag's fill and border show its colour.
  static const double _accentFillAlpha = 0.12;
  static const double _accentBorderAlpha = 0.32;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final icon = this.icon;
    final accent = this.accent;
    final foreground = accent ?? this.foreground ?? prego.colors.textTertiary;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent?.withValues(alpha: _accentFillAlpha),
        border: Border.all(color: accent?.withValues(alpha: _accentBorderAlpha) ?? prego.colors.borderPrimary),
        borderRadius: BorderRadius.circular(PregoRadius.sm),
      ),
      child: Padding(
        // A glyph has room of its own at the start, which the label lacks.
        padding: EdgeInsetsDirectional.fromSTEB(
          PregoSpacing.xs,
          PregoSpacing.xxs,
          icon == null ? PregoSpacing.xs : PregoSpacing.sm,
          PregoSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: PregoIconSize.sm, color: foreground, semanticLabel: iconSemanticLabel),
              const SizedBox(width: PregoSpacing.xs),
            ],
            // A label wider than the space it gets ends in an ellipsis; at
            // large text sizes it takes a second line first.
            Flexible(
              child: Text(
                label,
                maxLines: MediaQuery.textScalerOf(context).scale(10) > 13 ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: (accent == null ? prego.textTheme.textXs.regular : prego.textTheme.textXs.medium).copyWith(
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
