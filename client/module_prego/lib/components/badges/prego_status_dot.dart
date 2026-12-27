import "package:material_ui/material_ui.dart";

/// A small dot in [color], or a ring when not [filled], marking a status.
/// Silent for screen readers: put the status in words beside it.
class const PregoStatusDot({super.key, required final Color color, required final bool filled})
    extends StatelessWidget {
  static const double _size = 8;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: _size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? color : null,
        border: filled ? null : Border.all(color: color, width: 1.5),
      ),
    ),
  );
}
