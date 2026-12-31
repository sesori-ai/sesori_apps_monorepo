import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";

import "../../icons/tabler_icons.g.dart";
import "../../theme/prego_theme.dart";
import "../../utils/color_extensions.dart";
import "../buttons/prego_buttons_icon_glass.dart";
import "../prego_kept_suffix_text.dart";
import "prego_nav_leading_title.dart";
import "prego_nav_title.dart";

/// How [PregoTopNavigation] presents its title. The values map to the Figma
/// `PregoTopNavigation` component types.
enum PregoTopNavigationTitleMode() {
  /// Figma "Large Title": the bar title fades in as the page's large title
  /// scrolls away (driven by [PregoTopNavigation.scrollController]).
  collapsing,

  /// Figma "Middle Title": a fixed, centred title (and subtitle).
  inline,

  /// Figma "Back Leading": a fixed title/subtitle block left-aligned beside
  /// the back button.
  backLeading,
}

/// The app's glass top navigation bar — a [PreferredSizeWidget] wrapping the
/// `liquid_glass_widgets` [GlassAppBar].
///
/// The bar surface is transparent and glass is reserved for the buttons
/// ([PregoButtonsIconGlass]); the iOS-style scroll-edge fade is owned
/// by the enclosing [GlassScaffold], not painted
/// here. This follows the package's navigation showcase, which fades content
/// with the scaffold edge effect and reserves the glass (frost) effect for
/// buttons rather than frosting the bar surface itself.
///
/// It has three title modes ([titleMode]):
/// 1. **Collapsing** ([PregoTopNavigationTitleMode.collapsing], the default) —
///    a centred title fades in as a matching large title scrolls away. This
///    mode is driven by [scrollController] and is meant to pair with
///    [PregoGlassScaffold], which hosts the large title below the bar and owns
///    the controller. Without a [scrollController] the collapsing title never
///    appears.
/// 2. **Inline** ([PregoTopNavigationTitleMode.inline]) — a fixed, centred
///    [title] (and [subtitleText]), rendered by [PregoNavTitle].
///    Self-contained; use it for a standalone bar or for bodies that own
///    their own scroll.
/// 3. **Back leading** ([PregoTopNavigationTitleMode.backLeading]) — a fixed
///    [title] block ([PregoNavLeadingTitle]) sitting left-aligned beside the
///    back button instead of centred, with the caller-composed [subtitle] widget
///    (typically a [PregoNavSubtitle]) beneath it. There is no large or
///    centred title in this mode; [scrollController] is ignored.
///
/// [PregoGlassScaffold] and this bar share the collapse geometry through the
/// static [collapseProgressOf]: the bar fades its inline title *in* by that
/// value while the scaffold's large-title sliver fades *out* by its inverse.
///
/// Leading resolution (first match wins):
/// 1. an explicit [leading] widget;
/// 2. a glass back button ([PregoButtonsIconGlass]) wired to [onBack], for
///    routes whose poppable entry lives on a different navigator and so cannot
///    be inferred automatically;
/// 3. a glass back button that pops the enclosing route, when
///    [automaticallyImplyLeading] is set and the route is dismissible.
///
/// The bar never falls back to Flutter's stock Material [BackButton]: it renders
/// the glass button itself so the back affordance looks identical on every
/// screen. A [PregoTopNavigationShellLeading] above the bar puts a shell's own
/// button before that leading.
///
/// Usage (standalone, fixed title):
/// ```dart
/// GlassScaffold(
///   appBar: PregoTopNavigation(title: loc.settingsTitle, titleMode: PregoTopNavigationTitleMode.inline),
///   body: ...,
/// )
/// ```
class const PregoTopNavigation({
  super.key,

  /// Primary title — fixed (inline and back-leading modes) or fading in as the
  /// large title collapses (collapsing mode), depending on [titleMode].
  required final String title,

  /// The back-leading title block's second line — a self-contained,
  /// caller-composed widget (typically a [PregoNavSubtitle]) holding
  /// everything the row needs: icon, status dot, tap affordance. Back-leading
  /// mode only; null renders the title on its own.
  final Widget? subtitle,

  /// Optional second text line rendered beneath the centred [title] in the
  /// bar's own muted style (inline mode). A `null` or empty value renders the
  /// title on its own.
  final String? subtitleText,

  /// Optional mark before the centred [title], such as a status dot (inline
  /// mode).
  required final Widget? titleLeading,

  /// Kept whole when a long [title] ending with it is cut (see
  /// [PregoKeptSuffixText]), in inline mode; null cuts the title at its end.
  required final String? titleKeptSuffix,

  /// How the bar presents its title. See the class doc for the three modes.
  final PregoTopNavigationTitleMode titleMode = PregoTopNavigationTitleMode.collapsing,

  /// Drives the collapsing title in collapsing mode: the bar fades its title in
  /// as this controller's offset crosses [collapseDistance]. Ignored in the
  /// other modes. Typically [PregoGlassScaffold]'s own controller.
  final ScrollController? scrollController,

  /// Trailing bar actions. Build these with [PregoButtonsIconGlass] so they
  /// match the leading/back button.
  final List<Widget>? actions,

  /// Overrides the leading slot entirely. Takes precedence over [onBack] and
  /// [automaticallyImplyLeading].
  final Widget? leading,

  /// When set (and [leading] is null), renders a glass back button that invokes
  /// this callback instead of relying on the enclosing navigator.
  final VoidCallback? onBack,

  /// Whether the bar may infer a back button from the navigator when neither
  /// [leading] nor [onBack] is supplied.
  final bool automaticallyImplyLeading = true,
}) extends StatelessWidget implements PreferredSizeWidget {
  /// [GlassAppBar]'s content height — matches the Figma design. Bodies that own
  /// their own scroll behind the bar (see [PregoGlassScaffold] with
  /// `reserveBarSpace: false`) should take their top inset from
  /// [PregoTopBarInsetBuilder] — which adds the status bar and any inline
  /// banner — rather than from this constant alone.
  static const double barHeight = 54;

  /// The largest text scale at which the collapsed title's 30pt line still fits
  /// [barHeight]. Any larger, the bar would cut its letters.
  static const double _collapsedTitleMaxTextScale = 1.8;

  /// Scroll distance over which the large title collapses into the bar — the
  /// value used by the showcase's `_LargeTitleCollapseDemo`.
  static const double collapseDistance = 52;

  /// Maps [controller]'s scroll offset to large-title collapse progress: 0 while
  /// the large title is fully shown, 1 once it has collapsed into the bar.
  ///
  /// Guards [ScrollController.hasClients] and a single attached position —
  /// during route transitions two scroll views can briefly share one controller
  /// and reading `offset` would throw. This is the single source of truth for
  /// the collapse: [PregoGlassScaffold] fades its large-title sliver out by the
  /// inverse of this value.
  static double collapseProgressOf(ScrollController controller) {
    if (!controller.hasClients || controller.positions.length != 1) {
      return 0;
    }
    return (controller.offset / collapseDistance).clamp(0.0, 1.0);
  }

  @override
  Size get preferredSize => const Size.fromHeight(barHeight);

  @override
  Widget build(BuildContext context) {
    final leading = _resolveLeading(context);
    final shellLeading = context.dependOnInheritedWidgetOfExactType<PregoTopNavigationShellLeading>()?.leading;
    return GlassAppBar(
      toolbarHeight: barHeight,
      // PregoGlassScaffold paints its own top gradient behind the bar, so the
      // bar keeps no iOS 27 scroll-under blur or hairline of its own.
      surfaceStyle: GlassAppBarSurfaceStyle.transparent,
      // Override GlassAppBar's default 8px inset so the leading and trailing
      // buttons sit 16pt from the bar edges. The full-width [title] content
      // pins flush to this padded area, so this padding is their distance from
      // the edge.
      padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl),
      title: switch (titleMode) {
        PregoTopNavigationTitleMode.collapsing || PregoTopNavigationTitleMode.inline => _buildCentredToolbar(
          leading: shellLeading == null
              ? leading
              : Row(mainAxisSize: MainAxisSize.min, children: [shellLeading, ?leading]),
        ),
        PregoTopNavigationTitleMode.backLeading => _buildBackLeadingRow(shellLeading: shellLeading, leading: leading),
      },
    );
  }

  /// The centred-title layouts (collapsing and inline modes).
  ///
  /// [GlassAppBar] centres its title only within the gap *between* its own
  /// leading and actions slots, so a bar with a button on just one side (or
  /// with differently sized sides) pushes the title off-centre. Leave those
  /// slots empty and hand it a single full-width [NavigationToolbar] instead —
  /// the same layout Flutter's [AppBar] uses — so the title is centred across
  /// the whole bar and shifted only if it would otherwise overlap a side
  /// widget. (Do not move leading/trailing back onto GlassAppBar's slots: that
  /// reintroduces the off-centre title.)
  Widget _buildCentredToolbar({required Widget? leading}) {
    final actions = this.actions;
    return NavigationToolbar(
      centerMiddle: true,
      // The middle carries its own gap to the side widgets: a centred title
      // whose edge falls inside middleSpacing is not moved by NavigationToolbar,
      // so it would touch the button beside it.
      middleSpacing: 0,
      // NavigationToolbar stretches its leading slot to the full bar height
      // and top-aligns it, which would squash the circular glass back button
      // into an oval. Wrap it in an [Align] (widthFactor 1 so the slot is only
      // as wide as the button) to keep the button its natural size, vertically
      // centred. The trailing and middle slots are already laid out loose and
      // centred, so they need no such wrapper.
      leading: leading == null ? null : Align(widthFactor: 1, child: leading),
      // Inline mode: a fixed, centred title+subtitle (PregoNavTitle).
      // Collapsing mode: the title that fades in as the large title collapses.
      middle: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl),
        child: titleMode == PregoTopNavigationTitleMode.inline
            ? PregoNavTitle(
                title: title,
                leading: titleLeading,
                subtitle: subtitleText,
                titleKeptSuffix: titleKeptSuffix,
              )
            : _buildCollapsedTitle(),
      ),
      trailing: actions == null
          ? null
          : Row(mainAxisSize: MainAxisSize.min, spacing: PregoSpacing.md, children: actions),
    );
  }

  /// The back-leading layout: no centred middle exists in this type, so a
  /// plain [Row] replaces [NavigationToolbar] — back button, then the
  /// title/subtitle block filling the remaining width (bounding it so long
  /// titles ellipsise instead of overflowing, including narrow split-pane
  /// widths), then the trailing actions.
  Widget _buildBackLeadingRow({required Widget? shellLeading, required Widget? leading}) {
    final actions = this.actions;
    return Row(
      children: [
        ?shellLeading,
        if (leading != null) ...[
          leading,
          const SizedBox(width: PregoSpacing.lg),
        ],
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: PregoNavLeadingTitle(title: title, subtitle: subtitle),
          ),
        ),
        if (actions != null) ...[
          const SizedBox(width: PregoSpacing.md),
          Row(mainAxisSize: MainAxisSize.min, spacing: PregoSpacing.md, children: actions),
        ],
      ],
    );
  }

  /// The bar's centred title — fades in as the large title collapses. Only built
  /// once the collapse has started so that, at rest, exactly one title is in the
  /// tree (the scaffold's large one) — keeping screen readers from announcing
  /// the title twice and matching `find.text` expectations.
  Widget _buildCollapsedTitle() {
    final controller = scrollController;
    if (controller == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final progress = collapseProgressOf(controller);
        if (progress == 0) return const SizedBox.shrink();
        final prego = context.prego;
        // Fade via text alpha instead of an Opacity layer — no saveLayer per frame.
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: _collapsedTitleMaxTextScale,
          child: Text(
            title,
            style: prego.textTheme.textXl.bold.copyWith(
              color: prego.colors.textPrimary.withMultipliedOpacity(progress),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
      },
    );
  }

  /// Resolves the leading bar button. Always renders the app's
  /// [PregoButtonsIconGlass] (never Flutter's stock [BackButton]) so the back
  /// affordance matches the design on every screen.
  Widget? _resolveLeading(BuildContext context) {
    final leading = this.leading;
    if (leading != null) return leading;

    final backAction =
        onBack ??
        ((automaticallyImplyLeading && (ModalRoute.of(context)?.impliesAppBarDismissal ?? false))
            // module_prego is a GoRouter-agnostic design module (no go_router
            // dependency), so this mirrors the stock BackButton's
            // Navigator.maybePop that AppBar would otherwise inject — identical
            // pop semantics to the implicit leading we are replacing.
            // ignore: no_slop_linter/avoid_navigator_of, design module has no go_router dep; replicates Flutter BackButton's Navigator.maybePop
            ? () => Navigator.maybePop(context)
            : null);
    if (backAction == null) return null;

    return PregoButtonsIconGlass(
      icon: TablerRegular.chevron_left,
      onPressed: backAction,
      // Announce the same "Back" affordance the stock BackButton would have, so
      // replacing it with the glass button keeps screen-reader parity.
      semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
    );
  }
}

/// A shell's own bar button, such as a sidebar toggle, that every
/// [PregoTopNavigation] below shows before its leading.
///
/// [leading] owns its spacing to what follows it, so it can grow in and out
/// with the shell's motion instead of moving the bar's title in a jump.
class const PregoTopNavigationShellLeading({
  super.key,
  required final Widget leading,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(PregoTopNavigationShellLeading oldWidget) => leading != oldWidget.leading;
}
