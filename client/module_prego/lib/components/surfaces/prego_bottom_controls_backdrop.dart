import "package:flutter/gestures.dart";
import "package:material_ui/material_ui.dart";

import "../../interactions/prego_context_menu.dart";
import "../../motion/prego_desktop_scroll_behavior.dart";

/// A surface of the page's own background under controls floating over the
/// bottom of a scrolling page, across its whole width, so the content passing
/// under them never shows between or behind them. Above the controls it fades
/// out over [fadeExtent], so the content dissolves into the surface rather than
/// being cut by its edge. It leaves a desktop scrollbar's track clear, so the
/// thumb still shows beside the controls.
///
/// The surface claims a tap, a right-click or a long-press that lands on it
/// beside the controls, so nothing hidden beneath it can be activated. A drag
/// or a wheel there still reaches the page, which scrolls as it did. The fade
/// above takes no presses.
class const PregoBottomControlsBackdrop({super.key, required final Widget child}) extends StatelessWidget {
  /// How far above the controls the content fades into the surface.
  static const double fadeExtent = 16;

  static void _ignore() {}

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).scaffoldBackgroundColor;
    final track = PregoDesktopScrollBehavior.trackInsetOf(context: context);
    return Stack(
      fit: StackFit.passthrough,
      // The fade stands above the controls' own bounds, where it takes no hits.
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: track.left,
          right: track.right,
          top: -fadeExtent,
          height: fadeExtent,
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
        Positioned(
          left: track.left,
          right: track.right,
          top: 0,
          bottom: 0,
          // Translucent, so the page beneath still takes part: these join the
          // gesture arena first and win a press, the long-press running out no
          // later than a message menu's, while the page's drag wins a drag and
          // its scrollable takes the wheel.
          child: RawGestureDetector(
            behavior: HitTestBehavior.translucent,
            // A shield, not a control: a screen reader finds nothing here.
            excludeFromSemantics: true,
            gestures: {
              TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                TapGestureRecognizer.new,
                (recognizer) => recognizer.onTap = _ignore,
              ),
              LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                () => LongPressGestureRecognizer(duration: PregoContextMenu.longPressDuration),
                (recognizer) => recognizer.onLongPress = _ignore,
              ),
              PregoSecondaryClickGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<PregoSecondaryClickGestureRecognizer>(
                    PregoSecondaryClickGestureRecognizer.new,
                    (_) {},
                  ),
            },
            // The colour alone would take every hit, scrolls included.
            child: IgnorePointer(child: ColoredBox(color: color)),
          ),
        ),
        child,
      ],
    );
  }
}
