import "dart:math" as math;

import "package:material_ui/material_ui.dart";

import "../../icons/tabler_icons.g.dart";
import "../../interactions/prego_interaction_scope.dart";
import "../../theme/prego_theme.dart";
import "../../utils/text_growth.dart";
import "../prego_ellipsis_text.dart";
import "../surfaces/prego_surfaces.dart";
import "prego_voice_send_button.dart" show composerActionRadius;

/// A solid pill that opens a picker: leading glyph, one-line [label], and a
/// trailing unfold caret signalling the popup. Without [onPressed] it only
/// shows the value: no caret and no press feedback.
///
/// Its surface matches the composer's background, border, and elevation on
/// every platform, while its press feedback uses the same Material ripple.
/// The pill fills its parent's width. A long label keeps its end, the part
/// that tells names apart, behind a leading ellipsis.
///
/// Usage:
/// ```dart
/// PregoPickerButton(
///   leadingIcon: TablerRegular.robot,
///   label: selectedAgent,
///   surfaceStyle: PregoComposerSurfaceStyle.subtle,
///   onPressed: toggle,
///   showLabel: true,
/// )
/// ```
class const PregoPickerButton({
  super.key,

  /// The glyph rendered before the label.
  required final IconData leadingIcon,

  /// One-line button text; ellipsized from the start when it doesn't fit.
  required final String label,

  /// Outline emphasis shared with the current composer state.
  required final PregoComposerSurfaceStyle surfaceStyle,

  /// Called when the pill is tapped. Wire this to the menu's open callback, or
  /// pass null for a value that cannot be changed here.
  required final VoidCallback? onPressed,

  /// Whether the label and caret show. Without them the pill is only its
  /// glyph, keeping [label] as its tooltip and accessible name, for rows too
  /// narrow to show a readable label.
  required final bool showLabel,

  /// Draws no surface of its own, for a picker sitting on the composer itself.
  final bool plain = false,
}) extends StatelessWidget {
  /// A control's label is no text to select: a drag over it selects around it.
  @override
  Widget build(BuildContext context) => SelectionContainer.disabled(child: _build(context: context));

  Widget _build({required BuildContext context}) {
    final prego = context.prego;
    final foreground = prego.colors.textSecondary;
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    final borderRadius = BorderRadius.circular(
      plain ? composerActionRadius : (pointer ? PregoRadius.md : PregoRadius.full),
    );
    final onPressed = this.onPressed;
    final labelStyle = prego.textTheme.textXs.medium;
    final baseHeight = pointer ? 28.0 : 36.0;
    // Large text can make the label's line, inside the border, the taller one.
    final height = showLabel
        ? math.max(baseHeight, MediaQuery.textScalerOf(context).lineHeightOf(style: labelStyle) + 2)
        : baseHeight;
    final content = !showLabel
        ? Center(
            child: Icon(leadingIcon, size: PregoIconSize.sm, color: foreground),
          )
        : Padding(
            padding: EdgeInsets.symmetric(horizontal: pointer ? 8 : 12),
            child: Row(
              children: [
                Icon(leadingIcon, size: PregoIconSize.sm, color: foreground),
                const SizedBox(width: 6),
                Expanded(
                  child: PregoEllipsisText(
                    text: label,
                    ellipsis: PregoEllipsis.start,
                    style: labelStyle.copyWith(color: foreground),
                  ),
                ),
                if (onPressed != null) ...[
                  const SizedBox(width: 4),
                  Icon(TablerRegular.selector, size: PregoIconSize.sm, color: foreground),
                ],
              ],
            ),
          );
    final pill = SizedBox(
      width: double.infinity,
      height: height,
      child: DecoratedBox(
        decoration: plain
            ? const BoxDecoration()
            : pregoComposerSurfaceDecoration(prego: prego, style: surfaceStyle, borderRadius: borderRadius),
        child: Padding(
          padding: const EdgeInsets.all(1),
          child: onPressed == null
              ? content
              : Material(
                  color: Colors.transparent,
                  borderRadius: borderRadius,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    mouseCursor: WidgetStateMouseCursor.clickable,
                    onTap: onPressed,
                    borderRadius: borderRadius,
                    child: content,
                  ),
                ),
        ),
      ),
    );
    if (showLabel) return pill;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(button: onPressed != null, label: label, child: pill),
    );
  }
}
