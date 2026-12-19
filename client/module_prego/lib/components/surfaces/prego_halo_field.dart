/// Halo's background: a slow veil of light over ink navy, or a pale wash on paper.
library;

import "dart:math" as math;
import "dart:ui" as ui;

import "package:flutter/foundation.dart";
import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";

import "../../motion/prego_motion.dart";
import "../../motion/prego_reduced_motion.dart";
import "../../theme/prego_theme.dart";

/// Halo's background, drawn by a fragment shader to fill the space it is given.
///
/// In dark mode it is ink navy with one slow veil of indigo and teal in its
/// upper part, a vignette and film grain; in light mode it is paper, slightly
/// cool at the top, with the same veil as a pale wash.
///
/// When the screen shows Sesori's presence, [presenceAt] says where its
/// centre sits, and its light spills softly onto the field around it.
///
/// Switching [arrived] on flares the veil once, alongside the presence's own
/// arrival; mounting already arrived shows no flare. Switching [settled] on
/// eases the whole field into the surface the next screen draws on
/// (`bgSurface1` in dark mode, `bgSecondary` in light), exactly, so the hand-off
/// shows no flash. Once settled it stops drawing frames.
///
/// Reduced motion holds a still frame with no flare; the settle still eases,
/// as a dissolve. It also stops while its route is hidden. The field is
/// decorative: a screen reader finds nothing in it.
class const PregoHaloField({
  super.key,
  required final bool arrived,
  required final bool settled,

  /// Where the presence's centre sits on the field; null when the screen
  /// shows no presence.
  required final Alignment? presenceAt,
}) extends StatefulWidget {
  /// The shader's asset key. This package's own tests see its assets without
  /// the package prefix, so they set it before the first field builds.
  @visibleForTesting
  static String debugShaderAsset = "packages/theme_prego/shaders/prego_halo_field.frag";

  @override
  State<PregoHaloField> createState() => _PregoHaloFieldState();
}

class _PregoHaloFieldState()
    extends State<PregoHaloField>
    with TickerProviderStateMixin, WidgetsBindingObserver, PregoReducedMotionStateMixin {
  /// How long the hand-off into the next surface takes.
  static const _settleDuration = Duration(milliseconds: 1400);

  /// How long an arrival's flare takes to fade.
  static const _flareDuration = Duration(milliseconds: 1400);

  /// The colours shown until the shader has loaded: the top of the field.
  static const _darkFallback = Color(0xFF030407);
  static const _lightFallback = Color(0xFFF5F7FB);

  /// The compiled shader, kept once loaded so that a field on the next screen
  /// draws from its first frame.
  static ui.FragmentProgram? _program;

  ui.FragmentShader? _shader;
  late final Ticker _clock;

  /// Seconds of drift for the veil and grain; held still under reduced motion.
  final _time = ValueNotifier<double>(0);
  double _timeAtStart = 0;

  /// Runs once per arrival, and rests complete.
  late final AnimationController _flare;
  late final AnimationController _settle;

  double get _settleTarget => widget.settled ? 1 : 0;

  @override
  void initState() {
    super.initState();
    _clock = createTicker((elapsed) => _time.value = _timeAtStart + elapsed.inMicroseconds / 1e6);
    _flare = AnimationController(vsync: this, duration: _flareDuration, value: 1);
    _settle = AnimationController(vsync: this, duration: _settleDuration, value: _settleTarget)
      ..addStatusListener((_) => syncMotion());
    final program = _program;
    if (program != null) {
      _shader = program.fragmentShader();
      return;
    }
    // Until the first load completes the field shows its plain top colour.
    ui.FragmentProgram.fromAsset(PregoHaloField.debugShaderAsset).then((program) {
      _program = program;
      if (!mounted) return;
      setState(() => _shader = program.fragmentShader());
    });
  }

  @override
  bool get motionEnabled => TickerMode.valuesOf(context).enabled && !(widget.settled && _settle.isCompleted);

  @override
  void startMotion() {
    if (_clock.isActive) return;
    _timeAtStart = _time.value;
    _clock.start();
    // Carry on a flare that losing focus held part-way.
    if (_flare.value < 1 && !_flare.isAnimating) _flare.forward();
  }

  @override
  void stopMotion() {
    _clock.stop();
    // An unfocused window is still on screen: hold the flare on its frame.
    if (motionPausedForFocus) {
      _flare.stop();
    } else {
      _flare.value = 1;
    }
  }

  @override
  void didUpdateWidget(PregoHaloField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.arrived && !oldWidget.arrived && motionAllowed) _flare.forward(from: 0);
    if (widget.settled != oldWidget.settled) {
      _settle.animateTo(_settleTarget, curve: PregoMotion.standardCurve);
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _flare.dispose();
    _settle.dispose();
    _time.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    final light = colors.brightness == .light;
    final settleColor = light ? colors.bgSecondary : colors.bgSurface1;
    final shader = _shader;
    if (shader == null) {
      return ColoredBox(color: widget.settled ? settleColor : (light ? _lightFallback : _darkFallback));
    }
    return RepaintBoundary(
      child: SizedBox.expand(
        child: CustomPaint(
          painter: _HaloFieldPainter(
            shader: shader,
            light: light,
            settleColor: settleColor,
            presenceAt: widget.presenceAt,
            time: _time,
            flare: _flare,
            settle: _settle,
          ),
        ),
      ),
    );
  }
}

class _HaloFieldPainter({
  required final ui.FragmentShader shader,
  required final bool light,
  required final Color settleColor,
  required final Alignment? presenceAt,
  required final ValueListenable<double> time,
  required final Animation<double> flare,
  required final Animation<double> settle,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([time, flare, settle]));

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // Bright at the arrival, then a quick exponential fade.
    final flareValue = flare.value < 1 ? math.exp(-flare.value * 4.6) : 0.0;
    final presence = presenceAt;
    final presenceCentre = presence == null ? Offset.zero : presence.alongSize(size);
    final values = [
      size.width,
      size.height,
      time.value,
      flareValue,
      if (light) 1.0 else 0.0,
      settle.value,
      settleColor.r,
      settleColor.g,
      settleColor.b,
      presenceCentre.dx,
      presenceCentre.dy,
      if (presence == null) 0.0 else 0.6 + 0.4 * flareValue,
    ];
    for (final (index, value) in values.indexed) {
      shader.setFloat(index, value);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_HaloFieldPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.light != light ||
      oldDelegate.settleColor != settleColor ||
      oldDelegate.presenceAt != presenceAt;
}
