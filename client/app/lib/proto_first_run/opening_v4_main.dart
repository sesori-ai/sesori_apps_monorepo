// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Round 4: a calmer opening turn. The rejected B2 opening put a greeting, a
// "found" list, a consent card, starters and the composer on screen within
// about three seconds. This version keeps B2's content idea (Sesori knows the
// ready AI tools and the project folders, names and git state only, and makes
// one concrete offer) and changes only the presentation:
//   - the Halo ring is the one focal point, centred above the text;
//   - one sentence at a time, then one primary action, then the composer;
//   - "Other ideas" and the model sit behind small controls (chips C);
//   - the ring docks into the header once the user taps.
//
//   flutter run -t lib/proto_first_run/opening_v4_main.dart \
//     --dart-define=PROTO_MODE=live|gallery [--dart-define=PROTO_REDUCED=true]
//
// "live" loops the developer opening for recording. "gallery" steps through
// every frozen state (round 4 and its B2 counterpart) and prints a
// SESORI_SHOT marker for the capture script. All data is fixture data.
import "dart:math" as math;
import "dart:ui" as ui;

import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "presence.dart";
import "proto_kit.dart";

const _mode = String.fromEnvironment("PROTO_MODE", defaultValue: "live");
const _forceReduced = bool.fromEnvironment("PROTO_REDUCED");
const _only = String.fromEnvironment("PROTO_ONLY");

/// "calm" switches the ring to the smoother speaking proposal (round 4 follow-up).
const _smoothVoice = String.fromEnvironment("PROTO_VOICE") == "calm";

/// The calm opening's beats, in seconds.
abstract final class _C {
  static const hello = 1.6;
  static const found = 3.2;
  static const offer = 5.0;
  static const actions = 6.6;
  static const composer = 7.8;
  static const tap = 10.0;
  static const reply = 11.3;
  static const end = 15.5;
}

// ---------------------------------------------------------------- palette

var _light = false;

Color get _fg => _light ? const Color(0xFF141414) : const Color(0xFFFFFFFF);
Color get _onFg => _light ? const Color(0xFFFFFFFF) : const Color(0xFF111111);
Color get _surface => _light ? const Color(0xFFFCFCFC) : const Color(0xFF141414);
Color get _warn => _light ? const Color(0xFFB86E00) : const Color(0xFFF5B454);
Color get _good => _light ? const Color(0xFF14935F) : const Color(0xFF7FE3B0);

// ---------------------------------------------------------------- fixtures

enum _Who { dev, generic, noAi }

class _Opening {
  const _Opening({
    required this.computer,
    required this.found,
    required this.offer,
    this.cta = "",
    this.ideas = const [],
    this.you = "",
    this.reply = "",
    this.working = "",
  });

  final String computer;
  final String found;
  final String offer;
  final String cta;
  final List<String> ideas;
  final String you;
  final String reply;
  final String working;
}

const _hello = "Hi, I'm Sesori.";

_Opening _openingFor(_Who who) => switch (who) {
  _Who.dev => const _Opening(
    computer: "Studio Mac",
    found: "Claude Code and Codex are ready on Studio Mac. I see three projects: api\u2011server, web and mobile\u2011app.",
    offer: "web has unfinished changes from yesterday. Want a quick recap of where you left off?",
    cta: "Catch me up on web",
    ideas: ["Catch me up on all three projects", "Start something new", "Show me around first"],
    you: "Catch me up on web",
    reply:
        "On it. A helper is reading web's latest changes now. I'll tell you here when it's done, "
        "usually within a few minutes.",
    working: "Catching up on web",
  ),
  _Who.generic => const _Opening(
    computer: "Home MacBook",
    found: "Claude Code is ready on Home MacBook. I didn't find any projects yet, and that's fine.",
    offer: "I can do small jobs there while you're away. Want to see one, start to finish?",
    cta: "Show me an example",
    ideas: ["Start a new project", "Show me around first"],
  ),
  _Who.noAi => const _Opening(
    computer: "Studio Mac",
    found: "Studio Mac is connected. To work there, I need an AI tool on it.",
    offer: "Pick one to set up. You can add the other later.",
  ),
};

// ---------------------------------------------------------------- scenes

/// One frozen frame for the gallery capture.
class _Scene {
  const _Scene(this.name, this.build);
  final String name;
  final Widget Function(ProtoShaders shaders, bool reduced) build;
}

Widget _calm(
  ProtoShaders s,
  bool reduced, {
  required double t,
  _Who who = _Who.dev,
  bool ideas = false,
  bool tune = false,
  bool offline = false,
}) => _CalmOpening(
  shaders: s,
  t: t,
  who: who,
  reduced: reduced,
  ideasOpen: ideas,
  tuneOpen: tune,
  offline: offline,
);

Widget _b2(ProtoShaders s, bool reduced, {required double t, _B2Beat beat = _B2Beat.opening, bool tune = false}) =>
    _B2Opening(shaders: s, t: t, beat: beat, reduced: reduced, tuneOpen: tune);

final _scenes = _allScenes.where((s) => s.name.startsWith(_only)).toList();

final _allScenes = <_Scene>[
  _Scene("calm-01-first-frame", (s, r) => _calm(s, r, t: 1.3)),
  _Scene("calm-02-hello", (s, r) => _calm(s, r, t: 2.9)),
  _Scene("calm-03-found", (s, r) => _calm(s, r, t: 4.7)),
  _Scene("calm-04-offer", (s, r) => _calm(s, r, t: 6.3)),
  _Scene("calm-05-action", (s, r) => _calm(s, r, t: 7.6)),
  _Scene("calm-06-settled", (s, r) => _calm(s, r, t: 9.4)),
  _Scene("calm-07-ideas-open", (s, r) => _calm(s, r, t: 9.4, ideas: true)),
  _Scene("calm-08-tune-open", (s, r) => _calm(s, r, t: 9.4, tune: true)),
  _Scene("calm-09-starter-tapped", (s, r) => _calm(s, r, t: 15.2)),
  _Scene("calm-10-no-repos", (s, r) => _calm(s, r, t: 9.4, who: _Who.generic)),
  _Scene("calm-11-no-ai", (s, r) => _calm(s, r, t: 9.4, who: _Who.noAi)),
  _Scene("calm-12-offline", (s, r) => _calm(s, r, t: 9.4, offline: true)),
  _Scene("b2-01-first-frame", (s, r) => _b2(s, r, t: 1.3)),
  _Scene("b2-02-hello", (s, r) => _b2(s, r, t: 2.9)),
  _Scene("b2-03-found", (s, r) => _b2(s, r, t: 4.7)),
  _Scene("b2-06-settled", (s, r) => _b2(s, r, t: 9.4)),
  _Scene("b2-07-starters", (s, r) => _b2(s, r, t: 9.4, beat: _B2Beat.starters)),
  _Scene("b2-08-tune-open", (s, r) => _b2(s, r, t: 9.4, tune: true)),
  _Scene("b2-09-starter-tapped", (s, r) => _b2(s, r, t: 9.4, beat: _B2Beat.tapped)),
  _Scene("b2-10-no-repos", (s, r) => _b2(s, r, t: 9.4, beat: _B2Beat.generic)),
  _Scene("b2-11-no-ai", (s, r) => _b2(s, r, t: 9.4, beat: _B2Beat.noAi)),
  _Scene("b2-12-offline", (s, r) => _b2(s, r, t: 2.2, beat: _B2Beat.offline)),
];

// ---------------------------------------------------------------- app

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
  static const _hold = 2.4;
  late final Ticker _ticker;
  double _t = 0;
  int _scene = 0;

  @override
  void initState() {
    super.initState();
    var loop = -1;
    var shot = -1;
    _ticker = createTicker((elapsed) {
      final s = elapsed.inMilliseconds / 1000;
      if (_mode == "gallery") {
        final i = (s / _hold).floor();
        final idx = i % _scenes.length;
        if (i != shot && s - i * _hold > 1.4) {
          shot = i;
          debugPrint("SESORI_SHOT: ${_scenes[idx].name} pass ${i ~/ _scenes.length}");
        }
        if (idx != _scene) setState(() => _scene = idx);
        return;
      }
      final l = (s / _C.end).floor();
      if (l != loop) {
        loop = l;
        // The recorder trims each video to one whole loop from this marker.
        debugPrint("SESORI_STEP: loop $l");
      }
      setState(() => _t = s % _C.end);
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _light = Theme.of(context).brightness == Brightness.light;
    final reduced = _forceReduced || prefersReducedMotion(context);
    if (_mode == "gallery") {
      return KeyedSubtree(key: ValueKey(_scene), child: _scenes[_scene].build(widget.shaders, reduced));
    }
    return _CalmOpening(shaders: widget.shaders, t: _t, who: _Who.dev, reduced: reduced);
  }
}

// ---------------------------------------------------------------- shared bits

/// Owns one presence shader for its subtree.
class _Ring extends StatefulWidget {
  const _Ring({required this.shaders, required this.t, required this.diameter, required this.signals});
  final ProtoShaders shaders;
  final double t;
  final double diameter;
  final PresenceSignals signals;

  @override
  State<_Ring> createState() => _RingState();
}

class _RingState extends State<_Ring> {
  late final ui.FragmentShader _shader = widget.shaders.presence.fragmentShader();

  @override
  void dispose() {
    _shader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Presence(
    shader: _shader,
    style: PresenceStyle.ring,
    light: _light,
    t: widget.t,
    diameter: widget.diameter,
    signals: widget.signals,
  );
}

Widget _placeRing({required Widget ring, required Offset center, required double diameter, double opacity = 1}) =>
    Positioned(
      left: center.dx - diameter * 2,
      top: center.dy - diameter * 2,
      child: IgnorePointer(
        child: Opacity(opacity: opacity, child: ring),
      ),
    );

/// Chips C: one small tune control in the box; it holds Model, no Mode.
Widget _composer(BuildContext context, {required double open}) {
  final prego = context.prego;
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
            child: Container(
              width: 270,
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
            Container(
              width: 42,
              height: 42,
              decoration: round.copyWith(color: _fg.withValues(alpha: 0.08 * open)),
              child: Icon(TablerRegular.adjustments_horizontal, size: 19, color: _fg.withValues(alpha: 0.75)),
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
          ],
        ),
      ),
    ],
  );
}

Widget _header(BuildContext context, {required String computer, required double opacity}) {
  final prego = context.prego;
  return Opacity(
    opacity: opacity,
    child: SizedBox(
      height: 60,
      child: Row(
        children: [
          const SizedBox(width: 60),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: "Sesori",
                  style: prego.textTheme.textMd.medium.copyWith(color: _fg),
                ),
                TextSpan(
                  text: "  ·  $computer",
                  style: prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.42)),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

// ================================================================ round 4

class _CalmOpening extends StatelessWidget {
  const _CalmOpening({
    required this.shaders,
    required this.t,
    required this.who,
    required this.reduced,
    this.ideasOpen = false,
    this.tuneOpen = false,
    this.offline = false,
  });

  final ProtoShaders shaders;
  final double t;
  final _Who who;
  final bool reduced;
  final bool ideasOpen;
  final bool tuneOpen;
  final bool offline;

  _Opening get _o => _openingFor(who);

  bool get _tappable => who == _Who.dev && !offline && !ideasOpen && !tuneOpen;

  /// One sentence at a time: a slow fade and a small lift, or a plain short
  /// fade under reduced motion.
  Widget _step(double start, Widget child) => reduced
      ? Opacity(opacity: prog(t, start, 0.3), child: child)
      : rise(t: t, start: start, child: child, dy: 8, length: 0.9);

  double _voice() {
    if (reduced) return 0;
    var v = 0.0;
    for (final (text, at) in [(_hello, _C.hello), (_o.found, _C.found), (_o.offer, _C.offer)]) {
      v = math.max(
        v,
        _smoothVoice
            ? calmVoice(text: text, t: t, start: at, wordsPerSecond: 7)
            : voice(text: text, t: t, start: at, wordsPerSecond: 7),
      );
    }
    if (_tappable) {
      v = math.max(
        v,
        _smoothVoice ? calmVoice(text: _o.reply, t: t, start: _C.reply) : voice(text: _o.reply, t: t, start: _C.reply),
      );
    }
    return 0.7 * v;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final home = Offset(size.width / 2, pad.top + 104);
    final dock = Offset(24 + 13, pad.top + 30);
    final tapped = _tappable && t >= _C.tap;
    final travel = tapped ? prog(t, _C.tap + 0.3, 1.0, curve: ProtoMotion.standard) : 0.0;

    final Offset center;
    final double diameter;
    final double ringOpacity;
    if (!tapped) {
      (center, diameter, ringOpacity) = (home, 80.0, 1.0);
    } else if (reduced) {
      // No travel: it fades out and in where it goes.
      final out = prog(t, _C.tap + 0.3, 0.3);
      final back = prog(t, _C.tap + 0.6, 0.3);
      (center, diameter, ringOpacity) = back > 0 ? (dock, 26.0, back) : (home, 80.0, 1 - out);
    } else {
      (center, diameter, ringOpacity) = (
        Offset.lerp(home, dock, travel) ?? dock,
        ui.lerpDouble(80, 26, travel) ?? 26,
        1.0,
      );
    }

    final success = tapped ? pulse(t, _C.tap + 0.1, length: 1.2) : 0.0;
    final signals = PresenceSignals(
      ignite: offline ? 0.55 : (reduced ? prog(t, 0.1, 0.3) : prog(t, 0.15, 1.4)),
      listen: offline ? 1 : 0,
      flash: reduced ? 0 : success,
      voice: offline ? 0 : _voice(),
      calm: _smoothVoice ? 1 : 0,
      ripple: !reduced && tapped && t - _C.tap < 1.8 ? t - _C.tap : -1,
    );

    final opening = tapped ? 1 - prog(t, _C.tap + 0.15, 0.45, curve: ProtoMotion.exit) : 1.0;
    // The ideas list and the no-AI choice are moments of choosing: the
    // composer waits until they are done.
    final showComposer = who != _Who.noAi && !offline && !ideasOpen;

    return Scaffold(
      backgroundColor: _surface,
      body: Stack(
        children: [
          _placeRing(
            ring: _Ring(shaders: shaders, t: reduced ? 2.1 : t, diameter: diameter, signals: signals),
            center: center,
            diameter: diameter,
            opacity: ringOpacity,
          ),
          Positioned.fill(
            child: SafeArea(
              left: false,
              right: false,
              child: Stack(
                children: [
                  if (tapped)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: _header(context, computer: _o.computer, opacity: prog(t, _C.tap + 0.9, 0.5)),
                    ),
                  if (opening > 0)
                    Positioned(
                      left: 32,
                      right: 32,
                      top: home.dy - pad.top + 40 + 34,
                      child: Opacity(
                        opacity: opening,
                        child: Transform.translate(
                          offset: Offset(0, reduced ? 0 : -14 * (1 - opening)),
                          child: _openingBody(context),
                        ),
                      ),
                    ),
                  if (tapped) Positioned(left: 24, right: 24, top: 72, child: _afterTap(context)),
                  if (showComposer)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 2,
                      child: _step(_C.composer, _composer(context, open: tuneOpen ? 1 : 0)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _openingBody(BuildContext context) {
    final prego = context.prego;
    final o = _o;
    final offerOn = prog(t, _C.offer, 0.9);
    return Column(
      children: [
        _step(
          _C.hello,
          Text(
            _hello,
            textAlign: TextAlign.center,
            style: prego.textTheme.displayXs.medium.copyWith(color: _fg, letterSpacing: -0.4),
          ),
        ),
        const SizedBox(height: 14),
        _step(
          _C.found,
          Text(
            o.found,
            textAlign: TextAlign.center,
            // Once the offer arrives, what was found steps back.
            style: prego.textTheme.textLg.regular.copyWith(
              color: _fg.withValues(alpha: 0.72 - 0.2 * offerOn),
              height: 1.45,
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (offline)
          _step(_C.offer, _offline(context))
        else ...[
          _step(
            _C.offer,
            Text(
              o.offer,
              textAlign: TextAlign.center,
              style: prego.textTheme.textLg.medium.copyWith(color: _fg.withValues(alpha: 0.94), height: 1.45),
            ),
          ),
          const SizedBox(height: 28),
          _step(_C.actions, who == _Who.noAi ? _aiChoices(context) : _actions(context)),
        ],
      ],
    );
  }

  Widget _actions(BuildContext context) {
    final prego = context.prego;
    final pressed = _tappable && t >= _C.tap && t < _C.tap + 0.35
        ? 1 - 0.035 * math.sin(math.pi * (t - _C.tap) / 0.35)
        : 1.0;
    return Column(
      children: [
        Transform.scale(
          scale: pressed,
          child: Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 26),
            decoration: BoxDecoration(color: _fg, borderRadius: BorderRadius.circular(99)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_o.cta, style: prego.textTheme.textMd.medium.copyWith(color: _onFg)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Other ideas",
                style: prego.textTheme.textSm.medium.copyWith(color: _fg.withValues(alpha: 0.58)),
              ),
              const SizedBox(width: 4),
              Icon(
                ideasOpen ? TablerRegular.chevron_up : TablerRegular.chevron_down,
                size: 16,
                color: _fg.withValues(alpha: 0.45),
              ),
            ],
          ),
        ),
        if (ideasOpen)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              children: [
                for (final idea in _o.ideas)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: _fg.withValues(alpha: 0.10))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            idea,
                            style: prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.86)),
                          ),
                        ),
                        Icon(TablerRegular.arrow_up_right, size: 16, color: _fg.withValues(alpha: 0.4)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  /// No AI tool on the computer: two suggestions side by side, no funnel.
  Widget _aiChoices(BuildContext context) {
    final prego = context.prego;
    Widget card({required String label, required List<String> logos, required String title, required String body}) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              color: _fg.withValues(alpha: _light ? 0.025 : 0.04),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _fg.withValues(alpha: 0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: prego.textTheme.textXs.medium.copyWith(color: _fg.withValues(alpha: 0.5), letterSpacing: 1.4),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    for (final id in logos) ...[
                      PregoBrandLogo(pluginId: id, size: 24, color: null),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Text(title, style: prego.textTheme.textMd.medium.copyWith(color: _fg)),
                const SizedBox(height: 4),
                Text(body, style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.6))),
                const Spacer(),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text("Set up", style: prego.textTheme.textSm.medium.copyWith(color: _fg)),
                    const SizedBox(width: 2),
                    Icon(TablerRegular.chevron_right, size: 15, color: _fg.withValues(alpha: 0.6)),
                  ],
                ),
              ],
            ),
          ),
        );
    return Column(
      children: [
        SizedBox(
          height: 236,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              card(
                label: "BEST EXPERIENCE",
                logos: ["claude", "codex"],
                title: "Claude Code or Codex",
                body: "Uses your Claude or ChatGPT plan.",
              ),
              const SizedBox(width: 12),
              card(
                label: "FREE",
                logos: ["opencode"],
                title: "OpenCode",
                body: "Free models. No account needed.",
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          "Either one installs on Studio Mac from here.",
          textAlign: TextAlign.center,
          style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.45)),
        ),
      ],
    );
  }

  Widget _offline(BuildContext context) {
    final prego = context.prego;
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(shape: BoxShape.circle, color: _warn),
            ),
            const SizedBox(width: 10),
            Text(
              "Studio Mac went offline",
              style: prego.textTheme.textMd.medium.copyWith(color: _fg.withValues(alpha: 0.9)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          "I'll carry on right here when it's back. Nothing is lost.",
          textAlign: TextAlign.center,
          style: prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.55)),
        ),
      ],
    );
  }

  /// After the tap the opening steps aside for a plain chat: the offer as
  /// Sesori's message, the user's choice, and one calm reply.
  Widget _afterTap(BuildContext context) {
    final prego = context.prego;
    final o = _o;
    final reply = reduced ? o.reply : streamed(text: o.reply, t: t, start: _C.reply);
    final workingAt = _C.reply + o.reply.split(" ").length / 13 + 0.4;
    final spin = reduced ? 0.0 : (t * 0.9) % 1.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _step(
          _C.tap + 0.55,
          Text(
            o.offer,
            style: prego.textTheme.textLg.regular.copyWith(color: _fg.withValues(alpha: 0.6), height: 1.5),
          ),
        ),
        const SizedBox(height: 18),
        _step(
          _C.tap + 0.7,
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              decoration: BoxDecoration(
                color: _fg.withValues(alpha: _light ? 0.06 : 0.09),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(o.you, style: prego.textTheme.textMd.regular.copyWith(color: _fg)),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Opacity(
          opacity: reduced ? prog(t, _C.reply, 0.3) : 1,
          child: Text(
            reply,
            style: prego.textTheme.textLg.regular.copyWith(color: _fg.withValues(alpha: 0.92), height: 1.5),
          ),
        ),
        const SizedBox(height: 16),
        _step(
          workingAt,
          Row(
            children: [
              SizedBox.square(
                dimension: 14,
                child: CircularProgressIndicator(
                  value: reduced ? null : 0.28,
                  strokeWidth: 1.6,
                  color: _fg.withValues(alpha: 0.7),
                  backgroundColor: _fg.withValues(alpha: 0.10),
                ).withRotation(spin),
              ),
              const SizedBox(width: 10),
              Text(
                "${o.working}  ·  working",
                style: prego.textTheme.textSm.medium.copyWith(color: _fg.withValues(alpha: 0.6)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

extension on Widget {
  Widget withRotation(double turns) => Transform.rotate(angle: 2 * math.pi * turns, child: this);
}

// ================================================================ B2 (rejected), for side-by-side

enum _B2Beat { opening, starters, tapped, generic, noAi, offline }

/// Round 3's B2 opening in the Halo chat: greeting, a "found" list, the
/// past-sessions card and the composer, all within about three seconds.
class _B2Opening extends StatelessWidget {
  const _B2Opening({
    required this.shaders,
    required this.t,
    required this.beat,
    required this.reduced,
    this.tuneOpen = false,
  });

  final ProtoShaders shaders;
  final double t;
  final _B2Beat beat;
  final bool reduced;
  final bool tuneOpen;

  static const _speak = 0.3;

  Widget _r(double start, Widget child, {double dy = 10}) =>
      reduced ? Opacity(opacity: prog(t, start, 0.25), child: child) : rise(t: t, start: start, child: child, dy: dy);

  TextStyle _label(BuildContext context) =>
      context.prego.textTheme.textXs.medium.copyWith(color: _fg.withValues(alpha: 0.46), letterSpacing: 1.8);

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final generic = beat == _B2Beat.generic;
    final computer = generic ? "Home MacBook" : developer.computer;
    final speaking = beat == _B2Beat.offline ? 0.0 : voice(text: developer.greeting, t: t, start: _speak);
    return Scaffold(
      backgroundColor: _surface,
      body: Stack(
        children: [
          _placeRing(
            ring: _Ring(
              shaders: shaders,
              t: reduced ? 2.1 : t,
              diameter: 26,
              signals: PresenceSignals(voice: reduced ? 0 : speaking, listen: beat == _B2Beat.offline ? 1 : 0),
            ),
            center: Offset(24 + 13, pad.top + 30),
            diameter: 26,
          ),
          Positioned.fill(
            child: SafeArea(
              left: false,
              right: false,
              child: Stack(
                children: [
                  Positioned(left: 0, right: 0, top: 0, child: _header(context, computer: computer, opacity: 1)),
                  Positioned(
                    left: 24,
                    right: 24,
                    top: 61,
                    bottom: beat == _B2Beat.noAi ? 0 : 70,
                    child: switch (beat) {
                      _B2Beat.noAi => _noAi(context),
                      _B2Beat.starters || _B2Beat.tapped => _scrolled(context),
                      _ => _opening(context, generic: generic),
                    },
                  ),
                  if (beat != _B2Beat.noAi)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 2,
                      child: _r(1.2, _composer(context, open: tuneOpen ? 1 : 0)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<ProtoFact> get _genericFacts => const [
    ProtoFact(icon: TablerRegular.robot, text: "Claude Code is ready"),
    ProtoFact(icon: TablerRegular.folder, text: "No projects found yet"),
  ];

  Widget _opening(BuildContext context, {required bool generic}) {
    final prego = context.prego;
    final greeting = generic
        ? "Hi, I'm Sesori. I run AI helpers on your computer for you, and I bring you only what needs you."
        : developer.greeting;
    final shown = reduced ? greeting : streamed(text: greeting, t: t, start: _speak);
    final facts = generic ? _genericFacts : developer.facts;
    final factsAt = _speak + greeting.split(" ").length / 13 + 0.3;
    final cardAt = factsAt + facts.length * 0.22 + 0.5;
    final offline = beat == _B2Beat.offline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(height: 1, color: _fg.withValues(alpha: 0.08)),
        const SizedBox(height: 14),
        Text(shown, style: prego.textTheme.textLg.regular.copyWith(color: _fg.withValues(alpha: 0.92), height: 1.5)),
        if (offline) ...[
          const SizedBox(height: 14),
          Text(
            "Studio Mac is offline.",
            style: prego.textTheme.textSm.medium.copyWith(color: _warn),
          ),
        ] else ...[
          const SizedBox(height: 12),
          _r(factsAt - 0.15, Text("HERE'S WHAT I FOUND", style: _label(context))),
          const SizedBox(height: 8),
          for (final (i, fact) in facts.indexed) _r(factsAt + i * 0.22, _fact(context, fact)),
          const SizedBox(height: 12),
          _r(cardAt, _scanCard(context), dy: 16),
        ],
      ],
    );
  }

  Widget _fact(BuildContext context, ProtoFact fact) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Icon(fact.icon, size: 18, color: fact.tone == ProtoTone.warn ? _warn : _fg.withValues(alpha: 0.55)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            fact.text,
            style: context.prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.86)),
          ),
        ),
      ],
    ),
  );

  Widget _scanCard(BuildContext context) {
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
          Text(developer.scanTitle, style: prego.textTheme.textLg.medium.copyWith(color: _fg)),
          const SizedBox(height: 6),
          Text(developer.scanBody, style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.6))),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: _fg, borderRadius: BorderRadius.circular(12)),
                  child: Text(scanYes, style: prego.textTheme.textSm.medium.copyWith(color: _onFg)),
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

  Widget _chip(BuildContext context, String text, {bool bolt = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: _fg.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (bolt) ...[Icon(TablerRegular.bolt, size: 15, color: _fg), const SizedBox(width: 6)],
          Text(text, style: context.prego.textTheme.textMd.regular.copyWith(color: _fg)),
        ],
      ),
    ),
  );

  /// After the scan is accepted, and after a starter is tapped: B2 keeps
  /// stacking more onto the same opening, so the chat scrolls.
  Widget _scrolled(BuildContext context) {
    final prego = context.prego;
    final body = prego.textTheme.textLg.regular.copyWith(color: _fg.withValues(alpha: 0.92), height: 1.5);
    final tapped = beat == _B2Beat.tapped;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 14,
                child: CircularProgressIndicator(
                  value: 10 / 41,
                  strokeWidth: 1.6,
                  color: _fg.withValues(alpha: 0.85),
                  backgroundColor: _fg.withValues(alpha: 0.12),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                "Learning from past sessions · ${tapped ? 14 : 10} of 41",
                style: prego.textTheme.textSm.medium.copyWith(color: _fg.withValues(alpha: 0.62)),
              ),
            ],
          ),
        ),
        Expanded(
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.bottomLeft,
              maxHeight: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final fact in developer.facts) _fact(context, fact),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.check_circle_rounded, size: 18, color: _good),
                      const SizedBox(width: 8),
                      Text(
                        "You chose: $scanYes",
                        style: prego.textTheme.textSm.medium.copyWith(color: _good),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(developer.afterScan, style: body),
                  const SizedBox(height: 12),
                  for (final (i, s) in developer.starters.indexed) _chip(context, s, bolt: i == 0),
                  _chip(context, "Something else…"),
                  if (tapped) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                        decoration: BoxDecoration(
                          color: _fg.withValues(alpha: _light ? 0.06 : 0.09),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          developer.starters.first,
                          style: prego.textTheme.textMd.regular.copyWith(color: _fg),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(developer.agentCreated, style: body),
                    const SizedBox(height: 12),
                    _agentCard(context),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _agentCard(BuildContext context) {
    final prego = context.prego;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _fg.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _fg.withValues(alpha: 0.13)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(TablerRegular.robot, size: 20, color: _fg.withValues(alpha: 0.8)),
              const SizedBox(width: 10),
              Text(developer.agentName, style: prego.textTheme.textMd.medium.copyWith(color: _fg)),
              Text(
                "  ·  Agent · ${developer.agentWhere}",
                style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.5)),
              ),
              const Spacer(),
              Text("Starting", style: prego.textTheme.textSm.medium.copyWith(color: _fg.withValues(alpha: 0.6))),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            developer.agentTask,
            style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.6)),
          ),
        ],
      ),
    );
  }

  /// Round 3's A5: with no AI ready, the picker led with one recommended
  /// install (OpenCode), and a line for Claude Code users.
  Widget _noAi(BuildContext context) {
    final prego = context.prego;
    final head = prego.textTheme.displayXs.medium.copyWith(color: _fg, letterSpacing: -0.4, height: 1.25);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text("MEET SESORI", style: _label(context)),
        const SizedBox(height: 12),
        Text("No AI is ready on Studio Mac yet.", style: head),
        const SizedBox(height: 8),
        Text(
          "Sesori needs an AI on your computer to think with. Start with the free one; you can add others later.",
          style: prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.6)),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: BoxDecoration(
            color: _fg.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const PregoBrandLogo(pluginId: "opencode", size: 26, color: null),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("OpenCode", style: prego.textTheme.textMd.medium.copyWith(color: _fg)),
                  Text(
                    "Recommended · free models",
                    style: prego.textTheme.textSm.regular.copyWith(color: _good.withValues(alpha: 0.85)),
                  ),
                ],
              ),
              const Spacer(),
              Text("Install", style: prego.textTheme.textMd.medium.copyWith(color: _fg)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          "Already use Claude Code? Sign in to it on the computer.",
          style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.5)),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text(
              "6 more you can add",
              style: prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.5)),
            ),
            const Spacer(),
            Icon(TablerRegular.chevron_right, size: 18, color: _fg.withValues(alpha: 0.4)),
          ],
        ),
      ],
    );
  }
}
