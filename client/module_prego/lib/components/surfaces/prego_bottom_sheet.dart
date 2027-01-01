import "dart:math" as math;

import "package:material_ui/material_ui.dart";

import "../../module_prego.dart";
import "../../utils/color_extensions.dart";

/// A modal bottom sheet with the app's glass navigation header
/// ([PregoTopNavigationSheets]) over a solid rounded-top surface.
///
/// It sizes to its [child]: short content sits part-way up the screen; tall
/// content grows until it meets the status bar and then scrolls. The body
/// scrolls *behind* the transparent glass header, dissolving into a scroll-edge
/// gradient just below the bar — the same treatment [PregoGlassScaffold] gives a
/// full page. Drag the header/grabber down to dismiss.
///
/// Prefer [showPregoBottomSheet], which presents this widget as a modal route
/// and wires the close button to pop it. Using [PregoBottomSheet] directly is
/// supported, but then the caller owns dismissal: supply [onClose] (or [onBack])
/// so the sheet has an in-sheet dismiss affordance for screen-reader users.
///
/// Usage:
/// ```dart
/// showPregoBottomSheet(
///   context: context,
///   title: loc.whyTitle,
///   builder: (_) => const WhyContent(),
/// );
/// ```
class const PregoBottomSheet({
  super.key,

  /// Header title. See [PregoTopNavigationSheets.title].
  required final String title,

  /// The sheet body. It is padded down to clear the header and scrolls behind
  /// it; wrap tall content in a single widget (e.g. a [Column]).
  required final Widget child,

  /// Optional header subtitle. See [PregoTopNavigationSheets.subtitle].
  final String? subtitle,

  /// Header title alignment. Defaults to [PregoSheetTitleAlignment.center].
  final PregoSheetTitleAlignment alignment = PregoSheetTitleAlignment.center,

  /// Invoked by the header's close button. [showPregoBottomSheet] injects a
  /// route-pop; pass your own when using this widget directly.
  final VoidCallback? onClose,

  /// When set, the header's leading slot is a back button invoking this — for
  /// in-sheet navigation. It sits alongside the trailing close button rather
  /// than replacing it.
  final VoidCallback? onBack,

  /// Trailing header actions. See [PregoTopNavigationSheets.actions].
  final List<Widget>? actions,

  /// Overrides the header's leading slot entirely.
  final Widget? leading,

  /// The sheet surface colour (also the scroll-edge fade colour). Defaults to
  /// `bg-secondary` — a raised surface that flips correctly in dark mode.
  final Color? surfaceColor,

  /// Padding applied around [child] (not the header). Defaults to 16pt
  /// horizontal.
  final EdgeInsetsGeometry contentPadding = const EdgeInsetsDirectional.symmetric(horizontal: PregoSpacing.xl),

  /// Whether to pad the body up by the bottom safe area (home indicator) when
  /// the keyboard is hidden. Set `false` for content that scrolls to the very
  /// bottom edge. The keyboard inset is always applied.
  final bool handleBottomSafeArea = true,

  /// The top inset (status bar / notch) the sheet keeps clear when it grows to
  /// full height.
  ///
  /// [showPregoBottomSheet] supplies the real inset captured from the presenting
  /// context, because the modal route strips the top padding from the sheet's
  /// own [MediaQuery] (`showModalBottomSheet` wraps `useSafeArea: false` content
  /// in `MediaQuery.removePadding(removeTop: true)`). When null — e.g. a direct
  /// caller not behind that wrapper — the sheet falls back to
  /// [MediaQuery.paddingOf].
  final double? topInset,

  /// See [PregoTopNavigationSheets.titleMayWrap].
  final bool titleMayWrap = true,
}) extends StatelessWidget {
  /// Extra height, below the header, over which the scroll-edge gradient fades
  /// content out.
  static const double _fadeExtent = PregoSpacing.x3l;

  /// How far above the end of the fade the gradient starts to thin out.
  static const double _fadeOutExtent = 21;

  /// Height of the sheet chrome above the body: the glass header plus the
  /// scroll-edge fade below it.
  ///
  /// A body that hosts its own scroll view needs a bounded height; subtract
  /// this (and the top inset the sheet keeps clear) from the screen height so
  /// the sheet tops out exactly at its cap instead of spilling into the outer
  /// scroll.
  ///
  /// The header is as [PregoModalSurface] shows it: a centred title, a close
  /// button and, when [hasBack], a back button.
  static double contentTopInsetOf(
    BuildContext context, {
    required String title,
    required String? subtitle,
    required bool hasBack,
  }) => _insetUnder(
    context,
    header: PregoTopNavigationSheets(
      title: title,
      subtitle: subtitle,
      onBack: hasBack ? () {} : null,
      onClose: () {},
    ),
  );

  /// How much of the top of the sheet around [context] its header covers; 0
  /// outside a sheet. Content scrolled to the top must stop below it.
  static double topInsetAround(BuildContext context) =>
      switch (context.findAncestorWidgetOfExactType<PregoBottomSheet>()) {
        final sheet? => _insetUnder(context, header: sheet._header),
        null => 0,
      };

  PregoTopNavigationSheets get _header => PregoTopNavigationSheets(
    title: title,
    subtitle: subtitle,
    alignment: alignment,
    onClose: onClose,
    onBack: onBack,
    actions: actions,
    leading: leading,
    titleMayWrap: titleMayWrap,
  );

  static double _insetUnder(BuildContext context, {required PregoTopNavigationSheets header}) =>
      header.heightOf(context) + _fadeExtent;

  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    // The modal strips the top padding from the sheet's own MediaQuery, so use
    // the inset [showPregoBottomSheet] captured from the presenting context;
    // only fall back to MediaQuery for a direct caller (see [topInset]).
    final topInset = this.topInset ?? MediaQuery.paddingOf(context).top;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final surface = surfaceColor ?? colors.bgSecondary;
    final header = _header;
    final contentTopInset = _insetUnder(context, header: header);

    // Cap the sheet just below the status bar. Size is unaffected by the modal's
    // padding removal, so subtracting the real [topInset] stops a full-height
    // sheet from sliding its header under the status bar / notch.
    final maxHeight = MediaQuery.heightOf(context) - topInset;

    // End the body above the keyboard when it is up, otherwise clear the home
    // indicator — but never both at once. Mirrors the app's _ModalSafeArea.
    final safeInset = keyboard > 0 || !handleBottomSafeArea ? 0.0 : bottomSafe;

    return Container(
      // A real clipper (not DecoratedBox) so the rounded top corners clip the
      // scroll-edge gradient and any content scrolling behind the header.
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(PregoRadius.x8l),
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        // Clear of a cutout or, on a foldable, the clock beside the page.
        child: SafeArea(
          top: false,
          bottom: false,
          child: Stack(
            children: [
              // (1) The body — the sole non-positioned child, so the Stack (and
              // thus the sheet) sizes to it: it wraps its content when short and
              // caps at [maxHeight], scrolling, when tall.
              //
              // It ends at the keyboard rather than running on behind it, so
              // the field being typed in scrolls into the part one can see.
              Padding(
                padding: EdgeInsetsDirectional.only(bottom: keyboard),
                child: CustomScrollView(
                  shrinkWrap: true,
                  slivers: [
                    // Clear the header plus the fade below it, so resting content
                    // starts fully legible and only dissolves once it scrolls up
                    // under the bar.
                    SliverToBoxAdapter(
                      child: SizedBox(height: contentTopInset),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(padding: contentPadding, child: child),
                    ),
                    SliverToBoxAdapter(child: SizedBox(height: safeInset)),
                  ],
                ),
              ),

              // (2) Scroll-edge fade: content dissolves into the surface just
              // below the bar. Same-hue (surface -> alpha 0), not Colors
              // .transparent, so it never fades through a muddy tint. Mirrors
              // PregoGlassScaffold's custom gradient (its bar owns the fade, not
              // the package edge effect).
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Container(
                    height: contentTopInset,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, 1 - _fadeOutExtent / contentTopInset, 1],
                        colors: [
                          surface.withMultipliedOpacity(1),
                          surface.withMultipliedOpacity(0.9),
                          surface.withMultipliedOpacity(0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // (3) The glass header, pinned on top. The opaque hit-test barrier
              // stops header/grabber drags from falling through to the scroll
              // view behind it (which would overscroll instead of dismissing), so
              // those drags reach the modal's own drag-to-dismiss recognizer. The
              // glass buttons are descendants and still receive their taps.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  child: header,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum PregoBottomSheetBodySize() {
  natural,
  seventyPercent,
  full,
}

/// Presents a [PregoBottomSheet] as a modal route and returns the value it is
/// popped with.
///
/// The sheet is scroll-controlled (so it can grow to the status bar) over a
/// transparent route background — [PregoBottomSheet] paints its own rounded
/// surface. Scrim-tap, drag-to-dismiss and the close button all follow
/// [isDismissible]; the close button pops this route. Set [showCloseButton] to
/// false only when [builder] has its own button that closes the sheet.
// ignore: no_slop_linter/prefer_required_named_parameters, contentPadding/handleBottomSafeArea keep sheet-chrome defaults
Future<T?> showPregoBottomSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
  String? subtitle,
  PregoSheetTitleAlignment alignment = PregoSheetTitleAlignment.center,
  List<Widget>? actions,
  VoidCallback? onBack,
  Widget? leading,
  Color? surfaceColor,
  EdgeInsetsGeometry contentPadding = const EdgeInsetsDirectional.symmetric(
    horizontal: PregoSpacing.xl,
  ),
  bool handleBottomSafeArea = true,
  bool isDismissible = true,
  bool showCloseButton = true,
  PregoBottomSheetBodySize bodySize = PregoBottomSheetBodySize.natural,

  /// Names the route for code that looks at what is open.
  RouteSettings? routeSettings,
}) {
  // Capture the real status-bar inset here, from the presenting context: the
  // modal route strips the top padding from the sheet's own MediaQuery, so the
  // sheet can't read it once inside.
  final topInset = MediaQuery.paddingOf(context).top;
  // ignore: no_slop_linter/avoid_raw_modal_presenters, the touch frame behind showPregoModal
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    // PregoBottomSheet paints the rounded surface; keep the route transparent.
    backgroundColor: Colors.transparent,
    // The sheet caps itself just below the status bar, so no route SafeArea.
    useSafeArea: false,
    isDismissible: isDismissible,
    routeSettings: routeSettings,
    // Keep swipe-down consistent with the scrim: a non-dismissible sheet must
    // not be drag-dismissable either (enableDrag defaults to true otherwise).
    enableDrag: isDismissible,
    sheetAnimationStyle: prefersReducedMotion(context) ? AnimationStyle.noAnimation : null,
    builder: (sheetContext) {
      // ignore: no_slop_linter/avoid_navigator_of, design module has no go_router dep; pops the modal route this helper pushed
      final onClose = isDismissible && showCloseButton ? () => Navigator.of(sheetContext).pop() : null;
      // A full sheet is full because its body needs every point.
      final titleMayWrap = bodySize != PregoBottomSheetBodySize.full;
      Widget body = builder(sheetContext);
      if (bodySize != PregoBottomSheetBodySize.natural) {
        final screenHeight = MediaQuery.heightOf(sheetContext);
        final keyboard = MediaQuery.viewInsetsOf(sheetContext).bottom;
        final bottomInset = keyboard > 0
            ? keyboard
            : (handleBottomSafeArea ? MediaQuery.paddingOf(sheetContext).bottom : 0.0);
        final header = PregoTopNavigationSheets(
          title: title,
          subtitle: subtitle,
          alignment: alignment,
          onClose: onClose,
          onBack: onBack,
          actions: actions,
          leading: leading,
          titleMayWrap: titleMayWrap,
        );
        final maxBody = math.max(
          0.0,
          screenHeight - topInset - PregoBottomSheet._insetUnder(sheetContext, header: header) - bottomInset,
        );
        // A keyboard rising under a seventy-percent sheet takes its room from
        // the body, so the header and a just-tapped search field stay still.
        final restingBottomInset = handleBottomSafeArea ? MediaQuery.viewPaddingOf(sheetContext).bottom : 0.0;
        final preferredHeight = bodySize == PregoBottomSheetBodySize.full
            ? maxBody
            : math.min(screenHeight * 0.7 - math.max(0.0, bottomInset - restingBottomInset), maxBody);
        final height = math.min(math.max(preferredHeight, screenHeight * 0.3), maxBody);
        body = SizedBox(height: height, child: body);
      }
      return PregoBottomSheet(
        title: title,
        subtitle: subtitle,
        alignment: alignment,
        actions: actions,
        onBack: onBack,
        leading: leading,
        surfaceColor: surfaceColor,
        contentPadding: contentPadding,
        handleBottomSafeArea: handleBottomSafeArea,
        topInset: topInset,
        onClose: onClose,
        titleMayWrap: titleMayWrap,
        child: body,
      );
    },
  );
}
