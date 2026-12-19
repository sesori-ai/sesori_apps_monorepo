/// Sesori's presence: a thin ring of flowing light.
library;

import "dart:math" as math;
import "dart:ui" as ui;

import "package:flutter/foundation.dart";
import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";

import "../../motion/prego_motion.dart";
import "../../motion/prego_reduced_motion.dart";
import "../../theme/prego_theme.dart";

/// What Sesori's presence is showing.
enum PregoPresencePhase() {
  /// At rest: the ring breathes slowly.
  resting,

  /// Waiting on something elsewhere, such as the computer connecting: a comet
  /// of light travels round the ring.
  waiting,

  /// Something arrived: the ring closes, flashes once and sends one ripple
  /// out, then holds a slight lift.
  arrived,
}

/// Sesori's presence, the Halo ring: a ring of light whose colour flows round
/// it, drawn by a fragment shader so its line stays one device pixel sharp at
/// every size, in both themes.
///
/// It grows in when it first appears, then shows [phase]. Changing [phase]
/// eases between them; entering [PregoPresencePhase.arrived] flashes and sends
/// a ripple out once. Mounting already arrived shows the held lift without
/// the flash.
///
/// The ring sits inside a [diameter] square, and its glow and ripple spread up
/// to half a [diameter] beyond it, so give it room and don't clip it.
///
/// While [speaking], the halo widens and lifts, a bright sweep travels round
/// it with a quick shimmer, and the colours run round the ring from azure
/// through cyan to violet; the ring's line never moves. The look is tuned by
/// the shader's VOICE_ constants, the easing by [speakingEaseIn] and
/// [speakingEaseOut]. It eases in and out, so whoever sets [speaking] decides
/// only when it starts and stops.
///
/// Reduced motion holds a still frame: no breath, flow, travel, flash or
/// ripple. Every phase still reads, as a partial comet while waiting and a
/// held glow once arrived. Speaking then only shifts the colours, at once, with no
/// halo change. It also stops while its route is hidden and while
/// it is scrolled out of its nearest scrollable's view. The ring is
/// decorative: the screen around it says what is happening.
class const PregoPresence({
  super.key,
  required final PregoPresencePhase phase,
  required final double diameter,
  required final bool speaking,
}) extends StatefulWidget {
  /// The shader's asset key. This package's own tests see its assets without
  /// the package prefix, so they set it before the first presence builds.
  @visibleForTesting
  static String debugShaderAsset = "packages/theme_prego/shaders/prego_presence.frag";

  /// How long the ring takes to start speaking.
  static const speakingEaseIn = PregoMotion.gentle;

  /// How long the ring takes to settle once it stops speaking.
  static const speakingEaseOut = PregoMotion.slow;

  @override
  State<PregoPresence> createState() => _PregoPresenceState();
}

class _PregoPresenceState()
    extends State<PregoPresence>
    with TickerProviderStateMixin, WidgetsBindingObserver, PregoReducedMotionStateMixin {
  static const _igniteDuration = Duration(milliseconds: 1400);

  /// The frame held under reduced motion: the comet a third of the way round.
  static const _stillTime = 1.35;

  /// The compiled shader, kept once loaded so that a presence on the next
  /// screen draws from its first frame.
  static ui.FragmentProgram? _program;

  ui.FragmentShader? _shader;
  late final Ticker _clock;

  /// Seconds of ambient motion: the breath, the flow and the comet.
  final _time = ValueNotifier<double>(_stillTime);
  double _timeAtStart = _stillTime;
  late final AnimationController _ignite;
  late final AnimationController _listen;
  late final AnimationController _arrive;

  /// How much the ring is speaking, eased towards [PregoPresence.speaking].
  late final AnimationController _voice;

  /// Runs once per arrival, for its flash and ripple, and rests complete.
  late final AnimationController _arrival;

  double get _listenTarget => widget.phase == .waiting ? 1 : 0;
  double get _arriveTarget => widget.phase == .arrived ? 1 : 0;
  double get _voiceTarget => widget.speaking ? 1 : 0;

  @override
  void initState() {
    super.initState();
    _clock = createTicker((elapsed) => _time.value = _timeAtStart + elapsed.inMicroseconds / 1e6);
    _ignite = AnimationController(vsync: this, duration: _igniteDuration);
    _listen = AnimationController(vsync: this, duration: PregoMotion.gentle, value: _listenTarget);
    _arrive = AnimationController(vsync: this, duration: PregoMotion.gentle, value: _arriveTarget);
    _arrival = AnimationController(vsync: this, duration: _PresencePainter.arrivalDuration, value: 1);
    _voice = AnimationController(vsync: this, value: _voiceTarget);
    final program = _program;
    if (program != null) {
      _shader = program.fragmentShader();
      return;
    }
    // Until the first load completes the presence holds its space, empty.
    ui.FragmentProgram.fromAsset(PregoPresence.debugShaderAsset).then((program) {
      _program = program;
      if (!mounted) return;
      setState(() => _shader = program.fragmentShader());
    });
  }

  /// The nearest scrollable's position, followed so that a ring scrolled out
  /// of sight stops instead of painting every frame unseen.
  ScrollPosition? _scrollPosition;

  /// Whether the ring, glow included, overlaps its scrollable's viewport.
  bool _inView = true;
  bool _inViewCheckScheduled = false;

  @override
  bool get motionEnabled => TickerMode.valuesOf(context).enabled && _inView;

  @override
  void didChangeDependencies() {
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _scrollPosition) {
      _scrollPosition?.removeListener(_scheduleInViewCheck);
      _scrollPosition = position?..addListener(_scheduleInViewCheck);
      // Built inside a scrollable, it may start out of sight. Moved out of one
      // (a GlobalKey reparent), nothing can hide it any more.
      if (position != null) {
        _scheduleInViewCheck();
      } else {
        _inView = true;
      }
    }
    super.didChangeDependencies();
  }

  /// A scroll moves the ring only at the next layout, so measure after it.
  void _scheduleInViewCheck() {
    if (_inViewCheckScheduled) return;
    _inViewCheckScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _inViewCheckScheduled = false;
      _checkInView();
    });
  }

  void _checkInView() {
    if (!mounted) return;
    final ring = context.findRenderObject();
    final viewport = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (ring is! RenderBox || viewport is! RenderBox || !ring.hasSize || !viewport.hasSize) return;
    final glow = widget.diameter / 2;
    final ringRect = (ring.localToGlobal(Offset.zero) & ring.size).inflate(glow);
    final inView = ringRect.overlaps(viewport.localToGlobal(Offset.zero) & viewport.size);
    if (inView == _inView) return;
    _inView = inView;
    syncMotion();
  }

  @override
  void startMotion() {
    if (!_clock.isActive) {
      _timeAtStart = _time.value;
      _clock.start();
    }
    // Carry on any transition that losing focus held part-way.
    if (_ignite.value < 1 && !_ignite.isAnimating) _ignite.forward();
    if (_listen.value != _listenTarget && !_listen.isAnimating) {
      _animatePhase(controller: _listen, target: _listenTarget);
    }
    if (_arrive.value != _arriveTarget && !_arrive.isAnimating) {
      _animatePhase(controller: _arrive, target: _arriveTarget);
    }
    if (_arrival.value < 1 && !_arrival.isAnimating) _arrival.forward();
    if (_voice.value != _voiceTarget && !_voice.isAnimating) _animateVoice();
  }

  @override
  void stopMotion() {
    _clock.stop();
    // Reduced motion holds the designed pose. Any other pause (an unfocused
    // window, a scroll out of view) freezes where the comet is, so the ring
    // doesn't jump when the window loses focus and resumes from the same frame.
    if (prefersReducedMotion(context)) _time.value = _stillTime;
    if (motionPausedForFocus) {
      // Still on screen: hold every transition on its frame for startMotion.
      for (final controller in [_ignite, _listen, _arrive, _arrival, _voice]) {
        controller.stop();
      }
      // A ring first built unfocused has no entrance to hold; show it lit.
      if (_ignite.value == 0) _ignite.value = 1;
      return;
    }
    _ignite.value = 1;
    _listen.value = _listenTarget;
    _arrive.value = _arriveTarget;
    _arrival.value = 1;
    _voice.value = _voiceTarget;
  }

  @override
  void didUpdateWidget(PregoPresence oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.speaking != oldWidget.speaking) {
      // Out of view or under reduced motion it settles at once, drawing no
      // frames for a change no one sees move.
      if (motionAllowed) {
        _animateVoice();
      } else {
        _voice.value = _voiceTarget;
      }
    }
    if (widget.phase == oldWidget.phase) return;
    if (!motionAllowed) {
      _listen.value = _listenTarget;
      _arrive.value = _arriveTarget;
      return;
    }
    _animatePhase(controller: _listen, target: _listenTarget);
    _animatePhase(controller: _arrive, target: _arriveTarget);
    if (widget.phase == .arrived) _arrival.forward(from: 0);
  }

  void _animatePhase({required AnimationController controller, required double target}) {
    controller.animateTo(target, curve: PregoMotion.emphasizedCurve);
  }

  /// Eases the voice towards its target, over the share of the full ease that
  /// is left, so a voice resumed part-way keeps its pace.
  void _animateVoice() {
    final full = widget.speaking ? PregoPresence.speakingEaseIn : PregoPresence.speakingEaseOut;
    _voice.animateTo(
      _voiceTarget,
      duration: full * (_voiceTarget - _voice.value).abs(),
      curve: PregoMotion.standardCurve,
    );
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_scheduleInViewCheck);
    _clock.dispose();
    _ignite.dispose();
    _listen.dispose();
    _arrive.dispose();
    _arrival.dispose();
    _voice.dispose();
    _time.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = Size.square(widget.diameter);
    final shader = _shader;
    if (shader == null) return SizedBox.fromSize(size: size);
    final colors = context.prego.colors;
    return RepaintBoundary(
      child: CustomPaint(
        size: size,
        painter: _PresencePainter(
          shader: shader,
          light: colors.brightness == .light,
          reduced: prefersReducedMotion(context),
          devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
          azure: colors.presenceAzure,
          cyan: colors.presenceCyan,
          violet: colors.presenceViolet,
          time: _time,
          ignite: _ignite,
          listen: _listen,
          arrive: _arrive,
          arrival: _arrival,
          voice: _voice,
        ),
      ),
    );
  }
}

class _PresencePainter({
  required final ui.FragmentShader shader,
  required final bool light,
  required final bool reduced,
  required final double devicePixelRatio,
  required final Color azure,
  required final Color cyan,
  required final Color violet,
  required final ValueListenable<double> time,
  required final Animation<double> ignite,
  required final Animation<double> listen,
  required final Animation<double> arrive,
  required final AnimationController arrival,
  required final Animation<double> voice,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([time, ignite, listen, arrive, arrival, voice]));

  /// How long an arrival's ripple travels; its flash fades over [_flashSeconds].
  static const arrivalDuration = Duration(milliseconds: 1800);
  static const _flashSeconds = 1.4;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final arriving = arrival.value < 1;
    final arrivalSeconds = arrival.value * arrivalDuration.inMilliseconds / 1000;
    // Reduced motion has no pulse, so the arrival reads as a held glow lift.
    final flash = reduced
        ? 0.45 * arrive.value
        : arriving
        ? math.exp(-arrivalSeconds * 4.6 / _flashSeconds)
        : 0.0;
    final ripple = !reduced && arriving ? arrivalSeconds : -1.0;
    // The canvas is twice the box, centred on it, so the glow has room.
    final canvasSize = size * 2;
    final values = [
      canvasSize.width,
      canvasSize.height,
      time.value,
      if (light) 1.0 else 0.0,
      1 / (size.width / 2 * devicePixelRatio),
      PregoMotion.emphasizedCurve.transform(ignite.value),
      listen.value,
      arrive.value,
      flash,
      ripple,
      // Reduced motion keeps the halo still: speaking only shifts the colours.
      if (reduced) 0.0 else voice.value,
      voice.value,
      azure.r,
      azure.g,
      azure.b,
      cyan.r,
      cyan.g,
      cyan.b,
      violet.r,
      violet.g,
      violet.b,
    ];
    for (final (index, value) in values.indexed) {
      shader.setFloat(index, value);
    }
    canvas
      ..save()
      ..translate(-size.width / 2, -size.height / 2)
      ..drawRect(
        Offset.zero & canvasSize,
        Paint()
          ..shader = shader
          // Light adds onto a dark page; on paper it is pigment laid over.
          ..blendMode = light ? BlendMode.srcOver : BlendMode.plus,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_PresencePainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.light != light ||
      oldDelegate.reduced != reduced ||
      oldDelegate.devicePixelRatio != devicePixelRatio ||
      oldDelegate.azure != azure ||
      oldDelegate.cyan != cyan ||
      oldDelegate.violet != violet;
}
