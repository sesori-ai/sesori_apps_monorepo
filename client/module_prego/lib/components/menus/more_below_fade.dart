import "package:material_ui/material_ui.dart";

import "../../motion/prego_desktop_scroll_behavior.dart";

/// Fades the bottom edge of a scrolling [child] into the opaque [Material] it
/// lies on while more follows below; at the end nothing is covered.
/// Put it directly around the scroll view, so it leaves with it. The fade is
/// decorative: taps and scrolls pass through, and a desktop scrollbar's track
/// stays clear. A list too short for a large-text row beside the fade has none.
class const MoreBelowFade({super.key, required final Widget child}) extends StatefulWidget {
  static const double height = 56;

  /// The fade's height over a scroll view [viewport] high.
  static double heightIn({required double viewport}) => viewport < height * 3 ? 0 : height;

  @override
  State<MoreBelowFade> createState() => _MoreBelowFadeState();
}

class _MoreBelowFadeState() extends State<MoreBelowFade> {
  bool _hasMore = false;

  bool _onMetrics({required ScrollMetrics metrics, required int depth}) {
    // Rows may scroll on their own, such as a text field.
    if (depth != 0 || metrics.axis != Axis.vertical) return false;
    // A reversed scroll view starts at its bottom, so what is below lies before.
    final below = axisDirectionIsReversed(metrics.axisDirection) ? metrics.extentBefore : metrics.extentAfter;
    final hasMore = below > 1 && MoreBelowFade.heightIn(viewport: metrics.viewportDimension) > 0;
    if (hasMore != _hasMore) setState(() => _hasMore = hasMore);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // The popover or palette around it paints this colour, so the two match.
    final color = Material.of(context).color ?? Colors.transparent;
    final track = PregoDesktopScrollBehavior.trackInsetOf(context: context);
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) => _onMetrics(metrics: notification.metrics, depth: notification.depth),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (notification) => _onMetrics(metrics: notification.metrics, depth: notification.depth),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            Positioned(
              left: track.left,
              right: track.right,
              bottom: 0,
              height: MoreBelowFade.height,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _hasMore ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [color.withValues(alpha: 0), color],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
