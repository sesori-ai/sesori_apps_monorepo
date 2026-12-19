// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Round 3: Sesori's presence, drawn by shaders/presence.frag, plus the Halo
// background field (shaders/halo_field.frag). Shared by the presence lab and
// the Halo v3 flow.
import "dart:ui" as ui;

import "package:material_ui/material_ui.dart";

/// The three round-3 directions that replace round 2's glossy pearl.
enum PresenceStyle {
  lumen("Lumen", "Soft volumetric light"),
  ring("Halo ring", "A ring of flowing light"),
  waves("Waves", "The Sesori mark, alive");

  const PresenceStyle(this.title, this.subtitle);
  final String title;
  final String subtitle;

  static PresenceStyle parse(String name) =>
      PresenceStyle.values.firstWhere((s) => s.name == name, orElse: () => PresenceStyle.ring);
}

/// Everything the presence reacts to, as plain numbers so a timeline can
/// drive it frame by frame.
class PresenceSignals {
  const PresenceSignals({
    this.ignite = 1,
    this.listen = 0,
    this.arrive = 0,
    this.flash = 0,
    this.progress = 0,
    this.progressOn = 0,
    this.voice = 0,
    this.ripple = -1,
    this.tint = const Color(0xFFD97757),
    this.tintAmt = 0,
    this.calm = 0,
  });

  final double ignite;
  final double listen;
  final double arrive;
  final double flash;
  final double progress;
  final double progressOn;
  final double voice;

  /// Seconds since the last ripple started, or negative for none.
  final double ripple;
  final Color tint;
  final double tintAmt;

  /// 0 for round 4's speaking motion, 1 for the smoother proposal.
  final double calm;
}

/// Loads both shaders once.
class ProtoShaders {
  const ProtoShaders({required this.presence, required this.field});
  final ui.FragmentProgram presence;
  final ui.FragmentProgram field;

  static Future<ProtoShaders> load() async => ProtoShaders(
    presence: await ui.FragmentProgram.fromAsset("shaders/presence.frag"),
    field: await ui.FragmentProgram.fromAsset("shaders/halo_field.frag"),
  );
}

/// Sesori's presence at [diameter], centred in a 4 x [diameter] square so its
/// glow and ripples have room.
class Presence extends StatelessWidget {
  const Presence({
    super.key,
    required this.shader,
    required this.style,
    required this.light,
    required this.t,
    required this.diameter,
    required this.signals,
  });

  final ui.FragmentShader shader;
  final PresenceStyle style;
  final bool light;
  final double t;
  final double diameter;
  final PresenceSignals signals;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return SizedBox.square(
      dimension: diameter * 4,
      child: CustomPaint(
        painter: _PresencePainter(
          shader: shader,
          style: style,
          light: light,
          t: t,
          px: 1 / (diameter / 2 * dpr),
          s: signals,
        ),
      ),
    );
  }
}

class _PresencePainter extends CustomPainter {
  _PresencePainter({
    required this.shader,
    required this.style,
    required this.light,
    required this.t,
    required this.px,
    required this.s,
  });

  final ui.FragmentShader shader;
  final PresenceStyle style;
  final bool light;
  final double t;
  final double px;
  final PresenceSignals s;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    var i = 0;
    void f(double v) => shader.setFloat(i++, v);
    f(size.width);
    f(size.height);
    f(t);
    f(style.index.toDouble());
    f(light ? 1 : 0);
    f(px);
    f(s.ignite);
    f(s.listen);
    f(s.arrive);
    f(s.flash);
    f(s.progress);
    f(s.progressOn);
    f(s.voice);
    f(s.ripple);
    f(s.tint.r);
    f(s.tint.g);
    f(s.tint.b);
    f(s.tintAmt);
    f(s.calm);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = shader
        // Light adds onto a dark field; on paper it is pigment laid over.
        ..blendMode = light ? BlendMode.srcOver : BlendMode.plus,
    );
  }

  @override
  bool shouldRepaint(_PresencePainter old) => true;
}

/// Halo's background, in dark or light mode.
class HaloField extends StatelessWidget {
  const HaloField({
    super.key,
    required this.shader,
    required this.light,
    required this.t,
    this.flare = 0,
    this.orb = Offset.zero,
    this.orbGlow = 0,
    this.settle = 0,
    this.tint = const Color(0x00000000),
    this.tintAmt = 0,
  });

  final ui.FragmentShader shader;
  final bool light;
  final double t;
  final double flare;
  final Offset orb;
  final double orbGlow;
  final double settle;
  final Color tint;
  final double tintAmt;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _FieldPainter(this), size: Size.infinite);
}

class _FieldPainter extends CustomPainter {
  _FieldPainter(this.w);
  final HaloField w;

  @override
  void paint(Canvas canvas, Size size) {
    var i = 0;
    void f(double v) => w.shader.setFloat(i++, v);
    f(size.width);
    f(size.height);
    f(w.t);
    f(w.flare);
    f(w.light ? 1 : 0);
    f(w.orb.dx);
    f(w.orb.dy);
    f(w.orbGlow);
    f(w.settle);
    f(w.tint.r * w.tintAmt);
    f(w.tint.g * w.tintAmt);
    f(w.tint.b * w.tintAmt);
    canvas.drawRect(Offset.zero & size, Paint()..shader = w.shader);
  }

  @override
  bool shouldRepaint(_FieldPainter old) => true;
}
