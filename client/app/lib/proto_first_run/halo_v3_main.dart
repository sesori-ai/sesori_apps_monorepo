// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Round 3: Halo's first run with the new presence, in dark AND light mode.
// Same screens, type, spacing and background as round 2's Halo; the glossy
// pearl is replaced by one of the round-3 presences, the colours follow the
// system appearance, the field settles into the chat's own surface colour
// at the hand-off, and the first chat has chips C (a small tune control that
// holds Model; no Mode chip).
//
//   flutter run -t lib/proto_first_run/halo_v3_main.dart \
//     --dart-define=PROTO_PRESENCE=lumen|ring|waves [--dart-define=PROTO_REDUCED=true]
//
// The timeline is a pure function of elapsed time. All data is fixture data.
import "dart:math" as math;
import "dart:ui" as ui;

import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "presence.dart";
import "proto_kit.dart";

const _styleName = String.fromEnvironment("PROTO_PRESENCE", defaultValue: "waves");
const _forceReduced = bool.fromEnvironment("PROTO_REDUCED");

final _style = PresenceStyle.parse(_styleName);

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
  static const tune = 30.0;
  static const tuneClose = 32.6;
  static const end = 33.6;
}

const _persona = developer;
const _claudeTint = Color(0xFFD97757);

// ---------------------------------------------------------------- palette

/// Set once per frame from the system appearance. A prototype shortcut: the
/// real screens read these from Prego's light and dark first-run tokens.
var _light = false;

Color get _fg => _light ? const Color(0xFF141414) : const Color(0xFFFFFFFF);
Color get _onFg => _light ? const Color(0xFFFFFFFF) : const Color(0xFF111111);
Color get _good => _light ? const Color(0xFF14935F) : const Color(0xFF7FE3B0);
Color get _warn => _light ? const Color(0xFFB86E00) : const Color(0xFFF5B454);
Color get _accent => _light ? const Color(0xFF2F55D4) : const Color(0xFF8DA2FF);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final shaders = await ProtoShaders.load();
  runApp(_App(shaders: shaders));
}

class _App extends StatelessWidget {
  const _App({required this.shaders});
  final ProtoShaders shaders;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildPregoThemeData(brightness: Brightness.light),
      darkTheme: buildPregoThemeData(brightness: Brightness.dark),
      home: _Clock(shaders: shaders),
    );
  }
}

class _Clock extends StatefulWidget {
  const _Clock({required this.shaders});
  final ProtoShaders shaders;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final ui.FragmentShader _field = widget.shaders.field.fragmentShader();
  late final ui.FragmentShader _presence = widget.shaders.presence.fragmentShader();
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
    _field.dispose();
    _presence.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _light = Theme.of(context).brightness == Brightness.light;
    final reduced = _forceReduced || prefersReducedMotion(context);
    return _Stage(t: _t, field: _field, presence: _presence, reduced: reduced);
  }
}

// ================================================================ stage

/// Where the presence rests during each beat.
class _Pose {
  const _Pose(this.at, this.center, this.diameter);
  final double at;
  final Offset center;
  final double diameter;
}

class _Stage extends StatelessWidget {
  const _Stage({required this.t, required this.field, required this.presence, required this.reduced});
  final double t;
  final ui.FragmentShader field;
  final ui.FragmentShader presence;
  final bool reduced;

  List<_Pose> _poses(Size s, EdgeInsets pad) {
    final top = pad.top;
    return [
      _Pose(0, Offset(s.width / 2, s.height * 0.40), 124),
      _Pose(_T.signIn - 0.1, Offset(s.width / 2, top + 70), 64),
      _Pose(_T.connect, Offset(s.width / 2, s.height * 0.30), 120),
      _Pose(_T.picker, Offset(28 + 20, top + 40), 40),
      _Pose(_T.preparing + 0.2, Offset(s.width / 2, s.height * 0.38), 104),
      _Pose(_T.message, Offset(24 + 13, top + 30), 26),
    ];
  }

  /// Presence centre, diameter and opacity.
  (Offset, double, double) _place(Size s, EdgeInsets pad) {
    final poses = _poses(s, pad);
    var i = 0;
    while (i + 1 < poses.length && t >= poses[i + 1].at) {
      i++;
    }
    final cur = poses[i];
    if (i == 0) return (cur.center, cur.diameter, 1);
    final prev = poses[i - 1];
    if (reduced) {
      // No travel: it fades in where it goes.
      final fade = (t - cur.at) / 0.3;
      return (cur.center, cur.diameter, fade < 1 ? fade.clamp(0.0, 1.0) : 1.0);
    }
    final p = prog(t, cur.at, 0.95, curve: ProtoMotion.standard);
    final c = Offset.lerp(prev.center, cur.center, p) ?? cur.center;
    final d = ui.lerpDouble(prev.diameter, cur.diameter, p) ?? cur.diameter;
    return (c, d, 1);
  }

  PresenceSignals _signals() {
    double since(double at) => t >= at && t < at + 1.8 ? t - at : -1;
    var ripple = -1.0;
    for (final at in [_T.connected + 0.3, _T.ready, _T.scanTap + 0.15]) {
      final s = since(at);
      if (s >= 0) ripple = s;
    }
    final flash = math.max(
      pulse(t, _T.connected, length: 1.4),
      math.max(pulse(t, _T.scanTap + 0.15, length: 1.2), 0.5 * pulse(t, _T.ready, length: 1.0)),
    );
    final inhale = math.sin(math.pi * prog(t, _T.speak - 0.6, 0.6, curve: Curves.easeInOut));
    final arrive =
        window(t, _T.connected, _T.picker + 0.3, fadeIn: 0.4, fadeOut: 0.8) +
        window(t, _T.scanTap + 0.15, _T.end + 1, fadeIn: 0.4, fadeOut: 0.1);
    return PresenceSignals(
      ignite: reduced ? prog(t, 0.1, 0.3) : prog(t, 0.15, 1.4),
      listen: window(t, _T.connect + 0.6, _T.connected + 0.5, fadeIn: 0.6, fadeOut: 0.5),
      arrive: arrive.clamp(0.0, 1.0),
      // Reduced motion: no pulses, but arrival and success still show as a held lift.
      flash: reduced ? 0.45 * arrive.clamp(0.0, 1.0) : math.max(flash, 0.35 * inhale),
      progress: prog(t, _T.preparing + 0.6, _T.ready - _T.preparing - 0.6, curve: Curves.easeInOut),
      progressOn: window(t, _T.preparing + 0.6, _T.ready + 0.5, fadeIn: 0.4, fadeOut: 0.5),
      voice: reduced ? 0 : voice(text: _persona.greeting, t: t, start: _T.speak),
      ripple: reduced ? -1 : ripple,
      tint: _claudeTint,
      tintAmt: 0.35 * prog(t, _T.pickTap, 1.2) * (1 - prog(t, _T.message, 1.5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final (center, diameter, opacity) = _place(size, pad);
    final s = _signals();
    final flare = reduced ? 0.0 : s.flash;
    // The hand-off: the field eases into the chat's own surface colour while
    // the first message arrives, so the chat never flashes in.
    final settle = prog(t, _T.message - 0.2, 1.4, curve: ProtoMotion.standard);
    return Scaffold(
      backgroundColor: _light ? const Color(0xFFFCFCFC) : Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: reduced ? 1 : prog(t, 0, 1.0, curve: Curves.easeOut),
              child: HaloField(
                shader: field,
                light: _light,
                t: reduced ? 7 : t + 3,
                flare: flare,
                orb: center,
                orbGlow: s.ignite * opacity * (0.6 + 0.4 * flare) * (1 - settle),
                settle: settle,
                tint: _claudeTint,
                tintAmt: s.tintAmt,
              ),
            ),
          ),
          Positioned(
            left: center.dx - diameter * 2,
            top: center.dy - diameter * 2,
            child: Opacity(
              opacity: opacity,
              child: Presence(
                shader: presence,
                style: _style,
                light: _light,
                t: reduced ? 2.1 : t,
                diameter: diameter,
                signals: s,
              ),
            ),
          ),
          Positioned.fill(
            child: SafeArea(
              child: _HaloScreens(t: t, reduced: reduced, size: size),
            ),
          ),
        ],
      ),
    );
  }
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
    color: _fg.withValues(alpha: 0.46),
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
              color: _fg,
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
    final head = prego.textTheme.displaySm.medium.copyWith(color: _fg, letterSpacing: -0.8, height: 1.18);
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
            Text("in your pocket.", style: head.copyWith(color: _fg.withValues(alpha: 0.5))),
          ),
          const SizedBox(height: 14),
          _r(
            s + 0.7,
            Text(
              "Sesori runs AI agents on your computer and brings you only what needs you. "
              "You'll connect your computer next.",
              style: prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.62)),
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
                icon: Icon(Icons.apple, size: 20, color: _onFg),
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
              icon: Icon(TablerRegular.brand_github, size: 19, color: _fg.withValues(alpha: 0.9)),
              label: "Continue with GitHub",
            ),
          ),
          const SizedBox(height: 16),
          _r(
            s + 1.2,
            Center(
              child: Text(
                "Use email instead",
                style: prego.textTheme.textSm.medium.copyWith(color: _fg.withValues(alpha: 0.55)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _r(
            s + 1.3,
            Center(
              child: Text(
                "By continuing you accept the Terms and Privacy Policy.",
                style: prego.textTheme.textXs.regular.copyWith(color: _fg.withValues(alpha: 0.32)),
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
        color: primary ? _fg : _fg.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(14),
        border: primary ? null : Border.all(color: _fg.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (busy)
            SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 1.6, color: _onFg),
            )
          else if (light)
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Color(0xFFFFFFFF), shape: BoxShape.circle),
              child: icon,
            )
          else
            icon,
          const SizedBox(width: 10),
          Text(
            label,
            style: prego.textTheme.textMd.medium.copyWith(color: primary ? _onFg : _fg),
          ),
        ],
      ),
    );
  }

  Widget _connect(BuildContext context) {
    final prego = context.prego;
    final s = _T.connect + 0.3;
    final head = prego.textTheme.displayXs.medium.copyWith(color: _fg, letterSpacing: -0.4, height: 1.25);
    final body = prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.6));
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
              b: Text("CONNECTED", style: _label(context).copyWith(color: _good)),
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
                      border: Border.symmetric(horizontal: BorderSide(color: _fg.withValues(alpha: 0.12))),
                    ),
                    child: Row(
                      children: [
                        Icon(TablerRegular.device_laptop, size: 20, color: _fg.withValues(alpha: 0.8)),
                        const SizedBox(width: 12),
                        Text("sesori.com/download", style: prego.textTheme.textMd.medium.copyWith(color: _fg)),
                        const Spacer(),
                        Icon(TablerRegular.copy, size: 18, color: _fg.withValues(alpha: 0.5)),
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
                    color: t < c ? _accent.withValues(alpha: dotPulse) : _good,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  t < c ? "Listening for your computer" : "${_persona.computer} · macOS · just now",
                  style: prego.textTheme.textSm.medium.copyWith(color: _fg.withValues(alpha: 0.6)),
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
    final head = prego.textTheme.displayXs.medium.copyWith(color: _fg, letterSpacing: -0.4, height: 1.25);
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
                    style: prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.6)),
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
                      border: Border(bottom: BorderSide(color: _fg.withValues(alpha: 0.10))),
                    ),
                    child: Row(
                      children: [
                        Text(
                          "6 more you can add",
                          style: prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.5)),
                        ),
                        const Spacer(),
                        Icon(TablerRegular.chevron_right, size: 18, color: _fg.withValues(alpha: 0.4)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _r(
                  s + 0.9,
                  Text(
                    "You can change this any time in Settings.",
                    style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.38)),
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
                  style: prego.textTheme.textLg.medium.copyWith(color: _fg),
                ),
                const SizedBox(height: 6),
                Text(
                  "Thinking with Claude Code on ${_persona.computer}",
                  style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.5)),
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
          color: _fg.withValues(alpha: 0.06 * picked),
          borderRadius: BorderRadius.circular(12),
          border: Border(
            bottom: BorderSide(color: _fg.withValues(alpha: 0.10 * (1 - picked))),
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
                  style: prego.textTheme.textMd.medium.copyWith(color: _fg),
                ),
                Text(
                  status,
                  style: prego.textTheme.textSm.regular.copyWith(color: _good.withValues(alpha: 0.8)),
                ),
              ],
            ),
            const Spacer(),
            _xfade(
              t: t,
              at: chosen ? _T.pickTap + 0.15 : 999,
              length: 0.3,
              a: Text("Use", style: prego.textTheme.textMd.medium.copyWith(color: _fg)),
              b: Icon(Icons.check_rounded, size: 20, color: _fg),
            ),
          ],
        ),
      ),
    );
  }

  Widget _message(BuildContext context) {
    final greeting = reduced ? _persona.greeting : streamed(text: _persona.greeting, t: t, start: _T.speak);
    final words = _persona.greeting.split(" ").length;
    final factsAt = _T.speak + words / 13 + 0.3;
    final cardAt = factsAt + _persona.facts.length * 0.22 + 0.5;
    final collapse = prog(t, _T.scanTap + 0.25, 0.6, curve: ProtoMotion.standard);
    final pillIn = prog(t, _T.scanTap + 0.6, 0.5);
    return Stack(
      children: [
        Positioned.fill(child: _messageBody(context, greeting, factsAt, cardAt, collapse, pillIn)),
        Positioned(left: 16, right: 16, bottom: 2, child: _r(_T.message + 1.4, _composer(context))),
      ],
    );
  }

  Widget _messageBody(
    BuildContext context,
    String greeting,
    double factsAt,
    double cardAt,
    double collapse,
    double pillIn,
  ) {
    final prego = context.prego;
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
                          style: prego.textTheme.textMd.medium.copyWith(color: _fg),
                        ),
                        TextSpan(
                          text: "  ·  ${_persona.computer}",
                          style: prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.42)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: _fg.withValues(alpha: 0.08 * prog(t, _T.message + 0.5, 0.6))),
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
          const SizedBox(height: 14),
          Text(
            greeting,
            style: prego.textTheme.textLg.regular.copyWith(color: _fg.withValues(alpha: 0.92), height: 1.5),
          ),
          const SizedBox(height: 12),
          _r(factsAt - 0.15, Text("HERE'S WHAT I FOUND", style: _label(context))),
          const SizedBox(height: 8),
          for (final (i, fact) in _persona.facts.indexed)
            _r(
              factsAt + i * 0.22,
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      fact.icon,
                      size: 18,
                      color: fact.tone == ProtoTone.warn ? _warn : _fg.withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        fact.text,
                        style: prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.86)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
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

  /// Chips C: the first chat keeps the box clean. One small tune control holds
  /// the model; there is no Mode chip, because Sesori's own agent needs none.
  Widget _composer(BuildContext context) {
    final prego = context.prego;
    final open = window(t, _T.tune + 0.15, _T.tuneClose, fadeIn: 0.35, fadeOut: 0.3);
    final round = BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: _fg.withValues(alpha: 0.12)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRect(
          child: Align(
            alignment: Alignment.bottomLeft,
            heightFactor: open,
            child: Opacity(
              opacity: open,
              child: Transform.translate(
                offset: Offset(0, reduced ? 0 : 8 * (1 - open)),
                child: Container(
                  width: 260,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  decoration: BoxDecoration(
                    color: _light ? const Color(0xFFFFFFFF) : const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _fg.withValues(alpha: 0.10)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: _light ? 0.10 : 0.4),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Text("Model", style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.55))),
                      const Spacer(),
                      Text("Sonnet · Medium", style: prego.textTheme.textSm.medium.copyWith(color: _fg)),
                      const SizedBox(width: 2),
                      Icon(TablerRegular.chevron_right, size: 16, color: _fg.withValues(alpha: 0.4)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Container(
          height: 54,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: _fg.withValues(alpha: _light ? 0.02 : 0.035),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: _fg.withValues(alpha: 0.12)),
          ),
          child: Row(
            children: [
              Transform.scale(
                scale: _press(t, _T.tune),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: round.copyWith(color: _fg.withValues(alpha: 0.08 * open)),
                  child: Icon(TablerRegular.adjustments_horizontal, size: 19, color: _fg.withValues(alpha: 0.75)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Message Sesori…",
                  style: prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.4)),
                ),
              ),
              Container(
                width: 42,
                height: 42,
                decoration: round,
                child: Icon(TablerRegular.microphone, size: 19, color: _fg.withValues(alpha: 0.75)),
              ),
              const SizedBox(width: 6),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(shape: BoxShape.circle, color: _fg.withValues(alpha: 0.08)),
                child: Icon(TablerRegular.arrow_up, size: 19, color: _fg.withValues(alpha: 0.4)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _haloScanCard(BuildContext context) {
    final prego = context.prego;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: _fg.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _fg.withValues(alpha: 0.13)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_persona.scanTitle, style: prego.textTheme.textLg.medium.copyWith(color: _fg)),
          const SizedBox(height: 6),
          Text(
            _persona.scanBody,
            style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.6)),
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
                    decoration: BoxDecoration(color: _fg, borderRadius: BorderRadius.circular(12)),
                    child: Text(
                      scanYes,
                      style: prego.textTheme.textSm.medium.copyWith(color: _onFg),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Text(scanNo, style: prego.textTheme.textSm.medium.copyWith(color: _fg.withValues(alpha: 0.7))),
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
            color: _fg.withValues(alpha: 0.85),
            backgroundColor: _fg.withValues(alpha: 0.12),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          "Learning from past sessions · $read of ${_persona.scanTotal}",
          style: prego.textTheme.textSm.medium.copyWith(color: _fg.withValues(alpha: 0.62)),
        ),
      ],
    );
  }
}
