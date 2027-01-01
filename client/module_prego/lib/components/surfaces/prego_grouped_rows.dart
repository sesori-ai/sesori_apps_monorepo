/// Grouped settings surfaces from the Figma settings redesign.
///
/// Unlike [PregoCard], these surfaces are deliberately flat on every platform:
/// the settings screens specify solid `bg-surface-3` cards on the `bg-surface-1`
/// page background rather than liquid glass.
library;

import "package:material_ui/material_ui.dart";

import "../../interactions/prego_interaction_scope.dart";
import "../../interactions/prego_selectable_tap_target.dart";
import "../../motion/prego_reduced_motion.dart";
import "../../theme/prego_theme.dart";
import "../loaders/prego_activity_indicator.dart";

/// Minimum height of a row without a subtitle.
const double _rowMinHeight = 52.0;

/// Minimum height of a row with a subtitle (and of the account row).
const double _tallRowMinHeight = 68.0;

/// Width of the leading icon slot.
const double _leadingSlotWidth = 24.0;

/// Size of the leading glyph inside its slot.
const double _leadingIconSize = 20.0;

/// The same rows under a pointer: denser, with a smaller glyph.
const double _pointerRowMinHeight = 44.0;
const double _pointerTallRowMinHeight = 56.0;
const double _pointerLeadingIconSize = 16.0;

/// The [PregoGroupedRow.iconDot]'s diameter.
const double _iconDotSize = 8.0;

/// How long the leading glyph and the busy spinner take to swap.
const Duration _busySwapDuration = Duration(milliseconds: 180);

/// A solid rounded card hosting grouped settings rows (Figma "Grouped Rows").
class const PregoGroupedRows({
  super.key,

  /// Rows rendered with dividers between children.
  required final List<Widget> children,
  final Color? color,
  final bool showDividers = true,
}) extends StatelessWidget {
  /// The card's corner radius, for a card built row by row that must match it.
  static double cornerRadiusOf(BuildContext context) =>
      // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
      PregoInteractionScope.of(context) == PregoInteractionMode.pointer ? PregoRadius.xl : PregoRadius.x5l;

  /// The card's edge: white on near-white needs one, while dark surfaces step
  /// apart by fill.
  static BorderSide edgeOf(BuildContext context) =>
      // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
      PregoInteractionScope.of(context) == PregoInteractionMode.pointer && context.prego.colors.brightness == .light
      ? BorderSide(color: context.prego.colors.pointerHairline)
      : BorderSide.none;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? context.prego.colors.bgSurface3,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cornerRadiusOf(context)),
        side: edgeOf(context),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < children.length; index++)
            PregoGroupedRowPosition(
              key: switch (children[index].key) {
                final key? => ValueKey<Key>(key),
                null => null,
              },
              isLast: !showDividers || index == children.length - 1,
              child: children[index],
            ),
        ],
      ),
    );
  }
}

/// Tells the [PregoGroupedRow]s below it whether they end their card, which
/// drops the divider under them. [PregoGroupedRows] places one per child; a
/// card whose rows come from a nested list (an animated one) places one per
/// row itself.
class const PregoGroupedRowPosition({super.key, required final bool isLast, required super.child})
    extends InheritedWidget {
  static bool isLastOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PregoGroupedRowPosition>()?.isLast ?? false;

  @override
  bool updateShouldNotify(PregoGroupedRowPosition oldWidget) => isLast != oldWidget.isLast;
}

/// A settings row (Figma "Row"): optional 20px leading glyph (16px under a pointer), `text-md` title,
/// optional `text-xs` subtitle, and a trailing slot (chevron, switch, …).
class const PregoGroupedRow({
  super.key,

  /// Leading glyph rendered at 20px, 16px under a pointer, in the tertiary text colour. Ignored when
  /// [leading] is provided.
  final IconData? icon,

  /// Shows [icon] and [title] in the error colour, for a row that destroys something.
  final bool destructive = false,

  /// Swaps [icon] for a spinner of the same size, crossfading, while the row's
  /// action is under way. The row keeps its size and stays tappable.
  final bool busy = false,

  /// A small dot in this colour on [icon]'s top end corner, such as an unread
  /// mark; none when null. Ignored when [leading] is provided.
  required final Color? iconDot,

  /// Custom leading widget (e.g. an avatar). Takes precedence over [icon].
  final Widget? leading,

  /// Width [leading] occupies, so the divider starts under the title.
  final double leadingWidth = _leadingSlotWidth,
  required final Widget title,
  final Widget? subtitle,

  /// Trailing slot. Icon descendants default to 20px in the tertiary colour.
  final Widget? trailing,
  final VoidCallback? onTap,

  /// Whether a tappable row's text is worth copying, as a To-do's summary is,
  /// rather than a settings label. How it selects is [PregoSelectableTapTarget]'s.
  final bool selectableText = false,
  final double? minHeight,

  /// Vertical content inset, independently of the minimum row height.
  final double verticalPadding = PregoSpacing.md,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final subtitle = this.subtitle;
    final trailing = this.trailing;
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    final glyphSize = pointer ? _pointerLeadingIconSize : _leadingIconSize;
    final leading =
        this.leading ??
        switch (icon) {
          final glyph? => SizedBox(
            width: _leadingSlotWidth,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                AnimatedSwitcher(
                  duration: prefersReducedMotion(context) ? Duration.zero : _busySwapDuration,
                  child: busy
                      ? SizedBox.square(
                          dimension: glyphSize,
                          child: const PregoActivityIndicator(color: null),
                        )
                      : Icon(
                          glyph,
                          size: glyphSize,
                          color: destructive ? prego.colors.textErrorPrimary : prego.colors.textTertiary,
                        ),
                ),
                PositionedDirectional(
                  top: 0,
                  end: 0,
                  child: AnimatedSwitcher(
                    duration: prefersReducedMotion(context) ? Duration.zero : _busySwapDuration,
                    child: switch (iconDot) {
                      final dot? => SizedBox.square(
                        key: const Key("prego-grouped-row-icon-dot"),
                        dimension: _iconDotSize,
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                        ),
                      ),
                      null => const SizedBox.square(dimension: _iconDotSize),
                    },
                  ),
                ),
              ],
            ),
          ),
          null => null,
        };

    final row = Row(
      children: [
        if (leading != null) ...[
          leading,
          const SizedBox(width: PregoSpacing.md),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              DefaultTextStyle(
                style: prego.textTheme.textMd.regular.copyWith(
                  color: destructive ? prego.colors.textErrorPrimary : prego.colors.textPrimary,
                ),
                child: title,
              ),
              if (subtitle != null)
                DefaultTextStyle(
                  style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textSecondary),
                  child: subtitle,
                ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: PregoSpacing.md),
          IconTheme(
            data: IconThemeData(color: prego.colors.textTertiary, size: glyphSize),
            child: trailing,
          ),
        ],
      ],
    );

    Widget tile = Container(
      constraints: BoxConstraints(
        minHeight:
            minHeight ??
            switch ((pointer, subtitle != null)) {
              (false, false) => _rowMinHeight,
              (false, true) => _tallRowMinHeight,
              (true, false) => _pointerRowMinHeight,
              (true, true) => _pointerTallRowMinHeight,
            },
      ),
      padding: EdgeInsets.symmetric(
        horizontal: PregoSpacing.xl,
        vertical: verticalPadding,
      ),
      alignment: AlignmentDirectional.centerStart,
      child: row,
    );
    if (onTap != null) {
      // A tappable row is a control: a drag over the page selects around it,
      // and a click stays the row's. A read-only row's text stays selectable.
      final inkWell = InkWell(mouseCursor: WidgetStateMouseCursor.clickable, onTap: onTap, child: tile);
      tile = selectableText
          ? PregoSelectableTapTarget(tappable: true, child: inkWell)
          : SelectionContainer.disabled(child: inkWell);
    }

    if (PregoGroupedRowPosition.isLastOf(context)) return tile;

    // Hairline between rows, aligned with the title column like the Figma
    // rows' top border (which starts after the leading slot).
    final dividerIndent = PregoSpacing.xl + (leading != null ? leadingWidth + PregoSpacing.md : 0.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tile,
        ExcludeSemantics(
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: dividerIndent, end: PregoSpacing.xl),
            child: ColoredBox(
              color: context.prego.colors.borderSecondary,
              child: const SizedBox(height: 1),
            ),
          ),
        ),
      ],
    );
  }
}
