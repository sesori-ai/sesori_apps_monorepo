// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Round 3 presence lab: one presence direction, close up on Halo's
// background, running through every state on a fixed timeline (idle,
// listening, arrival, getting ready, speaking, success). It follows the
// system appearance, so the same build records dark and light mode.
//
//   flutter run -t lib/proto_first_run/presence_lab_main.dart \
//     --dart-define=PROTO_PRESENCE=lumen|ring|waves [--dart-define=PROTO_REDUCED=true]
//     [--dart-define=PROTO_GRID=true]   // a still contact sheet of all three
import "dart:math" as math;
import "dart:ui" as ui;

import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "presence.dart";
import "proto_kit.dart";

const _styleName = String.fromEnvironment("PROTO_PRESENCE", defaultValue: "ring");
const _forceReduced = bool.fromEnvironment("PROTO_REDUCED");
const _grid = bool.fromEnvironment("PROTO_GRID");

final _style = PresenceStyle.parse(_styleName);

/// The lab's beats, in seconds.
abstract final class _L {
  static const listen = 4.4;
  static const arrive = 7.6;
  static const ready = 9.6;
  static const readyFill = 9.9;
  static const readyDone = 12.1;
  static const speak = 12.6;
  static const success = 16.8;
  static const end = 19.4;
}

const _greeting = "Hi, I'm Sesori. I run AI agents on Studio Mac for you, and I bring you only what needs you.";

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
  late final List<ui.FragmentShader> _presences = List.generate(24, (_) => widget.shaders.presence.fragmentShader());
  double _t = 0;

  @override
  void initState() {
    super.initState();
    var loop = -1;
    _ticker = createTicker((elapsed) {
      final s = elapsed.inMilliseconds / 1000;
      final l = (s / _L.end).floor();
      if (l != loop) {
        loop = l;
        debugPrint("SESORI_STEP: loop $l");
      }
      setState(() => _t = s % _L.end);
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _field.dispose();
    for (final s in _presences) {
      s.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = _forceReduced || prefersReducedMotion(context);
    final light = Theme.of(context).brightness == Brightness.light;
    return Scaffold(
      backgroundColor: light ? Colors.white : Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: HaloField(shader: _field, light: light, t: reduced ? 7 : _t + 3),
          ),
          Positioned.fill(
            child: SafeArea(
              child: _grid
                  ? _Grid(shaders: _presences, light: light, t: _t)
                  : _Lab(shaders: _presences, light: light, t: _t, reduced: reduced),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- timeline

enum _State {
  idle("IDLE", "Sesori is here"),
  listening("LISTENING", "Listening for your computer"),
  arrival("ARRIVAL", "Studio Mac is connected"),
  ready("GETTING READY", "Getting Sesori ready"),
  speaking("SPEAKING", ""),
  success("SUCCESS", "Learning in the background");

  const _State(this.label, this.caption);
  final String label;
  final String caption;
}

_State _stateAt(double t) {
  if (t < _L.listen) return _State.idle;
  if (t < _L.arrive) return _State.listening;
  if (t < _L.ready) return _State.arrival;
  if (t < _L.speak - 0.2) return _State.ready;
  if (t < _L.success) return _State.speaking;
  return _State.success;
}

/// The presence signals at [t] on the lab timeline.
PresenceSignals _signals(double t, {required bool reduced}) {
  final listen = window(t, _L.listen, _L.arrive + 0.5, fadeIn: 0.6, fadeOut: 0.6);
  final arrive =
      window(t, _L.arrive, _L.ready + 0.3, fadeIn: 0.4, fadeOut: 0.8) +
      window(t, _L.success, _L.end + 1, fadeIn: 0.4, fadeOut: 0.1);
  final progressOn = window(t, _L.ready, _L.speak, fadeIn: 0.4, fadeOut: 0.5);
  final progress = prog(t, _L.readyFill, _L.readyDone - _L.readyFill, curve: Curves.easeInOut);
  double since(double at) => t >= at && t < at + 1.8 ? t - at : -1;
  var ripple = -1.0;
  for (final at in [_L.arrive, _L.readyDone, _L.success]) {
    final s = since(at);
    if (s >= 0) ripple = s;
  }
  final flash = math.max(
    pulse(t, _L.arrive, length: 1.4),
    math.max(pulse(t, _L.success, length: 1.2), 0.5 * pulse(t, _L.readyDone, length: 1.0)),
  );
  final inhale = math.sin(math.pi * prog(t, _L.speak - 0.6, 0.6, curve: Curves.easeInOut));
  return PresenceSignals(
    ignite: reduced ? prog(t, 0, 0.3) : prog(t, 0.1, 1.4),
    listen: listen,
    arrive: arrive.clamp(0.0, 1.0),
    // Reduced motion: no pulses, but arrival and success still show as a held lift.
    flash: reduced ? 0.45 * arrive.clamp(0.0, 1.0) : math.max(flash, 0.35 * inhale),
    progress: progress,
    progressOn: progressOn,
    voice: reduced ? 0 : voice(text: _greeting, t: t, start: _L.speak),
    ripple: reduced ? -1 : ripple,
  );
}

class _Lab extends StatelessWidget {
  const _Lab({required this.shaders, required this.light, required this.t, required this.reduced});
  final List<ui.FragmentShader> shaders;
  final bool light;
  final double t;
  final bool reduced;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final ink = light ? const Color(0xFF141414) : Colors.white;
    final state = _stateAt(t);
    final pt = reduced ? 2.1 : t;
    final s = _signals(t, reduced: reduced);
    final label = prego.textTheme.textXs.medium.copyWith(color: ink.withValues(alpha: 0.46), letterSpacing: 1.8);
    final caption = state == _State.speaking
        ? (reduced ? _greeting : streamed(text: _greeting, t: t, start: _L.speak))
        : state.caption;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "${_style.title.toUpperCase()} · ${light ? "LIGHT" : "DARK"}${reduced ? " · REDUCED MOTION" : ""}",
            style: label,
          ),
          const Spacer(),
          SizedBox(
            height: 330,
            child: OverflowBox(
              maxWidth: 528,
              maxHeight: 528,
              child: Presence(shader: shaders[0], style: _style, light: light, t: pt, diameter: 132, signals: s),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(state.label, style: label),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 78,
            width: double.infinity,
            child: Text(
              caption,
              textAlign: TextAlign.center,
              style: prego.textTheme.textLg.regular.copyWith(color: ink.withValues(alpha: 0.86), height: 1.45),
            ),
          ),
          const Spacer(),
          // Scale check: the presence as it sits in the chat header, next to type.
          Container(height: 1, color: ink.withValues(alpha: 0.08)),
          const SizedBox(height: 14),
          Row(
            children: [
              SizedBox(
                width: 26,
                height: 26,
                child: OverflowBox(
                  maxWidth: 104,
                  maxHeight: 104,
                  child: Presence(shader: shaders[1], style: _style, light: light, t: pt, diameter: 26, signals: s),
                ),
              ),
              const SizedBox(width: 10),
              Text("Sesori", style: prego.textTheme.textMd.medium.copyWith(color: ink)),
              Text(
                "  ·  Studio Mac",
                style: prego.textTheme.textMd.regular.copyWith(color: ink.withValues(alpha: 0.42)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- still grid

/// All three directions in every state, frozen, for review and the
/// comparison sheet.
class _Grid extends StatelessWidget {
  const _Grid({required this.shaders, required this.light, required this.t});
  final List<ui.FragmentShader> shaders;
  final bool light;
  final double t;

  static const _at = {
    _State.idle: 3.0,
    _State.listening: 6.3,
    _State.arrival: 7.95,
    _State.ready: 11.0,
    _State.speaking: 13.42,
    _State.success: 17.05,
  };

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final ink = light ? const Color(0xFF141414) : Colors.white;
    final label = prego.textTheme.textXs.medium.copyWith(color: ink.withValues(alpha: 0.5), letterSpacing: 1.2);
    var k = 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 64),
              for (final style in PresenceStyle.values)
                Expanded(
                  child: Center(child: Text(style.title.toUpperCase(), style: label)),
                ),
            ],
          ),
          for (final entry in _at.entries)
            Expanded(
              child: Row(
                children: [
                  SizedBox(width: 64, child: Text(entry.key.label, style: label.copyWith(fontSize: 9))),
                  for (final style in PresenceStyle.values)
                    Expanded(
                      child: ClipRect(
                        child: OverflowBox(
                          maxWidth: 240,
                          maxHeight: 240,
                          child: Presence(
                            shader: shaders[k++],
                            style: style,
                            light: light,
                            t: entry.value,
                            diameter: 56,
                            signals: _signals(entry.value, reduced: false),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
