import "dart:math" as math;

import "package:material_ui/material_ui.dart";

import "../prego_size_observer.dart";

/// Lays [bar] over the top of [child], on a solid [backgroundColor] the
/// bar's height, so content scrolling up out of view never shows behind the
/// bar's title and controls.
///
/// [child] gets the bar's measured height as its top padding, or the host's own
/// top padding when that is larger, so a bar that sits in the safe area itself
/// or an empty bar both inset [child] once. Until the bar is first measured,
/// [child] stays hidden and inert rather than showing under the bar and then
/// jumping down.
class const PregoTopBarOverlay({
  super.key,
  required final Widget bar,
  required final Color backgroundColor,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<PregoTopBarOverlay> createState() => _PregoTopBarOverlayState();
}

class _PregoTopBarOverlayState() extends State<PregoTopBarOverlay> {
  double? _barHeight;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final barHeight = _barHeight;
    final top = math.max(media.padding.top, barHeight ?? 0);
    return Stack(
      children: [
        Positioned.fill(
          child: Visibility(
            visible: barHeight != null,
            maintainState: true,
            maintainAnimation: true,
            maintainSize: true,
            child: MediaQuery(
              data: media.copyWith(
                padding: media.padding.copyWith(top: top),
                viewPadding: media.viewPadding.copyWith(top: top),
              ),
              child: widget.child,
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: ColoredBox(
              color: widget.backgroundColor,
              child: SizedBox(height: barHeight ?? 0),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: PregoSizeObserver(
            onSizeChanged: (size) {
              if (mounted && size.height != _barHeight) setState(() => _barHeight = size.height);
            },
            // Content scrolls behind it, so a tap between its controls must not
            // reach that content, and its own surface keeps its controls' press
            // highlights above it.
            child: Listener(
              behavior: HitTestBehavior.opaque,
              child: Material(type: MaterialType.transparency, child: widget.bar),
            ),
          ),
        ),
      ],
    );
  }
}
