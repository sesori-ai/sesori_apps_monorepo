// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// A self-playing storyboard of Sesori's first start in three visual
// directions, for screen recordings on a headless iOS simulator:
//
//   flutter run -t lib/proto_first_run/first_run_proto_main.dart \
//     --dart-define=PROTO_DIRECTION=calm|aurora|terminal
//
// Every value on screen is fixture data. The timeline is a pure function of
// elapsed time, so a recording shows exactly the same motion every run.
import "dart:math" as math;
import "dart:ui" as ui;

import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/module_prego.dart";

const _direction = String.fromEnvironment("PROTO_DIRECTION", defaultValue: "calm");

/// Storyboard beats, in seconds.
abstract final class _Beat {
  static const splashEnd = 2.8;
  static const connectedAt = 6.6;
  static const discoverAt = 8.6;
  static const messageAt = 11.0;
  static const loopAt = 20.0;
}

const _harnesses = ["claude", "codex", "opencode"];
const _projects = ["acme-web", "billing-api", "mobile-app"];
const _opening =
    "Hi, I'm Sesori. I found 3 projects and 41 recent sessions on Studio Mac. "
    "billing-api has a red CI run since yesterday. Want me to put an agent on it?";
const _chips = ["Fix billing-api CI", "Brief me on acme-web", "Show me around"];

void main() {
  runApp(const _ProtoApp());
}

class const _ProtoApp() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final brightness = _direction == "calm" ? Brightness.light : Brightness.dark;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildPregoThemeData(brightness: brightness),
      home: const _Clock(),
    );
  }
}

/// Rebuilds every frame with the storyboard time.
class const _Clock() extends StatefulWidget {
  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState() extends State<_Clock> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _t = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      setState(() => _t = (elapsed.inMilliseconds / 1000) % _Beat.loopAt);
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return switch (_direction) {
      "aurora" => _AuroraDirection(t: _t),
      "terminal" => _TerminalDirection(t: _t),
      _ => _CalmDirection(t: _t),
    };
  }
}

// ---------------------------------------------------------------- helpers

/// 0..1 progress of [t] through [start, start + length], eased.
double _p(double t, double start, double length, {Curve curve = Curves.easeOutCubic}) =>
    curve.transform(((t - start) / length).clamp(0.0, 1.0));

/// Fades and lifts [child] in at [start].
Widget _rise({required double t, required double start, required Widget child, double dy = 14, double length = 0.5}) {
  final p = _p(t, start, length);
  return Opacity(
    opacity: p,
    child: Transform.translate(offset: Offset(0, dy * (1 - p)), child: child),
  );
}

/// The opening message revealed word by word from [start].
String _streamed({required double t, required double start, double wordsPerSecond = 14}) {
  final words = _opening.split(" ");
  final shown = ((t - start) * wordsPerSecond).floor().clamp(0, words.length);
  return words.take(shown).join(" ");
}

// ================================================================ A: calm glass

/// Direction A: light, quiet, Apple-like. The existing aurora art, softened
/// behind frosted glass; one shared surface that changes content instead of
/// screens that replace each other.
class const _CalmDirection({required final double t}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final splashOut = _p(t, _Beat.splashEnd - 0.4, 0.8);
    final blur = 28 * splashOut;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Transform.scale(
              scale: 1.08 - 0.08 * _p(t, 0, 3),
              child: const SesoriBackgroundWidget(),
            ),
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: ColoredBox(color: Colors.white.withValues(alpha: 0.35 * splashOut)),
            ),
          ),
          // Splash: the mark settles, then lifts to the top as a small header.
          Builder(
            builder: (context) {
              final lift = _p(t, _Beat.splashEnd - 0.3, 0.9, curve: Curves.easeInOutCubic);
              final scale = ui.lerpDouble(0.9 + 0.1 * _p(t, 0.1, 0.9, curve: Curves.easeOutBack), 0.42, lift) ?? 1;
              final size = MediaQuery.sizeOf(context);
              final top = ui.lerpDouble(size.height * 0.30, 40, lift) ?? 0;
              return Positioned(
                top: top,
                left: 0,
                right: 0,
                child: Opacity(
                  opacity: _p(t, 0, 0.6),
                  child: Center(
                    child: Transform.scale(scale: scale, child: const SesoriLogo(squareSize: 110)),
                  ),
                ),
              );
            },
          ),
          Positioned(
            left: 0,
            right: 0,
            top: MediaQuery.sizeOf(context).height * 0.30 + 170,
            child: Opacity(
              opacity: _p(t, 0.5, 0.6) * (1 - _p(t, _Beat.splashEnd - 0.5, 0.4)),
              child: Column(
                children: [
                  Text("Sesori", style: prego.textTheme.displayMd.bold),
                  const SizedBox(height: 6),
                  Text(
                    "Your agents, one conversation.",
                    style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          if (t > _Beat.splashEnd - 0.2)
            Positioned.fill(
              top: 150,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _rise(t: t, start: _Beat.splashEnd - 0.2, dy: 30, length: 0.7, child: _calmCard(context)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _calmCard(BuildContext context) {
    final prego = context.prego;
    final connected = _p(t, _Beat.connectedAt, 0.6);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeInOutCubic,
              alignment: Alignment.topCenter,
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
                ),
                child: t < _Beat.discoverAt ? _calmPairing(context, connected) : _calmChat(context),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (t > _Beat.messageAt + 5.2)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, chip) in _chips.indexed)
                _rise(
                  t: t,
                  start: _Beat.messageAt + 5.2 + i * 0.12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(chip, style: prego.textTheme.textSm.medium),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _calmPairing(BuildContext context, double connected) {
    final prego = context.prego;
    final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi / 1.6);
    return Column(
      key: const ValueKey("pairing"),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 44,
              height: 44,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color.lerp(
                        prego.colors.bgSecondary,
                        prego.colors.bgSuccessSolid,
                        connected,
                      ),
                    ),
                  ),
                  if (connected < 1)
                    Container(
                      width: 44 + 10 * pulse,
                      height: 44 + 10 * pulse,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: prego.colors.borderBrand.withValues(alpha: 0.5 * (1 - pulse))),
                      ),
                    ),
                  Transform.scale(
                    scale: 0.6 + 0.4 * _p(t, _Beat.connectedAt, 0.5, curve: Curves.easeOutBack),
                    child: Icon(
                      connected > 0.5 ? Icons.check_rounded : Icons.laptop_mac_rounded,
                      color: connected > 0.5 ? Colors.white : prego.colors.textSecondary,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  connected > 0.5 ? "Studio Mac is connected" : "Connect your computer",
                  key: ValueKey(connected > 0.5),
                  style: prego.textTheme.textLg.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          "Sesori lives on your computer and talks to your coding agents there. "
          "Install it once, sign in with this account, and this screen moves on by itself.",
          style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
        ),
        const SizedBox(height: 16),
        _step(context, n: 1, label: "Get Sesori Desktop", done: _p(t, 3.6, 0.3) > 0.5),
        _step(context, n: 2, label: "Sign in with the same account", done: _p(t, 5.0, 0.3) > 0.5),
        _step(context, n: 3, label: "Waiting for Studio Mac", done: connected > 0.5),
      ],
    );
  }

  Widget _step(BuildContext context, {required int n, required String label, required bool done}) {
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? prego.colors.bgSuccessSolid : Colors.transparent,
              border: Border.all(color: done ? prego.colors.bgSuccessSolid : prego.colors.borderPrimary, width: 1.5),
            ),
            child: done
                ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                : Center(child: Text("$n", style: prego.textTheme.textXs.medium)),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: prego.textTheme.textMd.regular.copyWith(
              color: done ? prego.colors.textSecondary : prego.colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _calmChat(BuildContext context) {
    final prego = context.prego;
    final message = _streamed(t: t, start: _Beat.messageAt);
    return Column(
      key: const ValueKey("chat"),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const SesoriLogo(squareSize: 26),
            const SizedBox(width: 10),
            Text("Sesori", style: prego.textTheme.textMd.bold),
            const Spacer(),
            for (final (i, id) in _harnesses.indexed)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: _rise(
                  t: t,
                  start: _Beat.discoverAt + 0.2 + i * 0.15,
                  child: PregoBrandLogo(pluginId: id, size: 20, color: null),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (t < _Beat.messageAt)
          _rise(
            t: t,
            start: _Beat.discoverAt + 0.3,
            child: Row(
              children: [
                const PregoAiLoader(size: 18),
                const SizedBox(width: 10),
                Text(
                  "Looking around Studio Mac…",
                  style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
                ),
              ],
            ),
          )
        else
          Text(message, style: prego.textTheme.textMd.regular.copyWith(height: 1.45)),
      ],
    );
  }
}

// ================================================================ B: living aurora

/// Direction B: dark, alive. A slow aurora field and one glowing orb that is
/// Sesori's presence: it breathes while waiting, flares on connection and
/// speaks the first message.
class const _AuroraDirection({required final double t}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final size = MediaQuery.sizeOf(context);
    final flare = _Beat.connectedAt < t ? math.exp(-(t - _Beat.connectedAt) * 2.2) : 0.0;
    final orbTravel = _p(t, _Beat.discoverAt - 0.4, 1.1, curve: Curves.easeInOutCubic);
    final orbSize = ui.lerpDouble(150, 54, orbTravel) ?? 150;
    final orbCenter = Offset(
      size.width / 2,
      ui.lerpDouble(size.height * 0.36, 120, orbTravel) ?? 0,
    );
    return Scaffold(
      backgroundColor: const Color(0xFF07080C),
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _AuroraPainter(t: t, flare: flare),
            ),
          ),
          Positioned(
            left: orbCenter.dx - orbSize,
            top: orbCenter.dy - orbSize,
            child: SizedBox(
              width: orbSize * 2,
              height: orbSize * 2,
              child: CustomPaint(
                painter: _OrbPainter(t: t, flare: flare, size: orbSize),
              ),
            ),
          ),
          // Splash wordmark.
          Positioned(
            left: 0,
            right: 0,
            top: size.height * 0.36 + 170,
            child: Opacity(
              opacity: _p(t, 0.6, 0.8) * (1 - _p(t, _Beat.splashEnd - 0.3, 0.4)),
              child: Column(
                children: [
                  Text("Sesori", style: prego.textTheme.displayLg.bold.copyWith(color: Colors.white)),
                  const SizedBox(height: 8),
                  Text(
                    "Your agents, one conversation.",
                    style: prego.textTheme.textMd.regular.copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
          // Waiting and connected copy.
          Positioned(
            left: 28,
            right: 28,
            top: size.height * 0.36 + 175,
            child: Opacity(
              opacity: _p(t, _Beat.splashEnd, 0.6) * (1 - _p(t, _Beat.discoverAt - 0.5, 0.4)),
              child: Column(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(a), child: child),
                    ),
                    child: Text(
                      t < _Beat.connectedAt ? "Waiting for your computer" : "Studio Mac is here",
                      key: ValueKey(t < _Beat.connectedAt),
                      style: prego.textTheme.displayXs.bold.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Open Sesori Desktop on your Mac and sign in with this account.",
                    textAlign: TextAlign.center,
                    style: prego.textTheme.textMd.regular.copyWith(color: Colors.white60),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                    ),
                    child: Text(
                      "sesori.com/desktop",
                      style: prego.textTheme.textMd.medium.copyWith(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Chat.
          if (t > _Beat.discoverAt)
            Positioned(
              left: 20,
              right: 20,
              top: 190,
              child: _auroraChat(context),
            ),
        ],
      ),
    );
  }

  Widget _auroraChat(BuildContext context) {
    final prego = context.prego;
    final message = _streamed(t: t, start: _Beat.messageAt);
    final found = [
      for (final id in _harnesses)
        (PregoBrandLogo(pluginId: id, size: 16, color: null), PregoBrandLogo.displayNameFor(id)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, (logo, name)) in found.indexed)
              _rise(
                t: t,
                start: _Beat.discoverAt + 0.5 + i * 0.14,
                child: _glassChip(context, leading: logo, label: name),
              ),
            for (final (i, project) in _projects.indexed)
              _rise(
                t: t,
                start: _Beat.discoverAt + 0.95 + i * 0.14,
                child: _glassChip(
                  context,
                  leading: const Icon(Icons.folder_rounded, size: 16, color: Colors.white70),
                  label: project,
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        if (t > _Beat.messageAt)
          _rise(
            t: t,
            start: _Beat.messageAt,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.white.withValues(alpha: 0.12), Colors.white.withValues(alpha: 0.05)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Text(
                message,
                style: prego.textTheme.textMd.regular.copyWith(color: Colors.white, height: 1.45),
              ),
            ),
          ),
        const SizedBox(height: 14),
        if (t > _Beat.messageAt + 5.2)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, chip) in _chips.indexed)
                _rise(
                  t: t,
                  start: _Beat.messageAt + 5.2 + i * 0.12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6E8BFF).withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: const Color(0xFF8FA6FF).withValues(alpha: 0.5)),
                    ),
                    child: Text(chip, style: prego.textTheme.textSm.medium.copyWith(color: Colors.white)),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _glassChip(BuildContext context, {required Widget leading, required String label}) {
    final prego = context.prego;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 6),
          Text(label, style: prego.textTheme.textSm.medium.copyWith(color: Colors.white)),
        ],
      ),
    );
  }
}

class const _AuroraPainter({required final double t, required final double flare}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const blobs = [
      (Color(0xFF3B5BFF), 0.20, 0.25, 0.9),
      (Color(0xFF00C2B8), 0.80, 0.35, 0.8),
      (Color(0xFF9B4DFF), 0.50, 0.80, 1.0),
    ];
    for (final (i, (color, x, y, r)) in blobs.indexed) {
      final drift = Offset(
        math.sin(t * 0.35 + i * 2.1) * size.width * 0.12,
        math.cos(t * 0.28 + i * 1.3) * size.height * 0.06,
      );
      final center = Offset(size.width * x, size.height * y) + drift;
      final radius = size.width * r * (1 + 0.15 * flare);
      final paint = Paint()
        ..shader = ui.Gradient.radial(center, radius, [
          color.withValues(alpha: 0.32 + 0.25 * flare),
          color.withValues(alpha: 0),
        ]);
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter oldDelegate) => oldDelegate.t != t;
}

class const _OrbPainter({required final double t, required final double flare, required final double size})
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size canvasSize) {
    final center = canvasSize.center(Offset.zero);
    final breath = 0.5 + 0.5 * math.sin(t * 2 * math.pi / 2.4);
    final r = size * 0.5 * (0.94 + 0.06 * breath + 0.18 * flare);
    final halo = Paint()
      ..shader = ui.Gradient.radial(center, r * 2, [
        const Color(0xFF8FA6FF).withValues(alpha: 0.35 + 0.4 * flare),
        const Color(0xFF8FA6FF).withValues(alpha: 0),
      ]);
    canvas.drawCircle(center, r * 2, halo);
    final body = Paint()
      ..shader = ui.Gradient.sweep(
        center,
        const [Color(0xFF6E8BFF), Color(0xFF00D1C1), Color(0xFFB277FF), Color(0xFF6E8BFF)],
        const [0, 0.33, 0.66, 1],
        TileMode.repeated,
        0,
        2 * math.pi,
      );
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(t * 0.9)
      ..translate(-center.dx, -center.dy)
      ..drawCircle(center, r, body)
      ..restore();
    final gloss = Paint()
      ..shader = ui.Gradient.radial(center - Offset(r * 0.3, r * 0.35), r, [
        Colors.white.withValues(alpha: 0.65),
        Colors.white.withValues(alpha: 0),
      ]);
    canvas.drawCircle(center, r, gloss);
  }

  @override
  bool shouldRepaint(_OrbPainter oldDelegate) => oldDelegate.t != t || oldDelegate.size != size;
}

// ================================================================ C: terminal-native

/// Direction C: developer-native. The splash types itself, pairing is a live
/// mirror of what the bridge is doing on the computer, and the terminal card
/// folds into the chat header once it has done its job.
class const _TerminalDirection({required final double t}) extends StatelessWidget {
  static const _lines = [
    (3.2, r"$ sesori-bridge"),
    (4.1, "✓ signed in as you"),
    (4.9, "✓ found Claude Code, Codex, OpenCode"),
    (5.7, "✓ 3 git projects under ~/code"),
    (6.6, "✓ connected to this phone"),
  ];

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final mono = prego.textTheme.textSm.regular.monospace;
    const fg = Color(0xFFE6E6E6);
    const green = Color(0xFF3DDC97);
    final fold = _p(t, _Beat.discoverAt - 0.6, 0.8, curve: Curves.easeInOutCubic);
    final cursorOn = (t * 2).floor().isEven;
    const title = "sesori";
    final typed = title.substring(0, (t * 5).floor().clamp(0, title.length));
    return Scaffold(
      backgroundColor: const Color(0xFF0D0E10),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: ui.lerpDouble(160, 8, _p(t, _Beat.splashEnd - 0.4, 0.8, curve: Curves.easeInOutCubic))),
              Row(
                children: [
                  Text(
                    typed,
                    style: prego.textTheme.displayMd.bold.monospace.copyWith(
                      color: fg,
                      fontSize: ui.lerpDouble(44, 22, _p(t, _Beat.splashEnd - 0.4, 0.8)),
                    ),
                  ),
                  Opacity(
                    opacity: cursorOn ? 1 : 0,
                    child: Container(width: 12, height: 26, color: green),
                  ),
                  const Spacer(),
                  if (t > _Beat.discoverAt)
                    _rise(
                      t: t,
                      start: _Beat.discoverAt,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: green.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(color: green, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 6),
                            Text("Studio Mac", style: mono.copyWith(color: fg, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              Opacity(
                opacity: _p(t, 0.9, 0.5) * (1 - _p(t, _Beat.splashEnd - 0.4, 0.3)),
                child: Text(
                  "your agents, one conversation",
                  style: mono.copyWith(color: fg.withValues(alpha: 0.55)),
                ),
              ),
              const SizedBox(height: 18),
              // The live terminal card, folding away once connected.
              if (t > _Beat.splashEnd)
                ClipRect(
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: 1 - fold,
                    child: Opacity(
                      opacity: _p(t, _Beat.splashEnd, 0.5) * (1 - fold),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF17191C),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "On your computer, run:",
                              style: prego.textTheme.textSm.regular.copyWith(color: fg.withValues(alpha: 0.6)),
                            ),
                            const SizedBox(height: 8),
                            Text("curl -fsSL sesori.com/install.sh | bash", style: mono.copyWith(color: fg)),
                            const SizedBox(height: 14),
                            for (final (at, line) in _lines)
                              if (t > at)
                                _rise(
                                  t: t,
                                  start: at,
                                  dy: 6,
                                  length: 0.25,
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      line,
                                      style: mono.copyWith(color: line.startsWith("✓") ? green : fg),
                                    ),
                                  ),
                                ),
                            if (t < _Beat.connectedAt)
                              Text(
                                "waiting for your computer…",
                                style: mono.copyWith(color: fg.withValues(alpha: 0.4)),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (t > _Beat.discoverAt) ..._terminalChat(context, mono: mono, fg: fg, green: green),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _terminalChat(BuildContext context, {required TextStyle mono, required Color fg, required Color green}) {
    final prego = context.prego;
    final message = _streamed(t: t, start: _Beat.messageAt, wordsPerSecond: 18);
    final cursorOn = (t * 2).floor().isEven;
    return [
      const SizedBox(height: 4),
      for (final (i, project) in _projects.indexed)
        _rise(
          t: t,
          start: _Beat.discoverAt + 0.3 + i * 0.18,
          dy: 6,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Text(project, style: mono.copyWith(color: fg)),
                const Spacer(),
                Text(
                  switch (i) {
                    0 => "main · clean",
                    1 => "CI red · 1 PR",
                    _ => "2 branches",
                  },
                  style: mono.copyWith(color: i == 1 ? const Color(0xFFFF7A6B) : fg.withValues(alpha: 0.5)),
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 18),
      if (t > _Beat.messageAt)
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: "sesori › ",
                style: mono.copyWith(color: green),
              ),
              TextSpan(
                text: message,
                style: prego.textTheme.textMd.regular.copyWith(color: fg, height: 1.45),
              ),
              if (message.length < _opening.length && cursorOn)
                TextSpan(
                  text: " ▍",
                  style: mono.copyWith(color: green),
                ),
            ],
          ),
        ),
      const SizedBox(height: 16),
      if (t > _Beat.messageAt + 4.2)
        for (final (i, chip) in _chips.indexed)
          _rise(
            t: t,
            start: _Beat.messageAt + 4.2 + i * 0.12,
            dy: 6,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: const Color(0xFF17191C),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Text("${i + 1}  $chip", style: mono.copyWith(color: fg)),
              ),
            ),
          ),
    ];
  }
}
