import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

/// The window edge a resizable panel docks to.
enum DesktopPanelSide() {
  start,
  end,
}

/// The edge of a resizable panel, such as the sidebar: a hairline that lights
/// up near the pointer. Dragging it resizes the panel; letting go well past
/// [minWidth] hides it, and a click toggles it.
class const DesktopPanelResizeHandle({
  super.key,
  required final Key gestureKey,
  required final String tooltip,
  required final DesktopPanelSide side,

  /// The width the panel shows, which a narrow window can hold under [savedWidth].
  required final double width,

  /// The user's width, where a panel hidden by a drag reopens.
  required final double savedWidth,
  required final double minWidth,

  /// Drag updates, memory-only.
  required final void Function({required double width}) onResize,

  /// Commits the width once a drag ends without hiding the panel.
  required final VoidCallback onResizeEnd,
  required final void Function({required double reopenWidth}) onHideFromDrag,
  required final VoidCallback onTap,
}) extends StatefulWidget {
  @override
  State<DesktopPanelResizeHandle> createState() => _DesktopPanelResizeHandleState();
}

class _DesktopPanelResizeHandleState() extends State<DesktopPanelResizeHandle> with TickerProviderStateMixin {
  late final AnimationController _lit = AnimationController(
    vsync: this,
    duration: pregoPointerEnterDuration,
    reverseDuration: pregoPointerExitDuration,
  );
  final ValueNotifier<double> _pointerY = ValueNotifier(0);

  /// Whether letting go of the drag here would hide the panel.
  late final AnimationController _armed = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  );
  bool _hovering = false;

  /// How far past the panel's minimum width a released drag hides it.
  static const double _hideReach = 48;

  ({double width, double savedWidth, double pointerX})? _dragOrigin;
  double _draggedTo = 0;

  void _updateLit() {
    if (_hovering || _dragOrigin != null) {
      _lit.forward();
    } else {
      _lit.reverse();
    }
  }

  void _finishDrag({required bool released}) {
    // A tap also cancels the drag recognizer, without starting a drag.
    final origin = _dragOrigin;
    if (origin == null) return;
    _dragOrigin = null;
    _armed.value = 0;
    _updateLit();
    if (released && _draggedTo < widget.minWidth - _hideReach) {
      widget.onHideFromDrag(reopenWidth: origin.savedWidth);
    } else {
      widget.onResizeEnd();
    }
  }

  @override
  void dispose() {
    _lit.dispose();
    _pointerY.dispose();
    _armed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A panel grows away from the window edge it docks to.
    final towardStart = Directionality.of(context) == TextDirection.rtl ? 1.0 : -1.0;
    final growth = switch (widget.side) {
      DesktopPanelSide.start => -towardStart,
      DesktopPanelSide.end => towardStart,
    };
    return MouseRegion(
      cursor: SystemMouseCursors.resizeLeftRight,
      onEnter: (event) {
        _hovering = true;
        _pointerY.value = event.localPosition.dy;
        _updateLit();
      },
      onHover: (event) => _pointerY.value = event.localPosition.dy,
      onExit: (_) {
        _hovering = false;
        _updateLit();
      },
      // A node of its own, or its name lands on the whole window.
      child: Semantics(
        container: true,
        tooltip: widget.tooltip,
        child: GestureDetector(
          key: widget.gestureKey,
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTap: widget.onTap,
          onHorizontalDragStart: (details) {
            _dragOrigin = (width: widget.width, savedWidth: widget.savedWidth, pointerX: details.globalPosition.dx);
            _draggedTo = widget.width;
            _updateLit();
          },
          onHorizontalDragUpdate: (details) {
            _pointerY.value = details.localPosition.dy;
            if (_dragOrigin case final origin?) {
              _draggedTo = origin.width + growth * (details.globalPosition.dx - origin.pointerX);
              if (_draggedTo < widget.minWidth - _hideReach) {
                _armed.forward();
              } else {
                _armed.reverse();
              }
              widget.onResize(width: _draggedTo);
            }
          },
          onHorizontalDragEnd: (_) => _finishDrag(released: true),
          onHorizontalDragCancel: () => _finishDrag(released: false),
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _EdgeLight(
                lit: _lit,
                pointerY: _pointerY,
                armed: _armed,
                color: context.prego.colors.textTertiary,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

/// The stretch of the panel's edge near the pointer, brightening in light
/// themes' ink or dark themes' light, and tapering away along the edge.
class _EdgeLight({
  required final Animation<double> lit,
  required final ValueListenable<double> pointerY,

  /// Whether a release hides the panel: the whole edge lights to say so.
  required final Animation<double> armed,
  required final Color color,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([lit, pointerY, armed]));

  static const double _reach = 110;
  static const double _thickness = 2;

  @override
  void paint(Canvas canvas, Size size) {
    if (lit.value <= 0) return;
    final strong = color.withValues(alpha: color.a * lit.value);
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, pointerY.value),
      width: _thickness,
      height: _reach * 2,
    );
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawRect(
        Rect.fromCenter(center: size.center(Offset.zero), width: _thickness, height: size.height),
        Paint()..color = strong.withValues(alpha: strong.a * armed.value),
      )
      ..drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              strong.withValues(alpha: 0),
              strong.withValues(alpha: strong.a * 0.35),
              strong,
              strong.withValues(alpha: strong.a * 0.35),
              strong.withValues(alpha: 0),
            ],
            stops: const [0, 0.25, 0.5, 0.75, 1],
          ).createShader(rect),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_EdgeLight oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.lit != lit ||
      oldDelegate.pointerY != pointerY ||
      oldDelegate.armed != armed;
}
