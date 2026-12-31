import "dart:math" as math;

import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";

import "../../module_prego.dart";

/// How the [PregoTopNavigationSheets] title (and subtitle) are aligned across the
/// bar: [center] mirrors [PregoTopNavigation]'s centred title, [start] pins the
/// block to the leading edge (the Figma "Title 2 Line Left" style).
enum PregoSheetTitleAlignment() {
  center,
  start,
}

/// The header of [PregoBottomSheet] — the Figma `pregoTopNavigationSheets`
/// component: a drag [showGrabber] pill above a fixed nav row with an optional
/// leading back button, a centred-or-leading title (+ optional [subtitle]), and
/// trailing [actions] plus the close button.
///
/// It is the sheet counterpart to [PregoTopNavigation]: same transparent bar
/// with glass buttons ([PregoButtonsIconGlass]), but with a drag grabber instead
/// of a large collapsing title. It is a fixed, self-contained header — it never
/// collapses on scroll — so a sheet body can scroll behind it (see
/// [PregoBottomSheet]).
///
/// The close button ([TablerRegular.x], wired to [onClose]) sits on the trailing
/// edge, after [actions]. In-sheet navigation ([onBack]) adds a leading back
/// arrow ([TablerRegular.arrow_left]) beside it: the two answer different
/// questions — back steps within the sheet, close leaves it — so a sheet that
/// navigates keeps both, as the Figma browser states do.
///
/// Leading resolution (first match wins):
/// 1. an explicit [leading] widget;
/// 2. a glass back button wired to [onBack], for in-sheet navigation.
///
/// The back/close affordances announce the platform's standard
/// back/close tooltips so screen readers describe them without a bespoke string.
class const PregoTopNavigationSheets({
  super.key,

  /// Primary title, in `text-primary`. [alignment] picks the scale:
  /// `text-lg / bold` centred, the quieter `text-md / medium` start-aligned.
  required final String title,

  /// Optional second line, in the scale [alignment] picks: `text-md / regular /
  /// text-secondary` centred, `text-xs / regular / text-tertiary`
  /// start-aligned. A `null` or empty value renders the title on its own.
  final String? subtitle,

  /// Whether the title block is centred across the bar or pinned to the leading
  /// edge. Defaults to [PregoSheetTitleAlignment.center].
  final PregoSheetTitleAlignment alignment = PregoSheetTitleAlignment.center,

  /// Whether to render the drag grabber pill above the nav row. Defaults to
  /// `true`. The grabber is decorative — dragging it dismisses the sheet, but
  /// the affordance is owned by the enclosing modal, not this widget.
  final bool showGrabber = true,

  /// Renders a glass close button (`x`) on the trailing edge that invokes this
  /// callback. It lives in the trailing slot, so neither [leading] nor [onBack]
  /// suppresses it.
  final VoidCallback? onClose,

  /// Renders a glass back button (`arrow-left`) in the leading slot that invokes
  /// this callback, for stepping back within the sheet.
  final VoidCallback? onBack,

  /// Trailing bar actions. Build these with [PregoButtonsIconGlass] so they
  /// match the leading button.
  final List<Widget>? actions,

  /// Overrides the leading slot entirely. Takes precedence over [onBack]'s back
  /// arrow. It governs only the leading slot, so it leaves the trailing
  /// [onClose] button untouched.
  final Widget? leading,

  /// Whether a title too wide for one line takes more at large text sizes;
  /// false where the sheet's body needs all the room there is.
  final bool titleMayWrap = true,
}) extends StatelessWidget implements PreferredSizeWidget {
  /// Height of the drag-grabber block above the nav row.
  static const double grabberBlockHeight = PregoSheetGrabber.blockHeight;

  /// Height of the nav (controls) row — matches the glass button diameter.
  static const double controlsRowHeight = 44;

  /// The widest a sheet gets on a big screen, as [BottomSheet] caps it.
  static const double _maxSheetWidth = 640;

  static bool _isLargeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) >= 1.5;

  bool get _hasSubtitle => subtitle?.isNotEmpty ?? false;

  /// How many lines the title takes: at large text sizes as many as it needs,
  /// in [lineHeight] each, while the header leaves half the screen to the sheet.
  /// Beside [actions] or a [leading] of unknown width it stays on one line, and
  /// so it does above a [subtitle].
  int _titleLines(BuildContext context, {required double lineHeight}) {
    if (!titleMayWrap || !_isLargeText(context) || _hasSubtitle || actions != null || leading != null) return 1;
    final buttons = [onBack, onClose].nonNulls.length * controlsRowHeight;
    // The bar's own padding, then the title's gap to the buttons.
    const padding = PregoSpacing.xl * 4;
    final room = math.min(MediaQuery.widthOf(context), _maxSheetWidth) - padding - buttons;
    final painter = TextPainter(
      text: TextSpan(
        text: title,
        style: _SheetTitle.styleOf(context, alignment: alignment),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: math.max(0, room));
    final needed = painter.computeLineMetrics().length;
    painter.dispose();
    return needed.clamp(1, math.max(1, MediaQuery.heightOf(context) / 2 ~/ lineHeight));
  }

  /// The controls row's height, [controlsRowHeight] or more at large text sizes
  /// when the title needs it, and the title's lines.
  ({double height, int titleLines}) _controlsOf(BuildContext context) {
    final titleSize = context.prego.textTheme.textLg.bold.fontSize;
    if (titleSize == null || !_isLargeText(context)) return (height: controlsRowHeight, titleLines: 1);
    // Text lays out in lines of whole pixels.
    final line = (MediaQuery.textScalerOf(context).scale(titleSize) * _titleLineHeight).ceilToDouble();
    final titleLines = _titleLines(context, lineHeight: line);
    return (
      height: math.max(controlsRowHeight, line * (titleLines + (_hasSubtitle ? 1 : 0))),
      titleLines: titleLines,
    );
  }

  /// Total header height, exposed so [PregoBottomSheet] can reserve the space
  /// its body must scroll behind.
  double heightOf(BuildContext context) => grabberBlockHeight + _controlsOf(context).height;

  /// Line-height multiplier for the title/subtitle, overriding the body-text
  /// leading so a two-line title+subtitle stack fits the fixed
  /// [controlsRowHeight] on every platform (mirrors [PregoNavTitle]'s rationale
  /// for the taller top bar).
  static const double _titleLineHeight = 1.2;

  @override
  Size get preferredSize => Size.fromHeight(showGrabber ? grabberBlockHeight + controlsRowHeight : controlsRowHeight);

  @override
  Widget build(BuildContext context) {
    final leading = _resolveLeading(context);
    final trailing = _resolveTrailing(context);
    final isCenter = alignment == PregoSheetTitleAlignment.center;
    final (:height, :titleLines) = _controlsOf(context);

    // Same layout PregoTopNavigation uses: hand NavigationToolbar a single
    // full-width row so the centred title is centred across the whole bar (not
    // just the gap between side widgets), and shifted only if it would overlap.
    final controls = SizedBox(
      height: height,
      child: NavigationToolbar(
        centerMiddle: isCenter,
        // The title carries its own gap to the side buttons, as in
        // PregoTopNavigation.
        middleSpacing: 0,
        // NavigationToolbar stretches its leading slot full-height and
        // top-aligns it, which would squash the circular glass button; wrap in
        // an [Align] (widthFactor 1) to keep it its natural size, centred.
        leading: leading == null ? null : Align(widthFactor: 1, child: leading),
        middle: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl),
          child: _SheetTitle(
            title: title,
            subtitle: subtitle,
            alignment: alignment,
            lineHeight: _titleLineHeight,
            titleLines: titleLines,
          ),
        ),
        trailing: trailing,
      ),
    );

    // Force the glass buttons to render their own layer, exactly as
    // [GlassAppBar] does. Unlike the top bar, a sheet header has no
    // enclosing [GlassScaffold]/[GlassPage] (a modal route sits outside the
    // page), so without this the buttons would have no glass layer to join.
    return GlassIsolationScope(
      isolated: true,
      child: Padding(
        // Leading/trailing buttons sit 16pt from the bar edges.
        padding: const EdgeInsetsDirectional.symmetric(horizontal: PregoSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showGrabber) const PregoSheetGrabber(),
            controls,
          ],
        ),
      ),
    );
  }

  /// Resolves the leading bar button. Always renders the app's glass button
  /// ([PregoButtonsIconGlass]) so the affordance matches the design on every
  /// screen, announcing the platform's standard back/close tooltip.
  Widget? _resolveLeading(BuildContext context) {
    final leading = this.leading;
    if (leading != null) return leading;

    final onBack = this.onBack;
    if (onBack != null) return _backButton(context, onBack: onBack);

    return null;
  }

  /// Resolves the trailing bar row: [actions] followed by the close button.
  /// Null when the row would be empty.
  Widget? _resolveTrailing(BuildContext context) {
    final onClose = this.onClose;
    final trailingClose = onClose != null ? _closeButton(context, onClose: onClose) : null;

    final children = [...?actions, ?trailingClose];
    if (children.isEmpty) return null;

    return Row(mainAxisSize: MainAxisSize.min, spacing: PregoSpacing.md, children: children);
  }

  Widget _backButton(BuildContext context, {required VoidCallback onBack}) {
    return PregoButtonsIconGlass(
      // A sheet steps back through its own content rather than up a navigation
      // stack, which the Figma sheet header marks with a full arrow. The page
      // bar (PregoTopNavigation) keeps the chevron.
      icon: TablerRegular.arrow_left,
      onPressed: onBack,
      semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
    );
  }

  Widget _closeButton(BuildContext context, {required VoidCallback onClose}) {
    return PregoButtonsIconGlass(
      icon: TablerRegular.x,
      onPressed: onClose,
      semanticLabel: MaterialLocalizations.of(context).closeButtonTooltip,
    );
  }
}

/// The decorative drag pill at the top of a sheet, centred in a
/// [blockHeight]-tall block.
///
/// It has no semantics node: dragging is unreachable by screen readers, so the
/// sheet's close button and modal barrier are the announced dismiss
/// affordances. The drag itself is owned by the enclosing sheet.
class const PregoSheetGrabber({super.key}) extends StatelessWidget {
  /// Height of the block the pill is centred in.
  static const double blockHeight = 16;

  static const double _width = 36;
  static const double _height = 5;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: blockHeight,
      child: Center(
        child: Container(
          width: _width,
          height: _height,
          decoration: BoxDecoration(
            color: context.prego.colors.textSecondary.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(PregoRadius.full),
          ),
        ),
      ),
    );
  }
}

/// The sheet header's title block, aligned per [alignment] — which selects the
/// type scale as well as the position, matching the two Figma variants:
///
/// * [PregoSheetTitleAlignment.center] — a headline over the sheet's content:
///   `text-lg / bold / text-primary` with `text-md / regular / text-secondary`
///   beneath it.
/// * [PregoSheetTitleAlignment.start] — a nav bar for content the sheet browses
///   ("Title 2 Line Left"): the quieter `text-md / medium / text-primary` over
///   `text-xs / regular / text-tertiary`, so a long second line (a path) fits
///   between the leading and trailing buttons.
///
/// Distinct from [PregoNavTitle] (which is `text-lg / medium`, centre-only,
/// tuned for the taller top bar) by this bar's tighter [lineHeight].
class const _SheetTitle({
  required final String title,
  required final String? subtitle,
  required final PregoSheetTitleAlignment alignment,
  required final double lineHeight,

  /// The most lines the title takes.
  required final int titleLines,
}) extends StatelessWidget {
  static TextStyle styleOf(BuildContext context, {required PregoSheetTitleAlignment alignment}) => switch (alignment) {
    PregoSheetTitleAlignment.center => context.prego.textTheme.textLg.bold,
    PregoSheetTitleAlignment.start => context.prego.textTheme.textMd.medium,
  };

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final subtitle = this.subtitle;
    final hasSubtitle = subtitle != null && subtitle.isNotEmpty;
    final isCenter = alignment == PregoSheetTitleAlignment.center;
    final textAlign = isCenter ? TextAlign.center : TextAlign.start;
    final titleStyle = styleOf(context, alignment: alignment);
    final subtitleStyle = isCenter ? prego.textTheme.textMd.regular : prego.textTheme.textXs.regular;
    final subtitleColor = isCenter ? prego.colors.textSecondary : prego.colors.textTertiary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: isCenter ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: titleStyle.copyWith(color: prego.colors.textPrimary, height: lineHeight),
          maxLines: titleLines,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
        ),
        if (hasSubtitle)
          Text(
            subtitle,
            style: subtitleStyle.copyWith(color: subtitleColor, height: lineHeight),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: textAlign,
          ),
      ],
    );
  }
}
