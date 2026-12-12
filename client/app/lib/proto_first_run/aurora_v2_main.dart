// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Round 2: two polished takes on the "Living aurora" first run, as one
// self-playing timeline each (splash, sign-in, computer connecting, Meet
// Sesori picker, Sesori's first message), for recordings on a headless iOS
// simulator:
//
//   flutter run -t lib/proto_first_run/aurora_v2_main.dart \
//     --dart-define=PROTO_VARIANT=halo|bloom [--dart-define=PROTO_REDUCED=true]
//
// The timeline is a pure function of elapsed time, so every run records the
// same frames. All data is fixture data.
import "dart:math" as math;
import "dart:ui" as ui;

import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "proto_kit.dart";

const _variantName = String.fromEnvironment("PROTO_VARIANT", defaultValue: "halo");
const _forceReduced = bool.fromEnvironment("PROTO_REDUCED");

enum _Variant { halo, bloom }

final _variant = _variantName == "bloom" ? _Variant.bloom : _Variant.halo;

/// Storyboard beats, in seconds.
abstract final class _T {
  static const signIn = 3.2;
  static const press = 6.0;
  static const connect = 7.2;
  static const connected = 10.6;
  static const picker = 13.0;
  static const pickTap = 16.0;
  static const preparing = 16.8;
  static const ready = 19.0;
  static const message = 19.4;
  static const speak = 20.1;
  static const scanTap = 28.2;
  static const end = 31.5;
}

const _persona = developer;
const _claudeTint = Color(0xFFD97757);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final program = await ui.FragmentProgram.fromAsset("shaders/aurora.frag");
  runApp(_App(program: program));
}

class _App extends StatelessWidget {
  const _App({required this.program});
  final ui.FragmentProgram program;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildPregoThemeData(brightness: Brightness.dark),
      home: _Clock(program: program),
    );
  }
}

class _Clock extends StatefulWidget {
  const _Clock({required this.program});
  final ui.FragmentProgram program;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final ui.FragmentShader _shader = widget.program.fragmentShader();
  double _t = 0;

  @override
  void initState() {
    super.initState();
    var loop = -1;
    _ticker = createTicker((elapsed) {
      final s = elapsed.inMilliseconds / 1000;
      final l = (s / _T.end).floor();
      if (l != loop) {
        loop = l;
        // The recorder trims each video to one whole loop from this marker.
        debugPrint("SESORI_STEP: loop $l");
      }
      setState(() => _t = s % _T.end);
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _shader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = _forceReduced || prefersReducedMotion(context);
    return _Stage(t: _t, shader: _shader, reduced: reduced);
  }
}

// ================================================================ stage

/// Where the orb rests during each beat.
class _Pose {
  const _Pose(this.at, this.center, this.diameter);
  final double at;
  final Offset center;
  final double diameter;
}

class _Stage extends StatelessWidget {
  const _Stage({required this.t, required this.shader, required this.reduced});
  final double t;
  final ui.FragmentShader shader;
  final bool reduced;

  bool get _halo => _variant == _Variant.halo;

  List<_Pose> _poses(Size s, EdgeInsets pad) {
    final top = pad.top;
    if (_halo) {
      return [
        _Pose(0, Offset(s.width / 2, s.height * 0.40), 124),
        _Pose(_T.signIn - 0.1, Offset(s.width / 2, top + 70), 64),
        _Pose(_T.connect, Offset(s.width / 2, s.height * 0.30), 120),
        _Pose(_T.picker, Offset(28 + 20, top + 40), 40),
        _Pose(_T.preparing + 0.2, Offset(s.width / 2, s.height * 0.38), 104),
        _Pose(_T.message, Offset(24 + 13, top + 30), 26),
      ];
    }
    return [
      _Pose(0, Offset(s.width / 2, s.height * 0.38), 150),
      _Pose(_T.signIn - 0.1, Offset(s.width / 2, top + 96), 96),
      _Pose(_T.connect, Offset(s.width / 2, s.height * 0.32), 150),
      _Pose(_T.picker, Offset(s.width / 2, top + 58), 64),
      _Pose(_T.preparing + 0.2, Offset(s.width / 2, s.height * 0.40), 130),
      _Pose(_T.message, Offset(s.width / 2, top + 34), 40),
    ];
  }

  /// Orb centre, diameter, and a 0..1 "in flight" amount for squash-stretch.
  (Offset, double, double, double) _orb(Size s, EdgeInsets pad) {
    final poses = _poses(s, pad);
    var i = 0;
    while (i + 1 < poses.length && t >= poses[i + 1].at) {
      i++;
    }
    final cur = poses[i];
    if (i == 0) {
      return (cur.center, cur.diameter, 0, 1);
    }
    final prev = poses[i - 1];
    const travel = 0.95;
    if (reduced) {
      // No travel: fade out where it was, fade in where it goes.
      final fade = (t - cur.at) / 0.3;
      final opacity = fade < 1 ? fade.clamp(0.0, 1.0) : 1.0;
      return (cur.center, cur.diameter, 0, opacity);
    }
    final p = _halo
        ? prog(t, cur.at, travel, curve: ProtoMotion.standard)
        : spring(t, cur.at, travel * 1.2, damping: 6.5, wobbles: 1.1);
    final c = Offset.lerp(prev.center, cur.center, p) ?? cur.center;
    final d = ui.lerpDouble(prev.diameter, cur.diameter, p) ?? cur.diameter;
    final flight = math.sin(math.pi * prog(t, cur.at, travel, curve: Curves.linear));
    return (c, d, flight, 1);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final (center, diameter, flight, orbOpacity) = _orb(size, pad);
    final ignite = reduced ? prog(t, 0.1, 0.3) : prog(t, 0.15, 1.4);
    final connectFlare = reduced ? 0.0 : pulse(t, _T.connected, length: 1.4);
    final successFlare = reduced ? 0.0 : pulse(t, _T.scanTap + 0.15, length: 1.2);
    final readyFlare = reduced ? 0.0 : 0.5 * pulse(t, _T.ready, length: 1.0);
    final flare = math.max(connectFlare, math.max(successFlare, readyFlare));
    final tintAmt = (_halo ? 0.35 : 0.6) * prog(t, _T.pickTap, 1.2) * (1 - prog(t, _T.message, 1.5));
    final dim = 0.5 * prog(t, _T.message - 0.2, 1.2, curve: ProtoMotion.standard);
    final speaking = reduced ? 0.0 : voice(text: _persona.greeting, t: t, start: _T.speak);
    final inhale = reduced ? 0.0 : math.sin(math.pi * prog(t, _T.speak - 0.6, 0.6, curve: Curves.easeInOut));

    final bgTime = reduced ? 7.0 : t + 3;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: reduced ? 1 : prog(t, 0, 1.0, curve: Curves.easeOut),
              child: CustomPaint(
                painter: _FieldPainter(
                  shader: shader,
                  t: bgTime,
                  flare: flare,
                  orb: center,
                  orbGlow: ignite * orbOpacity * (0.6 + 0.4 * flare),
                  dim: dim,
                  tint: _claudeTint,
                  tintAmt: tintAmt,
                ),
              ),
            ),
          ),
          Positioned(
            left: center.dx - diameter * 1.5,
            top: center.dy - diameter * 1.5,
            width: diameter * 3,
            height: diameter * 3,
            child: Opacity(
              opacity: (ignite * orbOpacity).clamp(0.0, 1.0),
              child: CustomPaint(
                painter: _halo
                    ? _HaloOrbPainter(
                        t: t,
                        diameter: diameter * (reduced ? 1 : (0.6 + 0.4 * ignite) * (1 + 0.06 * inhale)),
                        flare: flare,
                        voice: speaking,
                        tint: _claudeTint,
                        tintAmt: tintAmt,
                        reduced: reduced,
                      )
                    : _BloomOrbPainter(
                        t: t,
                        diameter: diameter * (reduced ? 1 : spring(t, 0.15, 1.3) * (1 + 0.08 * inhale)),
                        flare: flare,
                        voice: speaking,
                        flight: flight,
                        tint: _claudeTint,
                        tintAmt: tintAmt,
                        reduced: reduced,
                      ),
              ),
            ),
          ),
          if (_halo)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _HaloRingPainter(t: t, center: center, diameter: diameter, reduced: reduced),
                ),
              ),
            )
          else
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _BloomFxPainter(t: t, center: center, diameter: diameter, reduced: reduced),
                ),
              ),
            ),
          Positioned.fill(
            child: SafeArea(
              child: _halo
                  ? _HaloScreens(t: t, reduced: reduced, size: size)
                  : _BloomScreens(t: t, reduced: reduced, size: size),
            ),
          ),
        ],
      ),
    );
  }
}

// ================================================================ painters

class _FieldPainter extends CustomPainter {
  _FieldPainter({
    required this.shader,
    required this.t,
    required this.flare,
    required this.orb,
    required this.orbGlow,
    required this.dim,
    required this.tint,
    required this.tintAmt,
  });

  final ui.FragmentShader shader;
  final double t;
  final double flare;
  final Offset orb;
  final double orbGlow;
  final double dim;
  final Color tint;
  final double tintAmt;

  @override
  void paint(Canvas canvas, Size size) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, t)
      ..setFloat(3, flare)
      ..setFloat(4, _variant == _Variant.halo ? 0 : 1)
      ..setFloat(5, orb.dx)
      ..setFloat(6, orb.dy)
      ..setFloat(7, orbGlow)
      ..setFloat(8, dim)
      ..setFloat(9, tint.r * tintAmt)
      ..setFloat(10, tint.g * tintAmt)
      ..setFloat(11, tint.b * tintAmt);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_FieldPainter old) => true;
}

/// Halo: a glass pearl with a slow inner current and a soft rim light.
class _HaloOrbPainter extends CustomPainter {
  _HaloOrbPainter({
    required this.t,
    required this.diameter,
    required this.flare,
    required this.voice,
    required this.tint,
    required this.tintAmt,
    required this.reduced,
  });

  final double t;
  final double diameter;
  final double flare;
  final double voice;
  final Color tint;
  final double tintAmt;
  final bool reduced;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final breath = reduced ? 0.5 : 0.5 + 0.5 * math.sin(t * 2 * math.pi / ProtoMotion.breathHalo);
    final r = diameter / 2 * (0.975 + 0.05 * breath + 0.08 * flare + 0.05 * voice);
    if (r <= 0) return;

    // Outer glow: wide, faint, and brighter while Sesori speaks.
    final glowA = 0.20 + 0.10 * breath + 0.35 * flare + 0.25 * voice;
    canvas.drawCircle(
      c,
      r * 1.9,
      Paint()
        ..shader = ui.Gradient.radial(c, r * 1.9, [
          const Color(0xFF8DA2FF).withValues(alpha: glowA),
          const Color(0xFF8DA2FF).withValues(alpha: 0),
        ]),
    );

    // Body: a deep pearl lit from the top left.
    final body = Paint()
      ..shader = ui.Gradient.radial(
        c - Offset(r * 0.32, r * 0.38),
        r * 1.45,
        const [Color(0xFFF3F6FF), Color(0xFFA9B9FF), Color(0xFF4E5FD8), Color(0xFF141A4F)],
        const [0.0, 0.28, 0.68, 1.0],
      );
    canvas.drawCircle(c, r, body);

    // Inner current: a slow teal and violet sweep, clipped to the body.
    canvas
      ..save()
      ..clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)))
      ..translate(c.dx, c.dy)
      ..rotate(reduced ? 0.6 : t * 0.22)
      ..translate(-c.dx, -c.dy);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = ui.Gradient.sweep(
          c,
          [
            const Color(0xFF00C2B8).withValues(alpha: 0.0),
            const Color(0xFF00C2B8).withValues(alpha: 0.62),
            const Color(0xFF9B6BFF).withValues(alpha: 0.5),
            const Color(0xFF00C2B8).withValues(alpha: 0.0),
          ],
          const [0.0, 0.35, 0.7, 1.0],
        ),
    );
    if (tintAmt > 0) {
      canvas.drawCircle(c, r, Paint()..color = tint.withValues(alpha: 0.45 * tintAmt));
    }
    canvas.restore();

    // Rim light and a soft specular highlight.
    canvas.drawCircle(
      c,
      r - 0.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = ui.Gradient.linear(c - Offset(r, r), c + Offset(r, r), [
          Colors.white.withValues(alpha: 0.55),
          Colors.white.withValues(alpha: 0.04),
        ]),
    );
    canvas.drawOval(
      Rect.fromCenter(center: c - Offset(r * 0.34, r * 0.46), width: r * 0.7, height: r * 0.36),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.5)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.12),
    );
  }

  @override
  bool shouldRepaint(_HaloOrbPainter old) => true;
}

/// Halo's ring: listens while the computer connects, fills while Sesori gets
/// ready, and sends one slow ripple out on each arrival.
class _HaloRingPainter extends CustomPainter {
  _HaloRingPainter({required this.t, required this.center, required this.diameter, required this.reduced});

  final double t;
  final Offset center;
  final double diameter;
  final bool reduced;

  @override
  void paint(Canvas canvas, Size size) {
    final r = diameter / 2 * 1.42;
    final listening = window(t, _T.connect + 0.6, _T.connected + 0.5, fadeIn: 0.6, fadeOut: 0.5);
    final filling = window(t, _T.preparing + 0.6, _T.ready + 0.5, fadeIn: 0.4, fadeOut: 0.5);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.10 * math.max(listening, filling));
    canvas.drawCircle(center, r, track);

    if (listening > 0) {
      final arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      if (t < _T.connected) {
        // An unhurried listening sweep.
        final start = reduced ? -math.pi / 2 : t * 1.4;
        arc.shader = ui.Gradient.sweep(
          center,
          [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: 0.8 * listening)],
          const [0.0, 1.0],
          TileMode.clamp,
          start,
          start + 1.4,
        );
        canvas.drawArc(Rect.fromCircle(center: center, radius: r), start, 1.4, false, arc);
      } else {
        // Arrival: the arc closes into a full ring.
        final close = reduced ? 1.0 : prog(t, _T.connected, 0.45);
        arc.color = Colors.white.withValues(alpha: 0.85 * listening);
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r),
          -math.pi / 2,
          2 * math.pi * (0.25 + 0.75 * close),
          false,
          arc,
        );
      }
    }
    if (filling > 0) {
      final p = reduced ? 1.0 : prog(t, _T.preparing + 0.6, _T.ready - _T.preparing - 0.6, curve: Curves.easeInOut);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        -math.pi / 2,
        2 * math.pi * p,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.85 * filling),
      );
    }
    if (reduced) return;
    for (final start in [_T.connected + 0.3, _T.ready, _T.scanTap + 0.15]) {
      final q = ((t - start) / 1.6).clamp(0.0, 1.0);
      if (q <= 0 || q >= 1) continue;
      final e = ProtoMotion.emphasized.transform(q);
      canvas.drawCircle(
        center,
        diameter / 2 * (1.1 + 2.2 * e),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4 * (1 - q) + 0.2
          ..color = Colors.white.withValues(alpha: 0.42 * (1 - q) * (1 - q)),
      );
    }
  }

  @override
  bool shouldRepaint(_HaloRingPainter old) => true;
}

/// Bloom: a liquid, colourful blob that wobbles, squashes in flight and
/// talks with its whole body.
class _BloomOrbPainter extends CustomPainter {
  _BloomOrbPainter({
    required this.t,
    required this.diameter,
    required this.flare,
    required this.voice,
    required this.flight,
    required this.tint,
    required this.tintAmt,
    required this.reduced,
  });

  final double t;
  final double diameter;
  final double flare;
  final double voice;
  final double flight;
  final Color tint;
  final double tintAmt;
  final bool reduced;

  static const _violet = Color(0xFF8C4BFF);
  static const _teal = Color(0xFF00D1B8);
  static const _coral = Color(0xFFFF6B8A);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final breath = reduced ? 0.5 : 0.5 + 0.5 * math.sin(t * 2 * math.pi / ProtoMotion.breathBloom);
    final r = diameter / 2 * (0.96 + 0.06 * breath + 0.12 * flare + 0.08 * voice);
    if (r <= 0) return;
    final spinUp = window(t, _T.preparing, _T.ready + 0.3, fadeIn: 0.5, fadeOut: 0.5);
    final wobble = reduced ? 0.0 : 1 + 2.6 * flare + 2.2 * voice + 1.2 * spinUp;

    final path = Path();
    const n = 96;
    for (var i = 0; i <= n; i++) {
      final a = 2 * math.pi * i / n;
      final k =
          1 +
          wobble *
              (0.035 * math.sin(3 * a + 1.3 * t) +
                  0.025 * math.sin(5 * a - 1.9 * t) +
                  0.02 * math.sin(2 * a + 0.7 * t));
      // Squash and stretch along the direction of travel (mostly vertical).
      final sx = 1 - 0.10 * flight;
      final sy = 1 + 0.14 * flight;
      final p = c + Offset(math.cos(a) * r * k * sx, math.sin(a) * r * k * sy);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();

    Color mixTint(Color base) => Color.lerp(base, tint, 0.55 * tintAmt) ?? base;
    final violet = mixTint(_violet);
    final teal = mixTint(_teal);
    final coral = mixTint(_coral);

    canvas.drawPath(
      path,
      Paint()
        ..color = violet.withValues(alpha: 0.55 + 0.3 * flare + 0.2 * voice)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.55),
    );

    final rot = reduced ? 0.8 : t * (0.7 + 3.0 * spinUp);
    canvas
      ..save()
      ..clipPath(path)
      ..translate(c.dx, c.dy)
      ..rotate(rot)
      ..translate(-c.dx, -c.dy);
    // A liquid mesh: soft colour blobs drifting inside the body, so there are
    // no hard seams.
    canvas.drawCircle(c, r * 1.4, Paint()..color = Color.lerp(violet, const Color(0xFF3A2BFF), 0.35) ?? violet);
    for (final (i, col) in [teal, coral, violet, const Color(0xFF5B8CFF)].indexed) {
      final a = i * math.pi / 2 + (reduced ? 0 : t * (0.5 + 0.17 * i));
      final o = c + Offset(math.cos(a), math.sin(a * 1.3)) * r * 0.55;
      canvas.drawCircle(
        o,
        r * 0.75,
        Paint()
          ..color = col.withValues(alpha: 0.9)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.38),
      );
    }
    canvas.restore();
    canvas
      ..save()
      ..clipPath(path);
    // Depth: a dark edge and a bright core.
    canvas.drawCircle(
      c,
      r * 1.2,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r * 1.2,
          [
            Colors.white.withValues(alpha: 0.0),
            const Color(0xFF12062B).withValues(alpha: 0.55),
          ],
          const [0.55, 1.0],
        ),
    );
    canvas.drawCircle(
      c - Offset(r * 0.3, r * 0.34),
      r * 0.7,
      Paint()
        ..shader = ui.Gradient.radial(c - Offset(r * 0.3, r * 0.34), r * 0.7, [
          Colors.white.withValues(alpha: 0.75),
          Colors.white.withValues(alpha: 0),
        ]),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BloomOrbPainter old) => true;
}

/// Bloom's effects: orbiting "looking" satellites while it searches, and
/// sparkle bursts on arrival and success.
class _BloomFxPainter extends CustomPainter {
  _BloomFxPainter({required this.t, required this.center, required this.diameter, required this.reduced});

  final double t;
  final Offset center;
  final double diameter;
  final bool reduced;

  static const _palette = [Color(0xFFB88CFF), Color(0xFF3BF0D8), Color(0xFFFF8FA8), Color(0xFFFFE08A)];

  @override
  void paint(Canvas canvas, Size size) {
    if (reduced) return;
    final r = diameter / 2;
    final searching = window(t, _T.connect + 0.8, _T.connected + 0.25, fadeIn: 0.6, fadeOut: 0.25);
    if (searching > 0) {
      for (var i = 0; i < 3; i++) {
        final a = t * (1.6 + 0.35 * i) + i * 2.1;
        final rr = r * (1.45 + 0.12 * i);
        // Satellites get pulled in as the computer arrives.
        final pull = 1 - prog(t, _T.connected - 0.25, 0.25, curve: Curves.easeIn);
        final p = center + Offset(math.cos(a) * rr * pull, math.sin(a) * rr * 0.86 * pull);
        canvas.drawCircle(
          p,
          3.2,
          Paint()
            ..color = _palette[i].withValues(alpha: searching)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
        );
        for (var k = 1; k < 7; k++) {
          final ta = a - k * 0.07;
          final tp = center + Offset(math.cos(ta) * rr * pull, math.sin(ta) * rr * 0.86 * pull);
          canvas.drawCircle(
            tp,
            2.4 - k * 0.3,
            Paint()..color = _palette[i].withValues(alpha: searching * 0.12 * (7 - k)),
          );
        }
      }
    }
    for (final (start, count) in [(_T.connected, 34), (_T.scanTap + 0.15, 26), (_T.ready, 18)]) {
      final q = ((t - start) / 1.3).clamp(0.0, 1.0);
      if (q <= 0 || q >= 1) continue;
      final e = Curves.easeOutQuart.transform(q);
      for (var i = 0; i < count; i++) {
        final a = i * 2.39996 + start;
        final speed = 0.7 + 0.6 * ((i * 37) % 11) / 11;
        final dist = r * (1.0 + 2.4 * speed * e);
        final p = center + Offset(math.cos(a) * dist, math.sin(a) * dist + 14 * q * q);
        canvas.drawCircle(
          p,
          (2.8 * (1 - q) + 0.6) * (i.isEven ? 1 : 0.7),
          Paint()..color = _palette[i % _palette.length].withValues(alpha: (1 - q) * 0.95),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BloomFxPainter old) => true;
}

// ================================================================ shared bits

Widget _xfade({required double t, required double at, required Widget a, required Widget b, double length = 0.5}) {
  final p = prog(t, at, length, curve: ProtoMotion.standard);
  return Stack(
    children: [
      Opacity(opacity: 1 - p, child: a),
      Opacity(opacity: p, child: b),
    ],
  );
}

/// Briefly presses a control down at [at].
double _press(double t, double at) {
  if (t < at || t > at + 0.35) return 1;
  final q = (t - at) / 0.35;
  return 1 - 0.035 * math.sin(math.pi * q);
}

Widget _googleG(double size) => Text(
  "G",
  style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: const Color(0xFF1A1A1A), height: 1),
);

// ================================================================ Halo screens

/// Halo: calm and editorial. Left-aligned type with a two-tone headline,
/// hairlines instead of boxes, one white primary action per screen, long soft
/// easing and nothing that bounces.
class _HaloScreens extends StatelessWidget {
  const _HaloScreens({required this.t, required this.reduced, required this.size});
  final double t;
  final bool reduced;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _layer(0, _T.signIn - 0.2, _splash(context)),
        _layer(_T.signIn, _T.connect, _signIn(context), exitDy: -18),
        _layer(_T.connect + 0.3, _T.picker, _connect(context)),
        _layer(_T.picker + 0.2, _T.message, _picker(context)),
        _layer(_T.message + 0.2, _T.end + 1, _message(context)),
      ],
    );
  }

  Widget _layer(double start, double end, Widget child, {double exitDy = -10}) {
    if (t < start - 0.01 || t > end + 0.01) return const SizedBox.shrink();
    final out = prog(t, end - 0.4, 0.4, curve: ProtoMotion.exit);
    return Positioned.fill(
      child: Opacity(
        opacity: 1 - out,
        child: Transform.translate(offset: Offset(0, reduced ? 0 : exitDy * out), child: child),
      ),
    );
  }

  Widget _r(double start, Widget child, {double dy = 10}) =>
      reduced ? Opacity(opacity: prog(t, start, 0.25), child: child) : rise(t: t, start: start, child: child, dy: dy);

  TextStyle _label(BuildContext context) => context.prego.textTheme.textXs.medium.copyWith(
    color: Colors.white.withValues(alpha: 0.46),
    letterSpacing: 1.8,
  );

  Widget _splash(BuildContext context) {
    final prego = context.prego;
    // Tracking-in: the wordmark's letters close up as it fades in.
    final p = reduced ? 1.0 : prog(t, 0.7, 1.6);
    return Column(
      children: [
        SizedBox(height: size.height * 0.40 + 70),
        Opacity(
          opacity: prog(t, 0.7, 1.0),
          child: Text(
            "Sesori",
            style: prego.textTheme.displayMd.medium.copyWith(
              color: Colors.white,
              letterSpacing: ui.lerpDouble(10, -1.2, p),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Opacity(
          opacity: 0.8 * prog(t, 1.5, 0.9),
          child: Text("YOUR AGENTS, IN ONE CONVERSATION", style: _label(context)),
        ),
      ],
    );
  }

  Widget _signIn(BuildContext context) {
    final prego = context.prego;
    final s = _T.signIn;
    final head = prego.textTheme.displaySm.medium.copyWith(color: Colors.white, letterSpacing: -0.8, height: 1.18);
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 120, 28, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _r(s + 0.3, Text("WELCOME TO SESORI", style: _label(context))),
          const SizedBox(height: 14),
          _r(s + 0.42, Text("Your computer's AI,", style: head)),
          _r(
            s + 0.54,
            Text("in your pocket.", style: head.copyWith(color: Colors.white.withValues(alpha: 0.5))),
          ),
          const SizedBox(height: 14),
          _r(
            s + 0.7,
            Text(
              "Sesori runs AI agents on your computer and brings you only what needs you. "
              "You'll connect your computer next.",
              style: prego.textTheme.textMd.regular.copyWith(color: Colors.white.withValues(alpha: 0.62)),
            ),
          ),
          const Spacer(),
          _r(
            s + 0.9,
            Transform.scale(
              scale: _press(t, _T.press),
              child: _haloButton(
                context,
                primary: true,
                icon: const Icon(Icons.apple, size: 20, color: Color(0xFF111111)),
                label: "Continue with Apple",
                busy: t > _T.press + 0.25,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _r(s + 0.98, _haloButton(context, icon: _googleG(15), label: "Continue with Google", light: true)),
          const SizedBox(height: 10),
          _r(
            s + 1.06,
            _haloButton(
              context,
              icon: Icon(TablerRegular.brand_github, size: 19, color: Colors.white.withValues(alpha: 0.9)),
              label: "Continue with GitHub",
            ),
          ),
          const SizedBox(height: 16),
          _r(
            s + 1.2,
            Center(
              child: Text(
                "Use email instead",
                style: prego.textTheme.textSm.medium.copyWith(color: Colors.white.withValues(alpha: 0.55)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _r(
            s + 1.3,
            Center(
              child: Text(
                "By continuing you accept the Terms and Privacy Policy.",
                style: prego.textTheme.textXs.regular.copyWith(color: Colors.white.withValues(alpha: 0.32)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _haloButton(
    BuildContext context, {
    required Widget icon,
    required String label,
    bool primary = false,
    bool light = false,
    bool busy = false,
  }) {
    final prego = context.prego;
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: primary ? Colors.white : Colors.white.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(14),
        border: primary ? null : Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (busy)
            const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 1.6, color: Color(0xFF111111)),
            )
          else if (light)
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: icon,
            )
          else
            icon,
          const SizedBox(width: 10),
          Text(
            label,
            style: prego.textTheme.textMd.medium.copyWith(color: primary ? const Color(0xFF111111) : Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _connect(BuildContext context) {
    final prego = context.prego;
    final s = _T.connect + 0.3;
    final head = prego.textTheme.displayXs.medium.copyWith(color: Colors.white, letterSpacing: -0.4, height: 1.25);
    final body = prego.textTheme.textMd.regular.copyWith(color: Colors.white.withValues(alpha: 0.6));
    final c = _T.connected + 0.25;
    final dotPulse = reduced ? 1.0 : 0.45 + 0.55 * (0.5 + 0.5 * math.sin(t * 2 * math.pi / 1.6));
    return Padding(
      padding: EdgeInsets.fromLTRB(28, size.height * 0.30 + 60, 28, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _r(
            s + 0.2,
            _xfade(
              t: t,
              at: c,
              a: Text("CONNECT YOUR COMPUTER", style: _label(context)),
              b: Text("CONNECTED", style: _label(context).copyWith(color: const Color(0xFF7FE3B0))),
            ),
          ),
          const SizedBox(height: 12),
          _r(
            s + 0.32,
            _xfade(
              t: t,
              at: c,
              a: Text("Now, open Sesori on your computer.", style: head),
              b: Text("${_persona.computer} is connected.", style: head),
            ),
          ),
          const SizedBox(height: 10),
          _r(
            s + 0.44,
            _xfade(
              t: t,
              at: c + 0.12,
              a: Text("Sign in there with this same account. I'll find it on my own, no codes needed.", style: body),
              b: Text("Sesori can now run agents on this computer. One more choice and we're in.", style: body),
            ),
          ),
          const SizedBox(height: 22),
          _r(
            s + 0.6,
            ClipRect(
              child: Align(
                alignment: Alignment.topLeft,
                heightFactor: 1 - prog(t, c + 0.2, 0.6, curve: ProtoMotion.standard),
                child: Opacity(
                  opacity: 1 - prog(t, c, 0.4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.symmetric(horizontal: BorderSide(color: Colors.white.withValues(alpha: 0.12))),
                    ),
                    child: Row(
                      children: [
                        Icon(TablerRegular.device_laptop, size: 20, color: Colors.white.withValues(alpha: 0.8)),
                        const SizedBox(width: 12),
                        Text("sesori.com/download", style: prego.textTheme.textMd.medium.copyWith(color: Colors.white)),
                        const Spacer(),
                        Icon(TablerRegular.copy, size: 18, color: Colors.white.withValues(alpha: 0.5)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _r(
            s + 0.75,
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: t < c ? const Color(0xFF8DA2FF).withValues(alpha: dotPulse) : const Color(0xFF7FE3B0),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  t < c ? "Listening for your computer" : "${_persona.computer} · macOS · just now",
                  style: prego.textTheme.textSm.medium.copyWith(color: Colors.white.withValues(alpha: 0.6)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _picker(BuildContext context) {
    final prego = context.prego;
    final s = _T.picker + 0.2;
    final gone = prog(t, _T.preparing, 0.45, curve: ProtoMotion.exit);
    final head = prego.textTheme.displayXs.medium.copyWith(color: Colors.white, letterSpacing: -0.4, height: 1.25);
    final rows = [
      ("claude", "Ready · signed in"),
      ("codex", "Ready · signed in"),
    ];
    return Stack(
      children: [
        Opacity(
          opacity: 1 - gone,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 84, 28, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _r(s + 0.2, Text("MEET SESORI", style: _label(context))),
                const SizedBox(height: 12),
                _r(s + 0.3, Text("Pick the AI Sesori thinks with.", style: head)),
                const SizedBox(height: 8),
                _r(
                  s + 0.42,
                  Text(
                    "Sesori runs your agents and keeps you posted. These are ready on ${_persona.computer}.",
                    style: prego.textTheme.textMd.regular.copyWith(color: Colors.white.withValues(alpha: 0.6)),
                  ),
                ),
                const SizedBox(height: 22),
                for (final (i, (id, status)) in rows.indexed)
                  _r(s + 0.6 + i * 0.1, _pickerRow(context, id: id, status: status, chosen: i == 0)),
                _r(
                  s + 0.8,
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.10))),
                    ),
                    child: Row(
                      children: [
                        Text(
                          "6 more you can add",
                          style: prego.textTheme.textMd.regular.copyWith(color: Colors.white.withValues(alpha: 0.5)),
                        ),
                        const Spacer(),
                        Icon(TablerRegular.chevron_right, size: 18, color: Colors.white.withValues(alpha: 0.4)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _r(
                  s + 0.9,
                  Text(
                    "You can change this any time in Settings.",
                    style: prego.textTheme.textSm.regular.copyWith(color: Colors.white.withValues(alpha: 0.38)),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Getting ready, under the orb's filling ring.
        Positioned(
          left: 28,
          right: 28,
          top: size.height * 0.38 + 70,
          child: Opacity(
            opacity: window(t, _T.preparing + 0.35, _T.message + 0.1, fadeIn: 0.5, fadeOut: 0.4),
            child: Column(
              children: [
                Text(
                  "Getting Sesori ready",
                  style: prego.textTheme.textLg.medium.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  "Thinking with Claude Code on ${_persona.computer}",
                  style: prego.textTheme.textSm.regular.copyWith(color: Colors.white.withValues(alpha: 0.5)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _pickerRow(BuildContext context, {required String id, required String status, required bool chosen}) {
    final prego = context.prego;
    final picked = chosen ? prog(t, _T.pickTap, 0.3) : 0.0;
    return Transform.scale(
      scale: chosen ? _press(t, _T.pickTap) : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06 * picked),
          borderRadius: BorderRadius.circular(12),
          border: Border(
            bottom: BorderSide(color: Colors.white.withValues(alpha: 0.10 * (1 - picked))),
          ),
        ),
        child: Row(
          children: [
            PregoBrandLogo(pluginId: id, size: 26, color: null),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  PregoBrandLogo.displayNameFor(id),
                  style: prego.textTheme.textMd.medium.copyWith(color: Colors.white),
                ),
                Text(
                  status,
                  style: prego.textTheme.textSm.regular.copyWith(color: const Color(0xFF7FE3B0).withValues(alpha: 0.8)),
                ),
              ],
            ),
            const Spacer(),
            _xfade(
              t: t,
              at: chosen ? _T.pickTap + 0.15 : 999,
              length: 0.3,
              a: Text("Use", style: prego.textTheme.textMd.medium.copyWith(color: Colors.white)),
              b: const Icon(Icons.check_rounded, size: 20, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _message(BuildContext context) {
    final prego = context.prego;
    final greeting = reduced ? _persona.greeting : streamed(text: _persona.greeting, t: t, start: _T.speak);
    final words = _persona.greeting.split(" ").length;
    final factsAt = _T.speak + words / 13 + 0.3;
    final cardAt = factsAt + _persona.facts.length * 0.22 + 0.5;
    final collapse = prog(t, _T.scanTap + 0.25, 0.6, curve: ProtoMotion.standard);
    final pillIn = prog(t, _T.scanTap + 0.6, 0.5);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 60,
            child: Row(
              children: [
                const SizedBox(width: 36),
                Opacity(
                  opacity: prog(t, _T.message + 0.5, 0.5),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: "Sesori",
                          style: prego.textTheme.textMd.medium.copyWith(color: Colors.white),
                        ),
                        TextSpan(
                          text: "  ·  ${_persona.computer}",
                          style: prego.textTheme.textMd.regular.copyWith(color: Colors.white.withValues(alpha: 0.42)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.08 * prog(t, _T.message + 0.5, 0.6))),
          // The scan, once accepted, lives here as a quiet progress line.
          ClipRect(
            child: Align(
              alignment: Alignment.topLeft,
              heightFactor: pillIn,
              child: Opacity(
                opacity: pillIn,
                child: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: _haloScanLine(context),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            greeting,
            style: prego.textTheme.textLg.regular.copyWith(color: Colors.white.withValues(alpha: 0.92), height: 1.5),
          ),
          const SizedBox(height: 18),
          _r(factsAt - 0.15, Text("HERE'S WHAT I FOUND", style: _label(context))),
          const SizedBox(height: 8),
          for (final (i, fact) in _persona.facts.indexed)
            _r(
              factsAt + i * 0.22,
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(
                      fact.icon,
                      size: 18,
                      color: fact.tone == ProtoTone.warn
                          ? const Color(0xFFF5B454)
                          : Colors.white.withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        fact.text,
                        style: prego.textTheme.textMd.regular.copyWith(color: Colors.white.withValues(alpha: 0.86)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: 1 - collapse,
              child: Opacity(
                opacity: 1 - collapse,
                child: _r(cardAt, _haloScanCard(context), dy: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _haloScanCard(BuildContext context) {
    final prego = context.prego;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.13)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_persona.scanTitle, style: prego.textTheme.textLg.medium.copyWith(color: Colors.white)),
          const SizedBox(height: 6),
          Text(
            _persona.scanBody,
            style: prego.textTheme.textSm.regular.copyWith(color: Colors.white.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Transform.scale(
                  scale: _press(t, _T.scanTap),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                    child: Text(
                      scanYes,
                      style: prego.textTheme.textSm.medium.copyWith(color: const Color(0xFF111111)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Text(scanNo, style: prego.textTheme.textSm.medium.copyWith(color: Colors.white.withValues(alpha: 0.7))),
              const SizedBox(width: 6),
            ],
          ),
        ],
      ),
    );
  }

  Widget _haloScanLine(BuildContext context) {
    final prego = context.prego;
    final read = (4 + (t - _T.scanTap) * 2.2).clamp(0, _persona.scanTotal).floor();
    return Row(
      children: [
        SizedBox.square(
          dimension: 14,
          child: CircularProgressIndicator(
            value: read / _persona.scanTotal,
            strokeWidth: 1.6,
            color: Colors.white.withValues(alpha: 0.85),
            backgroundColor: Colors.white.withValues(alpha: 0.12),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          "Learning from past sessions · $read of ${_persona.scanTotal}",
          style: prego.textTheme.textSm.medium.copyWith(color: Colors.white.withValues(alpha: 0.62)),
        ),
      ],
    );
  }
}

// ================================================================ Bloom screens

/// Bloom: alive and playful. Centred layout, glass pills, gradient accents,
/// springy entrances with a little overshoot, and an orb that hops, squashes
/// and throws sparks.
class _BloomScreens extends StatelessWidget {
  const _BloomScreens({required this.t, required this.reduced, required this.size});
  final double t;
  final bool reduced;
  final Size size;

  static const _gradient = LinearGradient(
    colors: [Color(0xFF9B5CFF), Color(0xFF5B6CFF), Color(0xFF18C8B8)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _layer(0, _T.signIn - 0.2, _splash(context)),
        _layer(_T.signIn, _T.connect, _signIn(context)),
        _layer(_T.connect + 0.3, _T.picker, _connect(context)),
        _layer(_T.picker + 0.2, _T.message, _picker(context)),
        _layer(_T.message + 0.2, _T.end + 1, _message(context)),
      ],
    );
  }

  Widget _layer(double start, double end, Widget child) {
    if (t < start - 0.01 || t > end + 0.01) return const SizedBox.shrink();
    final out = prog(t, end - 0.35, 0.35, curve: ProtoMotion.exit);
    return Positioned.fill(
      child: Opacity(
        opacity: 1 - out,
        child: Transform.scale(scale: reduced ? 1 : 1 - 0.04 * out, child: child),
      ),
    );
  }

  Widget _pop(double start, Widget child, {double dy = 14}) => reduced
      ? Opacity(opacity: prog(t, start, 0.25), child: child)
      : rise(t: t, start: start, child: child, dy: dy, bouncy: true);

  Widget _gradText(String text, TextStyle style) => ShaderMask(
    shaderCallback: (r) => _gradient.createShader(r),
    child: Text(text, style: style.copyWith(color: Colors.white)),
  );

  Widget _splash(BuildContext context) {
    final prego = context.prego;
    const word = "Sesori";
    final style = prego.textTheme.displayLg.bold.copyWith(color: Colors.white, letterSpacing: -1.5);
    return Column(
      children: [
        SizedBox(height: size.height * 0.38 + 96),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < word.length; i++) _pop(0.75 + i * 0.07, Text(word[i], style: style), dy: 22),
          ],
        ),
        const SizedBox(height: 8),
        _pop(
          1.4,
          Text(
            "Your agents, one conversation.",
            style: prego.textTheme.textMd.medium.copyWith(color: Colors.white.withValues(alpha: 0.7)),
          ),
        ),
      ],
    );
  }

  Widget _signIn(BuildContext context) {
    final prego = context.prego;
    final s = _T.signIn;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 170, 24, 18),
      child: Column(
        children: [
          _pop(s + 0.35, Text("Hey there!", style: prego.textTheme.textMd.medium.copyWith(color: Colors.white70))),
          const SizedBox(height: 6),
          _pop(
            s + 0.45,
            Column(
              children: [
                Text(
                  "Your AI helpers,",
                  style: prego.textTheme.displayXs.bold.copyWith(color: Colors.white, letterSpacing: -0.4),
                ),
                _gradText("all in one chat.", prego.textTheme.displayXs.bold.copyWith(letterSpacing: -0.4)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _pop(
            s + 0.6,
            Text(
              "Sesori runs AI agents on your computer and pings you only when it needs you. "
              "You'll connect your computer next.",
              textAlign: TextAlign.center,
              style: prego.textTheme.textMd.regular.copyWith(color: Colors.white.withValues(alpha: 0.66)),
            ),
          ),
          const Spacer(),
          _pop(
            s + 0.85,
            Transform.scale(
              scale: _press(t, _T.press) * (t > _T.press ? 1 - 0.02 * pulse(t, _T.press + 0.3) : 1),
              child: _pill(
                context,
                primary: true,
                icon: const Icon(Icons.apple, size: 20, color: Colors.white),
                label: "Continue with Apple",
                busy: t > _T.press + 0.25,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _pop(s + 0.95, _pill(context, icon: _googleG(15), label: "Continue with Google", light: true)),
          const SizedBox(height: 10),
          _pop(
            s + 1.05,
            _pill(
              context,
              icon: const Icon(TablerRegular.brand_github, size: 19, color: Colors.white),
              label: "Continue with GitHub",
            ),
          ),
          const SizedBox(height: 14),
          _pop(
            s + 1.2,
            Text(
              "Use email instead",
              style: prego.textTheme.textSm.medium.copyWith(color: Colors.white.withValues(alpha: 0.6)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(
    BuildContext context, {
    required Widget icon,
    required String label,
    bool primary = false,
    bool light = false,
    bool busy = false,
  }) {
    final prego = context.prego;
    return Container(
      height: 52,
      decoration: BoxDecoration(
        gradient: primary ? _gradient : null,
        color: primary ? null : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(99),
        border: primary ? null : Border.all(color: Colors.white.withValues(alpha: 0.16)),
        boxShadow: primary
            ? [
                BoxShadow(
                  color: const Color(0xFF7B5CFF).withValues(alpha: 0.45),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (busy)
            const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          else if (light)
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: icon,
            )
          else
            icon,
          const SizedBox(width: 10),
          Text(label, style: prego.textTheme.textMd.bold.copyWith(color: Colors.white)),
        ],
      ),
    );
  }

  Widget _connect(BuildContext context) {
    final prego = context.prego;
    final s = _T.connect + 0.3;
    final c = _T.connected + 0.1;
    final arrived = t >= c;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, size.height * 0.32 + 104, 24, 18),
      child: Column(
        children: [
          if (!arrived) ...[
            _pop(
              s + 0.25,
              Text(
                "Open Sesori on your computer",
                textAlign: TextAlign.center,
                style: prego.textTheme.textXl.bold.copyWith(color: Colors.white),
              ),
            ),
            const SizedBox(height: 8),
            _pop(
              s + 0.35,
              Text(
                "Sign in there with this account. I'll spot it by myself, no codes needed!",
                textAlign: TextAlign.center,
                style: prego.textTheme.textMd.regular.copyWith(color: Colors.white.withValues(alpha: 0.66)),
              ),
            ),
            const SizedBox(height: 20),
            _pop(
              s + 0.5,
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(TablerRegular.device_laptop, size: 18, color: Colors.white),
                    const SizedBox(width: 8),
                    Text("sesori.com/download", style: prego.textTheme.textMd.bold.copyWith(color: Colors.white)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _pop(
              s + 0.65,
              Text(
                "Looking for your computer…",
                style: prego.textTheme.textSm.medium.copyWith(color: Colors.white.withValues(alpha: 0.5)),
              ),
            ),
          ] else ...[
            _pop(c, _gradText("Found ${_persona.computer}!", prego.textTheme.displayXs.bold), dy: 20),
            const SizedBox(height: 8),
            _pop(
              c + 0.12,
              Text(
                "Sesori can now run agents on it. One more pick and we're in.",
                textAlign: TextAlign.center,
                style: prego.textTheme.textMd.regular.copyWith(color: Colors.white.withValues(alpha: 0.66)),
              ),
            ),
            const SizedBox(height: 18),
            _pop(
              c + 0.25,
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF3BF0D8).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: const Color(0xFF3BF0D8).withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(TablerRegular.device_laptop, size: 18, color: Color(0xFF3BF0D8)),
                    const SizedBox(width: 8),
                    Text(
                      "${_persona.computer} · ready",
                      style: prego.textTheme.textSm.bold.copyWith(color: const Color(0xFFB8FFF4)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _picker(BuildContext context) {
    final prego = context.prego;
    final s = _T.picker + 0.2;
    final gone = prog(t, _T.preparing, 0.4, curve: ProtoMotion.exit);
    return Stack(
      children: [
        Opacity(
          opacity: 1 - gone,
          child: Transform.scale(
            scale: reduced ? 1 : 1 - 0.05 * gone,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 112, 22, 18),
              child: Column(
                children: [
                  _pop(
                    s + 0.2,
                    Text("Meet Sesori", style: prego.textTheme.displayXs.bold.copyWith(color: Colors.white)),
                  ),
                  const SizedBox(height: 6),
                  _pop(
                    s + 0.3,
                    Text(
                      "I run your agents and keep you posted.\nWhich AI should I think with?",
                      textAlign: TextAlign.center,
                      style: prego.textTheme.textMd.regular.copyWith(color: Colors.white.withValues(alpha: 0.66)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _pop(s + 0.5, _harnessCard(context, id: "claude", chosen: true)),
                  const SizedBox(height: 10),
                  _pop(s + 0.6, _harnessCard(context, id: "codex", chosen: false)),
                  const SizedBox(height: 14),
                  _pop(
                    s + 0.75,
                    Text(
                      "+ 6 more you can add",
                      style: prego.textTheme.textSm.bold.copyWith(color: Colors.white.withValues(alpha: 0.5)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          top: size.height * 0.40 + 92,
          child: Opacity(
            opacity: window(t, _T.preparing + 0.3, _T.message + 0.1, fadeIn: 0.4, fadeOut: 0.35),
            child: Column(
              children: [
                Text("Waking Sesori up…", style: prego.textTheme.textXl.bold.copyWith(color: Colors.white)),
                const SizedBox(height: 4),
                Text(
                  "Thinking with Claude Code",
                  style: prego.textTheme.textSm.medium.copyWith(color: Colors.white.withValues(alpha: 0.55)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _harnessCard(BuildContext context, {required String id, required bool chosen}) {
    final prego = context.prego;
    final picked = chosen ? prog(t, _T.pickTap, 0.35) : 0.0;
    final squish = chosen && !reduced ? spring(t, _T.pickTap, 0.7) : 1.0;
    final scale = chosen && t > _T.pickTap ? 0.96 + 0.04 * squish : 1.0;
    return Transform.scale(
      scale: scale,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Color.lerp(Colors.white.withValues(alpha: 0.07), _claudeTint.withValues(alpha: 0.18), picked),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color:
                Color.lerp(Colors.white.withValues(alpha: 0.14), _claudeTint.withValues(alpha: 0.8), picked) ??
                Colors.white,
            width: 1 + picked,
          ),
          boxShadow: picked > 0
              ? [BoxShadow(color: _claudeTint.withValues(alpha: 0.35 * picked), blurRadius: 22)]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: PregoBrandLogo(pluginId: id, size: 22, color: null),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    PregoBrandLogo.displayNameFor(id),
                    style: prego.textTheme.textMd.bold.copyWith(color: Colors.white),
                  ),
                  Text(
                    "Ready to go",
                    style: prego.textTheme.textSm.medium.copyWith(color: const Color(0xFF3BF0D8)),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                gradient: picked > 0.5 ? null : _gradient,
                color: picked > 0.5 ? Colors.white : null,
                borderRadius: BorderRadius.circular(99),
              ),
              child: picked > 0.5
                  ? Icon(Icons.check_rounded, size: 18, color: _claudeTint)
                  : Text("Use", style: prego.textTheme.textSm.bold.copyWith(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _message(BuildContext context) {
    final prego = context.prego;
    final greeting = reduced ? _persona.greeting : streamed(text: _persona.greeting, t: t, start: _T.speak);
    final words = _persona.greeting.split(" ").length;
    final factsAt = _T.speak + words / 13 + 0.25;
    final cardAt = factsAt + _persona.facts.length * 0.16 + 0.5;
    final collapse = prog(t, _T.scanTap + 0.25, 0.55, curve: ProtoMotion.standard);
    final pillIn = reduced ? prog(t, _T.scanTap + 0.6, 0.25) : spring(t, _T.scanTap + 0.6, 0.8);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 92,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Opacity(
                opacity: prog(t, _T.message + 0.6, 0.4),
                child: Text("Sesori", style: prego.textTheme.textMd.bold.copyWith(color: Colors.white)),
              ),
            ),
          ),
          if (t > _T.scanTap + 0.6)
            Center(
              child: Transform.scale(
                scale: pillIn.clamp(0.0, 1.2),
                child: Padding(padding: const EdgeInsets.only(top: 10), child: _bloomScanPill(context)),
              ),
            ),
          const SizedBox(height: 14),
          if (greeting.isNotEmpty)
            _pop(
              _T.speak - 0.1,
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.09),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(6),
                    topRight: Radius.circular(22),
                    bottomLeft: Radius.circular(22),
                    bottomRight: Radius.circular(22),
                  ),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                ),
                child: Text(
                  greeting,
                  style: prego.textTheme.textMd.medium.copyWith(color: Colors.white, height: 1.45),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, fact) in _persona.facts.indexed)
                _pop(
                  factsAt + i * 0.16,
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: fact.tone == ProtoTone.warn
                          ? const Color(0xFFFFB454).withValues(alpha: 0.14)
                          : Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: fact.tone == ProtoTone.warn
                            ? const Color(0xFFFFB454).withValues(alpha: 0.5)
                            : Colors.white.withValues(alpha: 0.13),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          fact.icon,
                          size: 15,
                          color: fact.tone == ProtoTone.warn ? const Color(0xFFFFC77A) : Colors.white70,
                        ),
                        const SizedBox(width: 6),
                        Text(fact.text, style: prego.textTheme.textXs.bold.copyWith(color: Colors.white)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: 1 - collapse,
              child: Opacity(
                opacity: 1 - collapse,
                child: Transform.scale(scale: 1 - 0.1 * collapse, child: _pop(cardAt, _bloomScanCard(context), dy: 24)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bloomScanCard(BuildContext context) {
    final prego = context.prego;
    return Container(
      padding: const EdgeInsets.all(1.4),
      decoration: BoxDecoration(gradient: _gradient, borderRadius: BorderRadius.circular(24)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(color: const Color(0xFF160E2A), borderRadius: BorderRadius.circular(23)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(TablerRegular.history, size: 18, color: Color(0xFFB88CFF)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_persona.scanTitle, style: prego.textTheme.textMd.bold.copyWith(color: Colors.white)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _persona.scanBody,
              style: prego.textTheme.textSm.regular.copyWith(color: Colors.white.withValues(alpha: 0.66)),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Transform.scale(
                    scale: _press(t, _T.scanTap),
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(gradient: _gradient, borderRadius: BorderRadius.circular(99)),
                      child: Text(scanYes, style: prego.textTheme.textSm.bold.copyWith(color: Colors.white)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(scanNo, style: prego.textTheme.textSm.bold.copyWith(color: Colors.white)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _bloomScanPill(BuildContext context) {
    final prego = context.prego;
    final read = (4 + (t - _T.scanTap) * 2.2).clamp(0, _persona.scanTotal).floor();
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
      decoration: BoxDecoration(
        color: const Color(0xFF9B5CFF).withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: const Color(0xFFB88CFF).withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 14,
            child: CircularProgressIndicator(
              value: read / _persona.scanTotal,
              strokeWidth: 2,
              color: const Color(0xFF3BF0D8),
              backgroundColor: Colors.white.withValues(alpha: 0.15),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            "Learning in the background · $read/${_persona.scanTotal}",
            style: prego.textTheme.textXs.bold.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
