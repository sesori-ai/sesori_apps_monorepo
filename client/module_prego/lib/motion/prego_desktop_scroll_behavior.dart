import "package:material_ui/material_ui.dart";

/// A desktop shell's scrolling: vertical scrollbars behave as macOS 27's overlay
/// scroller does, showing with the first tick of a scroll and leaving soon after.
/// The theme can't set a scrollbar's fade, so it is set here.
class const PregoDesktopScrollBehavior() extends MaterialScrollBehavior {
  static const double _thickness = 6;
  static const double _crossAxisMargin = 3;

  /// The strip a vertical scrollbar runs down at [context]'s trailing edge,
  /// which a surface painted over the scrolling content leaves clear so the
  /// thumb shows; zero where scrolling shows no such scrollbar.
  static EdgeInsets trackInsetOf({required BuildContext context}) {
    if (ScrollConfiguration.of(context) is! PregoDesktopScrollBehavior) return EdgeInsets.zero;
    return const EdgeInsetsDirectional.only(
      end: _thickness + _crossAxisMargin * 2,
    ).resolve(Directionality.of(context));
  }

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) {
    if (axisDirectionToAxis(details.direction) != Axis.vertical) return super.buildScrollbar(context, child, details);
    return RawScrollbar(
      controller: details.controller,
      thickness: _thickness,
      radius: const Radius.circular(3),
      crossAxisMargin: _crossAxisMargin,
      mainAxisMargin: 3,
      minThumbLength: 32,
      interactive: false,
      fadeDuration: const Duration(milliseconds: 100),
      timeToFade: const Duration(milliseconds: 500),
      thumbColor: (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black).withValues(
        alpha: 0.4,
      ),
      child: child,
    );
  }
}
