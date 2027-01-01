import "dart:math" as math;

import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

/// Floating pill overlay shown over a detached scrollable, inviting the
/// user to jump back to the follow edge (top or bottom depending on
/// scrollable orientation).
///
/// Bottom-anchored, horizontally centered. Intended to be stacked as
/// an overlay (returned from `FollowDetachScrollable.detachedOverlayBuilder`).
///
/// [tapTargetKey] is applied to the `InkWell` so tests can locate the
/// tappable region directly; the widget's own [key] is for outer
/// element reconciliation.
class const JumpToEdgePill({
  super.key,
  required final Key? tapTargetKey,
  required final String label,
  required final VoidCallback onTap,

  /// Extra distance lifted above the bottom edge so the pill clears a floating
  /// composer overlaid on the scrollable. Zero when nothing overlays the bottom
  /// (e.g. the read-only variant).
  required final double bottomInset,
}) extends StatelessWidget {
  static const double _gap = 12;
  static const double _verticalPadding = 8;
  static const double _iconSize = PregoIconSize.sm;

  static TextStyle _labelStyle(PregoDesignSystem prego) =>
      prego.textTheme.textSm.bold.copyWith(color: prego.colors.textPrimary);

  /// The height the pill needs above its `bottomInset`, from the text size
  /// alone, so a page can tell whether it fits without building it.
  static double extentOf(BuildContext context) {
    final line = TextPainter(
      text: TextSpan(text: " ", style: _labelStyle(context.prego)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    final lineHeight = line.preferredLineHeight;
    line.dispose();
    return _gap + 2 * _verticalPadding + math.max(_iconSize, lineHeight);
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Positioned(
      bottom: _gap + bottomInset,
      left: 16,
      right: 16,
      child: Center(
        // Its own halo, as the controls below it have.
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(PregoRadius.x3l),
            boxShadow: [pregoControlHaloShadow(color: Theme.of(context).scaffoldBackgroundColor)],
          ),
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(PregoRadius.x3l),
            color: prego.colors.bgSurface3,
            child: SelectionContainer.disabled(
              child: InkWell(
                mouseCursor: WidgetStateMouseCursor.clickable,
                key: tapTargetKey,
                borderRadius: BorderRadius.circular(PregoRadius.x3l),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: _verticalPadding),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(TablerRegular.arrow_down, size: _iconSize, color: prego.colors.textPrimary),
                      const SizedBox(width: 6),
                      // Bounded so large text scales or a narrow pane ellipsize the
                      // label instead of overflowing the pill.
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _labelStyle(prego),
                        ),
                      ),
                    ],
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
