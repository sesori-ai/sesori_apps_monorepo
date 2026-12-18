/// Halo's paced entrance: label, then headline, then body, then actions.
library;

import "package:material_ui/material_ui.dart";

import "prego_motion.dart";
import "prego_reduced_motion.dart";

/// Where an element enters in a Halo screen's paced entrance, and how long
/// after the screen appears it starts.
enum PregoStaggerBeat({required final Duration delay}) {
  /// The small capitals above the headline.
  label(delay: Duration(milliseconds: 120)),

  /// The headline.
  headline(delay: Duration(milliseconds: 240)),

  /// The text under the headline.
  body(delay: Duration(milliseconds: 480)),

  /// The screen's buttons and what goes with them.
  actions(delay: Duration(milliseconds: 680)),
}

/// Fades [child] in and lifts it a few pixels into place at its [beat] of the
/// screen's entrance, so a Halo screen reads in order: label, headline, body,
/// actions.
///
/// Each beat starts on its own when the widget first appears, so siblings in
/// different parts of a screen keep the same rhythm without sharing a parent.
/// The entrance plays once; rebuilding never replays it.
///
/// Reduced motion shows [child] in place at once. A screen reader finds the
/// content from the first frame, and taps reach it while it is still fading.
class const PregoStagger({super.key, required final PregoStaggerBeat beat, required final Widget child})
    extends StatefulWidget {
  /// How far below its place the content starts.
  static const rise = 10.0;

  @override
  State<PregoStagger> createState() => _PregoStaggerState();
}

class _PregoStaggerState() extends State<PregoStagger> with SingleTickerProviderStateMixin {
  late final AnimationController _entrance;
  late final Animation<double> _shown;

  @override
  void initState() {
    super.initState();
    final delay = widget.beat.delay;
    final total = delay + PregoMotion.gentle;
    _entrance = AnimationController(vsync: this, duration: total);
    _shown = CurvedAnimation(
      parent: _entrance,
      curve: Interval(delay.inMicroseconds / total.inMicroseconds, 1, curve: PregoMotion.emphasizedCurve),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entrance.isCompleted) return;
    if (prefersReducedMotion(context)) {
      _entrance.value = 1;
    } else if (!_entrance.isAnimating) {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shown,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _shown.value,
        alwaysIncludeSemantics: true,
        child: Transform.translate(offset: Offset(0, PregoStagger.rise * (1 - _shown.value)), child: child),
      ),
    );
  }
}
