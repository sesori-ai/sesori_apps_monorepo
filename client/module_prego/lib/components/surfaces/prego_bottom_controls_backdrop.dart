import "package:material_ui/material_ui.dart";

/// A surface of the page's own background under controls floating over the
/// bottom of a scrolling page, across its whole width, so the content passing
/// under them never shows between or behind them. Above the controls it fades
/// out over [fadeExtent], so the content dissolves into the surface rather than
/// being cut by its edge.
///
/// The surface takes the presses that land on it, as an opaque surface does,
/// so nothing hidden beneath it can be activated. The fade above takes none.
class const PregoBottomControlsBackdrop({super.key, required final Widget child}) extends StatelessWidget {
  /// How far above the controls the content fades into the surface.
  static const double fadeExtent = 16;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: PregoBottomControlsBackdropPainter(color: Theme.of(context).scaffoldBackgroundColor),
    child: child,
  );
}

/// Paints [PregoBottomControlsBackdrop]: [color] over its whole size, and a
/// fade from clear to [color] over the [PregoBottomControlsBackdrop.fadeExtent]
/// above it.
class const PregoBottomControlsBackdropPainter({required final Color color}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    final fade = Rect.fromLTRB(0, -PregoBottomControlsBackdrop.fadeExtent, size.width, 0);
    canvas.drawRect(
      fade,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0), color],
        ).createShader(fade),
    );
  }

  @override
  bool shouldRepaint(PregoBottomControlsBackdropPainter oldDelegate) => oldDelegate.color != color;
}
