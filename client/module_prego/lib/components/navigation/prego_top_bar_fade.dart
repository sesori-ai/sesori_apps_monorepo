import "package:material_ui/material_ui.dart";

import "../../utils/color_extensions.dart";

/// The scroll-edge fade behind a top bar: content scrolling up behind the bar
/// dissolves into [color] and is released smoothly just below it, the iOS-26
/// scroll-edge look.
///
/// Place it over the scrolling content and under the bar, spanning the bar's
/// whole area from the top of the screen. It is decorative only, so taps and
/// drags pass through it to the content beneath.
class const PregoTopBarFade({super.key, required final Color color, required final double height})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withMultipliedOpacity(0.98),
              color.withMultipliedOpacity(0.88),
              color.withMultipliedOpacity(0),
            ],
            stops: const [0, 0.8, 1.0],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        height: height,
      ),
    );
  }
}
