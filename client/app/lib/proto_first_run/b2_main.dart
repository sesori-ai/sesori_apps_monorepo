// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Round 2: the B2 opening ("open from what Sesori finds") as static storyboard
// frames for two personas, plus the model/mode chips mockup. Frames use
// today's light chat look, since only the first-run screens change style in
// the first 2.0 release.
//
//   flutter run -t lib/proto_first_run/b2_main.dart --dart-define=PROTO_FORM=phone|desktop
//
// The app steps through every frame and prints "SESORI_STEP: <name>" once a
// frame has settled, so a wrapper can screenshot it. "desktop" renders a
// 1440x900 canvas (and the chips mockup) scaled into the top of an iPad
// screen for cropping. All data is fixture data.
import "dart:async";

import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "proto_kit.dart";

const _form = String.fromEnvironment("PROTO_FORM", defaultValue: "phone");

enum _Frame { opening, scanRunning, tapped, working, output, findings }

enum _Chips { today, none, tucked }

class _Shot {
  const _Shot(this.name, this.build, {this.canvas});
  final String name;
  final Widget Function() build;

  /// Logical canvas size for wide shots, scaled to the device width.
  final Size? canvas;
}

List<_Shot> _shots() {
  final desktop = _form == "desktop";
  return [
    for (final persona in [developer, writer])
      for (final frame in _Frame.values)
        _Shot(
          "b2-${persona.id}-${desktop ? "desktop" : "phone"}-${frame.index + 1}",
          () => desktop ? _DesktopFrame(persona: persona, frame: frame) : _PhoneChat(persona: persona, frame: frame),
          canvas: desktop ? const Size(1440, 900) : null,
        ),
    if (desktop) _Shot("chips", () => const _ChipsMockup(), canvas: const Size(1600, 1000)),
  ];
}

void main() {
  runApp(const _App());
}

class _App extends StatelessWidget {
  const _App();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildPregoThemeData(brightness: Brightness.light),
      home: const _Player(),
    );
  }
}

class _Player extends StatefulWidget {
  const _Player();

  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  /// Every shot, and for wide canvases each of its four quarter tiles, so a
  /// narrow phone screen can still capture a sharp desktop-sized frame.
  final _list = [
    for (final shot in _shots())
      if (shot.canvas == null) (shot, -1) else for (var k = 0; k < 4; k++) (shot, k),
  ];
  var _i = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  void _schedule() {
    _timer = Timer(Duration(milliseconds: _i == 0 ? 3000 : 1500), () {
      final (shot, tile) = _list[_i];
      debugPrint("SESORI_STEP: ${shot.name}${tile < 0 ? "" : ".t$tile"}");
      _timer = Timer(const Duration(milliseconds: 900), () {
        if (_i + 1 >= _list.length) {
          debugPrint("SESORI_STEP: done");
          return;
        }
        setState(() => _i++);
        _schedule();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (shot, tile) = _list[_i];
    final canvas = shot.canvas;
    if (canvas == null || tile < 0) return shot.build();
    final screen = MediaQuery.sizeOf(context);
    final tileSize = Size(canvas.width / 2, canvas.height / 2);
    final shownHeight = screen.width * tileSize.height / tileSize.width;
    final top = (screen.height - shownHeight) / 2;
    if (_i == 0 || _list[_i - 1].$2 < 0) {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      debugPrint("SESORI_GEOM: top=${(top * dpr).round()} h=${(shownHeight * dpr).round()}");
    }
    return ColoredBox(
      color: Colors.black,
      child: Padding(
        padding: EdgeInsets.only(top: top),
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: screen.width,
            height: shownHeight,
            child: FittedBox(
              fit: BoxFit.fill,
              child: ClipRect(
                child: SizedBox.fromSize(
                  size: tileSize,
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: canvas.width,
                    maxWidth: canvas.width,
                    minHeight: canvas.height,
                    maxHeight: canvas.height,
                    child: Transform.translate(
                      offset: Offset(-(tile % 2) * tileSize.width, -(tile ~/ 2) * tileSize.height),
                      child: MediaQuery(
                        data: MediaQuery.of(
                          context,
                        ).copyWith(size: canvas, padding: EdgeInsets.zero, viewPadding: EdgeInsets.zero),
                        child: shot.build(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ================================================================ palette

abstract final class _C {
  static const bg = Color(0xFFF1F1F1);
  static const card = Colors.white;
  static const ink = Color(0xFF151517);
  static const ink2 = Color(0xFF5E5E66);
  static const ink3 = Color(0xFF9A9AA2);
  static const line = Color(0xFFE2E2E6);
  static const green = Color(0xFF12A15E);
  static const amber = Color(0xFFC77700);
  static const blue = Color(0xFF3E63DD);
  static const chosen = Color(0xFF18181B);
}

// ================================================================ chat pieces

class _ChatState {
  const _ChatState(this.persona, this.frame);
  final ProtoPersona persona;
  final _Frame frame;

  bool after(_Frame f) => frame.index >= f.index;

  int get scanRead => switch (frame) {
    _Frame.opening => 0,
    _Frame.scanRunning => 4,
    _Frame.tapped => (persona.scanTotal * 0.3).round(),
    _Frame.working => (persona.scanTotal * 0.6).round(),
    _Frame.output => (persona.scanTotal * 0.9).round(),
    _Frame.findings => persona.scanTotal,
  };
}

TextStyle _body(BuildContext c) => c.prego.textTheme.textMd.regular.copyWith(color: _C.ink, height: 1.5);
TextStyle _small(BuildContext c) => c.prego.textTheme.textSm.regular.copyWith(color: _C.ink2);

Widget _sesoriText(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.only(bottom: 14),
  child: Text(text, style: _body(context)),
);

Widget _card({required Widget child, EdgeInsets padding = const EdgeInsets.all(16), Color? border}) => Container(
  margin: const EdgeInsets.only(bottom: 14),
  padding: padding,
  decoration: BoxDecoration(
    color: _C.card,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: border ?? _C.line),
    boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 12, offset: Offset(0, 3))],
  ),
  child: child,
);

Widget _pillButton(BuildContext context, String label, {bool primary = false, bool faded = false, IconData? icon}) {
  final prego = context.prego;
  return Opacity(
    opacity: faded ? 0.38 : 1,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: primary ? _C.chosen : _C.card,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: primary ? _C.chosen : const Color(0xFFD5D5DA)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 15, color: primary ? Colors.white : _C.ink), const SizedBox(width: 6)],
          Text(label, style: prego.textTheme.textSm.medium.copyWith(color: primary ? Colors.white : _C.ink)),
        ],
      ),
    ),
  );
}

Widget _facts(BuildContext context, ProtoPersona p) => _card(
  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        "FOUND ON ${p.computer.toUpperCase()}",
        style: context.prego.textTheme.textXs.medium.copyWith(color: _C.ink3, letterSpacing: 1.2),
      ),
      const SizedBox(height: 6),
      for (final f in p.facts)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(f.icon, size: 17, color: f.tone == ProtoTone.warn ? _C.amber : _C.ink2),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  f.text,
                  style: context.prego.textTheme.textSm.regular.copyWith(
                    color: f.tone == ProtoTone.warn ? _C.amber : _C.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  ),
);

Widget _scanCard(BuildContext context, _ChatState s) {
  final prego = context.prego;
  final answered = s.after(_Frame.scanRunning);
  return _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.history_rounded, size: 18, color: _C.ink),
            const SizedBox(width: 8),
            Expanded(
              child: Text(s.persona.scanTitle, style: prego.textTheme.textMd.bold.copyWith(color: _C.ink)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(s.persona.scanBody, style: _small(context)),
        const SizedBox(height: 12),
        if (answered)
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, size: 18, color: _C.green),
              const SizedBox(width: 6),
              Text("You chose: $scanYes", style: prego.textTheme.textSm.medium.copyWith(color: _C.green)),
            ],
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [_pillButton(context, scanYes, primary: true), _pillButton(context, scanNo)],
          ),
      ],
    ),
  );
}

Widget _starters(BuildContext context, _ChatState s) {
  final tapped = s.after(_Frame.tapped);
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (i, label) in s.persona.starters.indexed)
          _pillButton(
            context,
            label,
            primary: tapped && i == 0,
            faded: tapped && i != 0,
            icon: i == 0 ? Icons.bolt_rounded : null,
          ),
        _pillButton(context, "Something else…", faded: tapped),
      ],
    ),
  );
}

Widget _userBubble(BuildContext context, String text) => Align(
  alignment: Alignment.centerRight,
  child: Container(
    margin: const EdgeInsets.only(bottom: 14, left: 60),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(color: const Color(0xFFE3E3E8), borderRadius: BorderRadius.circular(18)),
    child: Text(text, style: _body(context)),
  ),
);

Widget _agentCard(BuildContext context, _ChatState s, {bool compact = false}) {
  final prego = context.prego;
  final p = s.persona;
  final (status, color, busy) = switch (s.frame) {
    _Frame.tapped => ("Starting", _C.ink2, true),
    _Frame.working => ("Working · 1 min", _C.blue, true),
    _ => ("Reported back · 3 min", _C.green, false),
  };
  final stepsDone = switch (s.frame) {
    _Frame.tapped => 0,
    _Frame.working => 2,
    _ => 3,
  };
  return _card(
    border: s.frame == _Frame.working ? _C.blue.withValues(alpha: 0.35) : null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Color(0xFFEDEBFF), shape: BoxShape.circle),
              child: const Icon(Icons.smart_toy_outlined, size: 20, color: Color(0xFF5B4BDB)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.agentName, style: prego.textTheme.textMd.bold.copyWith(color: _C.ink)),
                  Text("Agent · ${p.agentWhere}", style: prego.textTheme.textXs.regular.copyWith(color: _C.ink2)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (busy)
                    SizedBox.square(
                      dimension: 11,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.6,
                        color: color,
                        value: s.frame == _Frame.working ? 0.66 : null,
                      ),
                    )
                  else
                    Icon(Icons.check_rounded, size: 13, color: color),
                  const SizedBox(width: 6),
                  Text(status, style: prego.textTheme.textXs.medium.copyWith(color: color)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(p.agentTask, style: _small(context)),
        if (!compact && s.after(_Frame.working)) ...[
          const SizedBox(height: 10),
          Container(height: 1, color: _C.line),
          const SizedBox(height: 8),
          for (final (i, step) in p.agentSteps.indexed)
            if (i <= stepsDone)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (i < stepsDone)
                      const Icon(Icons.check_rounded, size: 16, color: _C.green)
                    else
                      const Padding(
                        padding: EdgeInsets.all(2),
                        child: SizedBox.square(
                          dimension: 12,
                          child: CircularProgressIndicator(strokeWidth: 1.5, color: _C.blue),
                        ),
                      ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        step,
                        style: prego.textTheme.textSm.regular.copyWith(color: i < stepsDone ? _C.ink : _C.ink2),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ],
    ),
  );
}

Widget _output(BuildContext context, _ChatState s) {
  final prego = context.prego;
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.smart_toy_outlined, size: 14, color: Color(0xFF5B4BDB)),
            const SizedBox(width: 6),
            Text(
              "${s.persona.agentName} reported back",
              style: prego.textTheme.textXs.medium.copyWith(color: const Color(0xFF5B4BDB)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(s.persona.firstOutput, style: _body(context)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, a) in s.persona.outputActions.indexed) _pillButton(context, a, primary: i == 0),
          ],
        ),
      ],
    ),
  );
}

Widget _findings(BuildContext context, _ChatState s) {
  final prego = context.prego;
  final p = s.persona;
  return _card(
    border: _C.green.withValues(alpha: 0.35),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.auto_awesome_rounded, size: 18, color: _C.green),
            const SizedBox(width: 8),
            Expanded(
              child: Text(p.findingsTitle, style: prego.textTheme.textMd.bold.copyWith(color: _C.ink)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(p.findingsBody, style: prego.textTheme.textSm.regular.copyWith(color: _C.ink, height: 1.45)),
        const SizedBox(height: 10),
        Text("I SUGGEST", style: prego.textTheme.textXs.medium.copyWith(color: _C.ink3, letterSpacing: 1.2)),
        const SizedBox(height: 4),
        for (final sug in p.suggestions)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(Icons.event_repeat_rounded, size: 15, color: _C.ink2),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(sug, style: prego.textTheme.textSm.regular.copyWith(color: _C.ink)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final (i, a) in p.findingsActions.indexed) _pillButton(context, a, primary: i == 0)],
        ),
      ],
    ),
  );
}

/// The chat transcript for [s], oldest first.
List<Widget> _transcript(BuildContext context, _ChatState s, {required bool desktop}) {
  final p = s.persona;
  return [
    _sesoriText(context, p.greeting),
    _facts(context, p),
    _scanCard(context, s),
    if (s.after(_Frame.scanRunning)) ...[_sesoriText(context, p.afterScan), _starters(context, s)],
    if (s.after(_Frame.tapped)) ...[
      _userBubble(context, p.starters.first),
      _sesoriText(context, p.agentCreated),
      _agentCard(context, s, compact: desktop),
    ],
    if (s.after(_Frame.output)) _output(context, s),
    if (s.after(_Frame.findings)) _findings(context, s),
  ];
}

Widget _scanPill(BuildContext context, _ChatState s) {
  final prego = context.prego;
  final done = s.frame == _Frame.findings;
  return Container(
    padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
    decoration: BoxDecoration(
      color: _C.card,
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: done ? _C.green.withValues(alpha: 0.4) : _C.line),
      boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 10, offset: Offset(0, 2))],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (done)
          const Icon(Icons.check_circle_rounded, size: 15, color: _C.green)
        else
          SizedBox.square(
            dimension: 13,
            child: CircularProgressIndicator(
              value: s.scanRead / s.persona.scanTotal,
              strokeWidth: 1.8,
              color: _C.ink,
              backgroundColor: _C.line,
            ),
          ),
        const SizedBox(width: 8),
        Text(
          done
              ? "Learned from ${s.persona.scanTotal} past ${s.persona.id == "dev" ? "sessions" : "chats"}"
              : "Learning in the background · ${s.scanRead} of ${s.persona.scanTotal}",
          style: prego.textTheme.textXs.medium.copyWith(color: done ? _C.green : _C.ink),
        ),
      ],
    ),
  );
}

// ================================================================ composer

class _Composer extends StatelessWidget {
  const _Composer({required this.chips, this.showPopover = false});
  final _Chips chips;
  final bool showPopover;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    Widget chip(Widget leading, String a, String? b) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: const Color(0xFFD5D5DA)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          Text(a, style: prego.textTheme.textSm.medium.copyWith(color: _C.ink)),
          if (b != null) Text(" · $b", style: prego.textTheme.textSm.regular.copyWith(color: _C.ink2)),
          const SizedBox(width: 4),
          const Icon(Icons.unfold_more_rounded, size: 16, color: _C.ink2),
        ],
      ),
    );
    final round = BoxDecoration(
      shape: BoxShape.circle,
      color: _C.card,
      border: Border.all(color: const Color(0xFFD5D5DA)),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (chips == _Chips.today)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                chip(const SizedBox.shrink(), "test-oai", "Low"),
                const Spacer(),
                chip(
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(Icons.smart_toy_outlined, size: 16, color: _C.ink),
                  ),
                  "Build",
                  null,
                ),
              ],
            ),
          ),
        if (showPopover)
          Container(
            width: 250,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: _C.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _C.line),
              boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 24, offset: Offset(0, 8))],
            ),
            child: Column(
              children: [
                for (final (k, v) in [("Model", "test-oai · Low"), ("Mode", "Build")])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Row(
                      children: [
                        Text(k, style: prego.textTheme.textSm.regular.copyWith(color: _C.ink2)),
                        const Spacer(),
                        Text(v, style: prego.textTheme.textSm.medium.copyWith(color: _C.ink)),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right_rounded, size: 18, color: _C.ink3),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        Container(
          height: 56,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFFFAFAFA),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: const Color(0xFFD5D5DA)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: showPopover ? round.copyWith(color: const Color(0xFFE8E8EC)) : round,
                child: Icon(
                  chips == _Chips.tucked ? Icons.tune_rounded : Icons.chevron_right_rounded,
                  size: 20,
                  color: _C.ink,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text("Message Sesori…", style: prego.textTheme.textMd.regular.copyWith(color: _C.ink3)),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: round,
                child: const Icon(Icons.mic_none_rounded, size: 20, color: _C.ink),
              ),
              const SizedBox(width: 6),
              Container(
                width: 44,
                height: 44,
                decoration: round.copyWith(color: const Color(0xFFEDEDF0)),
                child: const Icon(Icons.arrow_upward_rounded, size: 20, color: _C.ink3),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ================================================================ phone

class _PhoneChat extends StatelessWidget {
  const _PhoneChat({required this.persona, required this.frame, this.chips = _Chips.tucked, this.showPopover = false});
  final ProtoPersona persona;
  final _Frame frame;
  final _Chips chips;
  final bool showPopover;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final s = _ChatState(persona, frame);
    final items = _transcript(context, s, desktop: false);
    Widget iconButton(IconData icon, {bool dot = false}) => Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _C.bg,
            boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2))],
          ),
          child: Icon(icon, size: 20, color: _C.ink),
        ),
        if (dot)
          const Positioned(
            right: 2,
            bottom: 2,
            child: CircleAvatar(radius: 4, backgroundColor: _C.green),
          ),
      ],
    );
    return Scaffold(
      backgroundColor: _C.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  Text("Sesori", style: prego.textTheme.textXl.bold.copyWith(color: _C.ink)),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: _C.ink2),
                  const Spacer(),
                  iconButton(TablerRegular.users),
                  const SizedBox(width: 8),
                  iconButton(TablerRegular.calendar),
                  const SizedBox(width: 8),
                  iconButton(TablerRegular.device_laptop, dot: true),
                  const SizedBox(width: 8),
                  iconButton(TablerRegular.settings),
                ],
              ),
            ),
            if (frame != _Frame.opening)
              Padding(padding: const EdgeInsets.only(top: 6, bottom: 2), child: _scanPill(context, s)),
            Expanded(
              child: ShaderMask(
                shaderCallback: (r) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black],
                  stops: [0.0, 0.06],
                ).createShader(r),
                blendMode: BlendMode.dstIn,
                child: ListView(
                  reverse: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  children: items.reversed.toList(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
              child: _Composer(chips: chips, showPopover: showPopover),
            ),
            _bottomNav(context),
          ],
        ),
      ),
    );
  }

  Widget _bottomNav(BuildContext context) {
    final prego = context.prego;
    Widget tab(IconData icon, String label, {bool selected = false}) => Expanded(
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFDDDDE0) : null,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: selected ? _C.ink : _C.ink2),
            Text(label, style: prego.textTheme.textXs.medium.copyWith(color: selected ? _C.ink : _C.ink2)),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 90, 6),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7F8),
          borderRadius: BorderRadius.circular(99),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 3))],
        ),
        child: Row(
          children: [
            tab(Icons.chat_bubble_outline_rounded, "Chat", selected: true),
            tab(Icons.help_outline_rounded, "Questions"),
            tab(Icons.checklist_rounded, "To-dos"),
          ],
        ),
      ),
    );
  }
}

// ================================================================ desktop

class _DesktopFrame extends StatelessWidget {
  const _DesktopFrame({required this.persona, required this.frame});
  final ProtoPersona persona;
  final _Frame frame;

  @override
  Widget build(BuildContext context) {
    final s = _ChatState(persona, frame);
    return Scaffold(
      backgroundColor: _C.bg,
      body: Row(
        children: [
          _sidebar(context, s),
          Container(width: 1, color: _C.line),
          Expanded(child: _chat(context, s)),
          Container(width: 1, color: _C.line),
          SizedBox(width: 340, child: _background(context, s)),
        ],
      ),
    );
  }

  Widget _sidebar(BuildContext context, _ChatState s) {
    final prego = context.prego;
    Widget nav(IconData icon, String label, {bool selected = false, String? badge}) => Container(
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFE2E2E6) : null,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: _C.ink),
          const SizedBox(width: 10),
          Text(label, style: prego.textTheme.textSm.medium.copyWith(color: _C.ink)),
          const Spacer(),
          if (badge != null) Text(badge, style: prego.textTheme.textXs.medium.copyWith(color: _C.ink2)),
        ],
      ),
    );
    Widget section(String label) => Padding(
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 6),
      child: Text(label, style: prego.textTheme.textXs.medium.copyWith(color: _C.ink3, letterSpacing: 1.2)),
    );
    return Container(
      width: 248,
      color: const Color(0xFFE9E9EC),
      padding: const EdgeInsets.fromLTRB(12, 22, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text("Sesori", style: prego.textTheme.textXl.bold.copyWith(color: _C.ink)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
            child: Row(
              children: [
                const CircleAvatar(radius: 4, backgroundColor: _C.green),
                const SizedBox(width: 6),
                Text(s.persona.computer, style: prego.textTheme.textXs.medium.copyWith(color: _C.ink2)),
              ],
            ),
          ),
          nav(Icons.chat_bubble_outline_rounded, "Chat with Sesori", selected: true),
          nav(Icons.help_outline_rounded, "Questions"),
          nav(Icons.checklist_rounded, "To-dos"),
          section("AGENTS"),
          if (s.after(_Frame.tapped))
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.smart_toy_outlined, size: 18, color: Color(0xFF5B4BDB)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(s.persona.agentName, style: prego.textTheme.textSm.medium.copyWith(color: _C.ink)),
                  ),
                  CircleAvatar(
                    radius: 4,
                    backgroundColor: s.frame == _Frame.tapped || s.frame == _Frame.working ? _C.blue : _C.green,
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text("No agents yet", style: prego.textTheme.textSm.regular.copyWith(color: _C.ink3)),
            ),
          section("DUTIES"),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text("None yet", style: prego.textTheme.textSm.regular.copyWith(color: _C.ink3)),
          ),
        ],
      ),
    );
  }

  Widget _chat(BuildContext context, _ChatState s) {
    final prego = context.prego;
    final items = _transcript(context, s, desktop: true);
    return Column(
      children: [
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 28),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              Text("Sesori", style: prego.textTheme.textLg.bold.copyWith(color: _C.ink)),
              const SizedBox(width: 6),
              Text("· Main", style: prego.textTheme.textLg.regular.copyWith(color: _C.ink2)),
            ],
          ),
        ),
        Container(height: 1, color: _C.line),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ShaderMask(
                shaderCallback: (r) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black],
                  stops: [0.0, 0.06],
                ).createShader(r),
                blendMode: BlendMode.dstIn,
                child: ListView(
                  reverse: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 30, 24, 8),
                  children: items.reversed.toList(),
                ),
              ),
            ),
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: const Padding(
              padding: EdgeInsets.fromLTRB(24, 4, 24, 22),
              child: _Composer(chips: _Chips.tucked),
            ),
          ),
        ),
      ],
    );
  }

  Widget _background(BuildContext context, _ChatState s) {
    final prego = context.prego;
    final p = s.persona;
    final label = prego.textTheme.textXs.medium.copyWith(color: _C.ink3, letterSpacing: 1.2);
    final scanDone = s.frame == _Frame.findings;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("IN THE BACKGROUND", style: label),
          const SizedBox(height: 12),
          if (s.frame == _Frame.opening)
            Text(
              "Agents and background work show up here while you keep chatting.",
              style: prego.textTheme.textSm.regular.copyWith(color: _C.ink3),
            ),
          if (s.after(_Frame.scanRunning))
            _card(
              border: scanDone ? _C.green.withValues(alpha: 0.35) : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        scanDone ? Icons.check_circle_rounded : Icons.history_rounded,
                        size: 17,
                        color: scanDone ? _C.green : _C.ink,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        scanDone ? "Past ${p.id == "dev" ? "sessions" : "chats"} read" : "Learning from your past",
                        style: prego.textTheme.textSm.bold.copyWith(color: _C.ink),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: s.scanRead / p.scanTotal,
                      minHeight: 5,
                      color: scanDone ? _C.green : _C.ink,
                      backgroundColor: _C.line,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "${s.scanRead} of ${p.scanTotal} · last 35 days · stays on this computer",
                    style: prego.textTheme.textXs.regular.copyWith(color: _C.ink2),
                  ),
                  if (s.after(_Frame.tapped)) ...[
                    const SizedBox(height: 10),
                    Text("Seen so far", style: prego.textTheme.textXs.medium.copyWith(color: _C.ink3)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final f in p.scanFoundSoFar.take(s.frame.index - 1))
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: _C.bg, borderRadius: BorderRadius.circular(99)),
                            child: Text(f, style: prego.textTheme.textXs.medium.copyWith(color: _C.ink)),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          if (s.after(_Frame.tapped)) _agentCard(context, s),
        ],
      ),
    );
  }
}

// ================================================================ chips mockup

class _ChipsMockup extends StatelessWidget {
  const _ChipsMockup();

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    Widget column(String title, String note, Widget phone) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: prego.textTheme.textLg.bold.copyWith(color: _C.ink)),
        Text(note, style: prego.textTheme.textSm.regular.copyWith(color: _C.ink2)),
        const SizedBox(height: 12),
        Container(
          width: 466,
          height: 678,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFCFCFD4), width: 1.5),
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(size: const Size(466, 678), padding: const EdgeInsets.only(top: 6)),
            child: phone,
          ),
        ),
      ],
    );
    return Material(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(40, 120, 40, 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            column(
              "A · As today",
              "Model and mode chips always above the box",
              const _PhoneChat(persona: developer, frame: _Frame.opening, chips: _Chips.today),
            ),
            column(
              "B · Without them",
              "Sesori picks; change it in Settings",
              const _PhoneChat(persona: developer, frame: _Frame.opening, chips: _Chips.none),
            ),
            column(
              "C · Tucked away",
              "A small control opens them (shown open)",
              const _PhoneChat(persona: developer, frame: _Frame.opening, chips: _Chips.tucked, showPopover: true),
            ),
          ],
        ),
      ),
    );
  }
}
