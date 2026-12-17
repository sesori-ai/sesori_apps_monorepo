// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Round 5: the first-run "which AI tool" moment. Round 4 showed two cards side
// by side when the computer has no AI tool. This round keeps the left card as
// the best pick, splits the right column into OpenCode (free) and "Other
// options", and covers what Sesori shows when a tool is already there:
//   (i)   nothing usable: the base layout;
//   (ii)  Claude Code found but signed out: its card asks to sign in;
//   (iii) one tool ready: it is the default, with one primary action;
//   (iv)  several ready: pick one.
// "Other options" opens a bottom sheet on the phone and an anchor menu on
// desktop, never a full page.
//
//   flutter run -t lib/proto_first_run/no_ai_v5_main.dart --dart-define=PROTO_MODE=gallery
//
// "gallery" steps through the phone scenes and prints a SESORI_SHOT marker for
// the capture script. Desktop frames come from
// test/proto_first_run/no_ai_v5_desktop_test.dart. All data is fixture data.
import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "presence.dart";

// ---------------------------------------------------------------- palette

var _light = false;

Color get _fg => _light ? const Color(0xFF141414) : const Color(0xFFFFFFFF);
Color get _onFg => _light ? const Color(0xFFFFFFFF) : const Color(0xFF111111);
Color get _surface => _light ? const Color(0xFFFCFCFC) : const Color(0xFF141414);
Color get _raised => _light ? const Color(0xFFFFFFFF) : const Color(0xFF1E1E1E);
Color get _warn => _light ? const Color(0xFFB86E00) : const Color(0xFFF5B454);
Color get _good => _light ? const Color(0xFF14935F) : const Color(0xFF7FE3B0);

// ---------------------------------------------------------------- fixtures

/// What Sesori found on the computer when the opening starts.
enum NoAiCase { nothing, signedOut, oneReady, severalReady }

enum MockLayout { phone, desktop }

enum _Setup { ready, signIn, install }

class _Tool {
  const _Tool({required this.id, required this.name, required this.setup, this.uses = ""});
  final String id;
  final String name;
  final _Setup setup;

  /// What the tool runs on, said in the user's terms.
  final String uses;
}

const _computer = "Studio Mac";

const _tail = [
  _Tool(id: "cursor", name: "Cursor", setup: _Setup.install),
  _Tool(id: "copilot", name: "GitHub Copilot", setup: _Setup.install),
  _Tool(id: "pi", name: "Pi", setup: _Setup.install),
  _Tool(id: "hermes", name: "Hermes Agent", setup: _Setup.install),
  _Tool(id: "grok", name: "Grok Build", setup: _Setup.install),
];

/// Everything "Other options" lists for [c]: the tools not already on a card.
List<_Tool> _others(NoAiCase c) => switch (c) {
  NoAiCase.nothing || NoAiCase.signedOut => [
    if (c == NoAiCase.signedOut) const _Tool(id: "codex", name: "Codex", setup: _Setup.install),
    ..._tail,
  ],
  NoAiCase.oneReady => const [
    _Tool(id: "codex", name: "Codex", setup: _Setup.signIn),
    _Tool(id: "opencode", name: "OpenCode", setup: _Setup.install, uses: "Free models"),
    ..._tail,
  ],
  NoAiCase.severalReady => _tail,
};

const _ready = [
  _Tool(id: "claude", name: "Claude Code", setup: _Setup.ready, uses: "Your Claude plan"),
  _Tool(id: "codex", name: "Codex", setup: _Setup.ready, uses: "Your ChatGPT plan"),
  _Tool(id: "opencode", name: "OpenCode", setup: _Setup.ready, uses: "Free models"),
];

({String found, String offer}) _copy(NoAiCase c) => switch (c) {
  NoAiCase.nothing => (
    found: "$_computer is connected. To work there, I need an AI tool on it.",
    offer: "Pick one to set up. You can add others later.",
  ),
  NoAiCase.signedOut => (
    found: "Claude Code is on $_computer, but it isn't signed in.",
    offer: "Sign in to use your Claude plan, or pick another tool.",
  ),
  NoAiCase.oneReady => (
    found: "Claude Code is ready on $_computer.",
    offer: "I'll use it for your work. You can add more tools anytime.",
  ),
  NoAiCase.severalReady => (
    found: "Claude Code, Codex and OpenCode are ready on $_computer.",
    offer: "Which one should I use first? You can switch anytime.",
  ),
};

// ---------------------------------------------------------------- gallery

class _Scene {
  const _Scene(this.name, this.c, {this.open = false});
  final String name;
  final NoAiCase c;
  final bool open;
}

const _scenes = [
  _Scene("r5-1-nothing", NoAiCase.nothing),
  _Scene("r5-2-signed-out", NoAiCase.signedOut),
  _Scene("r5-3-one-ready", NoAiCase.oneReady),
  _Scene("r5-4-several-ready", NoAiCase.severalReady),
  _Scene("r5-5-nothing-sheet", NoAiCase.nothing, open: true),
  _Scene("r5-6-one-ready-sheet", NoAiCase.oneReady, open: true),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final shaders = await ProtoShaders.load();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildPregoThemeData(brightness: Brightness.light),
      darkTheme: buildPregoThemeData(brightness: Brightness.dark),
      home: _Gallery(shaders: shaders),
    ),
  );
}

class _Gallery extends StatefulWidget {
  const _Gallery({required this.shaders});
  final ProtoShaders shaders;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> with SingleTickerProviderStateMixin {
  static const _hold = 2.4;
  late final Ticker _ticker;
  int _scene = 0;

  @override
  void initState() {
    super.initState();
    var shot = -1;
    _ticker = createTicker((elapsed) {
      final s = elapsed.inMilliseconds / 1000;
      final i = (s / _hold).floor();
      final idx = i % _scenes.length;
      if (i != shot && s - i * _hold > 1.4) {
        shot = i;
        debugPrint("SESORI_SHOT: ${_scenes[idx].name} pass ${i ~/ _scenes.length}");
      }
      if (idx != _scene) setState(() => _scene = idx);
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = _scenes[_scene];
    return NoAiMock(
      key: ValueKey(_scene),
      shaders: widget.shaders,
      c: scene.c,
      layout: MockLayout.phone,
      otherOpen: scene.open,
    );
  }
}

// ---------------------------------------------------------------- the mock

/// One frozen, settled frame of the opening for [c].
class NoAiMock extends StatelessWidget {
  const NoAiMock({
    super.key,
    required this.shaders,
    required this.c,
    required this.layout,
    this.otherOpen = false,
  });

  final ProtoShaders shaders;
  final NoAiCase c;
  final MockLayout layout;

  /// "Other options" opened: the sheet on phone, the anchor menu on desktop.
  final bool otherOpen;

  bool get _desktop => layout == MockLayout.desktop;

  @override
  Widget build(BuildContext context) {
    _light = Theme.of(context).brightness == Brightness.light;
    final link = LayerLink();
    final body = _desktop
        ? Center(
            child: SizedBox(
              width: 600,
              child: _content(context, link: link),
            ),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: _content(context, link: link),
          );
    return Scaffold(
      backgroundColor: _surface,
      body: Stack(
        children: [
          Positioned.fill(child: SafeArea(left: false, right: false, child: body)),
          if (_desktop) _desktopTitle(context),
          if (otherOpen && _desktop)
            Positioned(
              left: 0,
              top: 0,
              child: CompositedTransformFollower(
                link: link,
                targetAnchor: Alignment.bottomRight,
                followerAnchor: Alignment.topRight,
                offset: const Offset(0, 8),
                child: _menu(context),
              ),
            ),
          if (otherOpen && !_desktop) ...[
            Positioned.fill(
              child: ColoredBox(color: Colors.black.withValues(alpha: _light ? 0.32 : 0.55)),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: _sheet(context)),
          ],
        ],
      ),
    );
  }

  Widget _desktopTitle(BuildContext context) {
    final prego = context.prego;
    return Positioned(
      left: 24,
      top: 18,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: "Sesori",
              style: prego.textTheme.textMd.medium.copyWith(color: _fg),
            ),
            TextSpan(
              text: "  ·  $_computer",
              style: prego.textTheme.textMd.regular.copyWith(color: _fg.withValues(alpha: 0.42)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, {required LayerLink link}) {
    final prego = context.prego;
    final copy = _copy(c);
    final ring = _desktop ? 72.0 : 60.0;
    return Column(
      children: [
        SizedBox(height: _desktop ? 56 : 26),
        SizedBox.square(
          dimension: ring,
          child: OverflowBox(
            maxWidth: ring * 4,
            maxHeight: ring * 4,
            child: IgnorePointer(
              child: _Ring(shaders: shaders, diameter: ring),
            ),
          ),
        ),
        SizedBox(height: _desktop ? 30 : 24),
        Text(
          "Hi, I'm Sesori.",
          textAlign: TextAlign.center,
          style: prego.textTheme.displayXs.medium.copyWith(color: _fg, letterSpacing: -0.4),
        ),
        const SizedBox(height: 10),
        Text(
          copy.found,
          textAlign: TextAlign.center,
          style: prego.textTheme.textLg.regular.copyWith(color: _fg.withValues(alpha: 0.52), height: 1.4),
        ),
        const SizedBox(height: 10),
        Text(
          copy.offer,
          textAlign: TextAlign.center,
          style: prego.textTheme.textLg.medium.copyWith(color: _fg.withValues(alpha: 0.94), height: 1.4),
        ),
        SizedBox(height: _desktop ? 30 : 22),
        switch (c) {
          NoAiCase.nothing || NoAiCase.signedOut => _grid(context, link: link),
          NoAiCase.oneReady => _oneReady(context, link: link),
          NoAiCase.severalReady => _severalReady(context, link: link),
        },
      ],
    );
  }

  // -------------------------------------------------------------- cases i, ii

  Widget _grid(BuildContext context, {required LayerLink link}) {
    final prego = context.prego;
    return Column(
      children: [
        SizedBox(
          height: _desktop ? 248 : 262,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: c == NoAiCase.signedOut ? _signInCard(context) : _bestCard(context)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _openCodeCard(context)),
                    const SizedBox(height: 10),
                    Expanded(
                      child: CompositedTransformTarget(link: link, child: _otherCard(context)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          "Anything you pick installs on $_computer from here.",
          textAlign: TextAlign.center,
          style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.45)),
        ),
      ],
    );
  }

  Widget _card({required Widget child, bool lifted = false, bool active = false}) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: lifted ? _fg.withValues(alpha: _light ? 0.04 : 0.065) : _fg.withValues(alpha: _light ? 0.02 : 0.035),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _fg.withValues(alpha: active ? 0.4 : (lifted ? 0.18 : 0.11))),
    ),
    child: child,
  );

  Widget _label(BuildContext context, String text) => Text(
    text,
    style: context.prego.textTheme.textXs.medium.copyWith(color: _fg.withValues(alpha: 0.5), letterSpacing: 1.3),
  );

  Widget _pill(BuildContext context, String text, {bool wide = false}) => Container(
    height: wide ? 50 : 40,
    width: wide ? double.infinity : null,
    padding: const EdgeInsets.symmetric(horizontal: 18),
    alignment: Alignment.center,
    decoration: BoxDecoration(color: _fg, borderRadius: BorderRadius.circular(99)),
    child: Text(
      text,
      style: (wide ? context.prego.textTheme.textMd : context.prego.textTheme.textSm).medium.copyWith(color: _onFg),
    ),
  );

  Widget _link(BuildContext context, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(text, style: context.prego.textTheme.textSm.medium.copyWith(color: _fg)),
      const SizedBox(width: 2),
      Icon(TablerRegular.chevron_right, size: 15, color: _fg.withValues(alpha: 0.6)),
    ],
  );

  Widget _bestCard(BuildContext context) {
    final prego = context.prego;
    return _card(
      lifted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(context, "BEST EXPERIENCE"),
          const SizedBox(height: 14),
          const Row(
            children: [
              PregoBrandLogo(pluginId: "claude", size: 26, color: null),
              SizedBox(width: 8),
              PregoBrandLogo(pluginId: "codex", size: 26, color: null),
            ],
          ),
          const SizedBox(height: 12),
          Text("Claude Code or Codex", style: prego.textTheme.textMd.medium.copyWith(color: _fg)),
          const SizedBox(height: 4),
          Text(
            "Uses your Claude or ChatGPT plan.",
            style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.6)),
          ),
          const Spacer(),
          Align(alignment: Alignment.centerLeft, child: _pill(context, "Set up")),
        ],
      ),
    );
  }

  Widget _signInCard(BuildContext context) {
    final prego = context.prego;
    return _card(
      lifted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(context, "FOUND"),
          const SizedBox(height: 14),
          const PregoBrandLogo(pluginId: "claude", size: 26, color: null),
          const SizedBox(height: 12),
          Text("Claude Code", style: prego.textTheme.textMd.medium.copyWith(color: _fg)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: _warn),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Installed. Sign in with your Claude account.",
                  style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.6)),
                ),
              ),
            ],
          ),
          const Spacer(),
          Align(alignment: Alignment.centerLeft, child: _pill(context, "Sign in")),
        ],
      ),
    );
  }

  Widget _openCodeCard(BuildContext context) {
    final prego = context.prego;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const PregoBrandLogo(pluginId: "opencode", size: 20, color: null),
              const SizedBox(width: 8),
              Expanded(
                child: Text("OpenCode", style: prego.textTheme.textMd.medium.copyWith(color: _fg)),
              ),
              // The phone card is too narrow for the tag; the line below says it.
              if (_desktop) _label(context, "FREE"),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            "Free models, no account needed.",
            style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.6)),
          ),
          const Spacer(),
          _link(context, "Set up"),
        ],
      ),
    );
  }

  /// Small overlapping marks of the tools behind "Other options".
  Widget _logoStack(List<_Tool> tools, {double size = 18}) {
    final shown = tools.take(4).toList();
    final step = size + 6;
    return SizedBox(
      width: step * shown.length + 8,
      height: size + 10,
      child: Stack(
        children: [
          for (final (i, t) in shown.indexed)
            Positioned(
              left: i * step,
              child: Container(
                width: size + 10,
                height: size + 10,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _raised,
                  border: Border.all(color: _fg.withValues(alpha: 0.12)),
                ),
                child: PregoBrandLogo(pluginId: t.id, size: size * 0.78, color: _fg),
              ),
            ),
        ],
      ),
    );
  }

  Widget _otherCard(BuildContext context) {
    final prego = context.prego;
    final others = _others(c);
    return _card(
      active: otherOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _logoStack(others),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Text("Other options", style: prego.textTheme.textMd.medium.copyWith(color: _fg)),
              ),
              Icon(
                _desktop ? TablerRegular.chevron_down : TablerRegular.chevron_up,
                size: 16,
                color: _fg.withValues(alpha: 0.55),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            "${others.length} more AI tools",
            style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.6)),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- case iii

  Widget _oneReady(BuildContext context, {required LayerLink link}) {
    final prego = context.prego;
    return Column(
      children: [
        _card(
          lifted: true,
          child: Column(
            children: [
              Row(
                children: [
                  const PregoBrandLogo(pluginId: "claude", size: 30, color: null),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Claude Code", style: prego.textTheme.textLg.medium.copyWith(color: _fg)),
                        const SizedBox(height: 2),
                        _readyLine(context, "Ready · uses your Claude plan"),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _pill(context, "Use Claude Code", wide: true),
            ],
          ),
        ),
        const SizedBox(height: 8),
        CompositedTransformTarget(link: link, child: _otherRow(context)),
      ],
    );
  }

  Widget _readyLine(BuildContext context, String text) => Row(
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(shape: BoxShape.circle, color: _good),
      ),
      const SizedBox(width: 7),
      Text(text, style: context.prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.6))),
    ],
  );

  /// The quiet "Other options" line under a ready tool.
  Widget _otherRow(BuildContext context) {
    final prego = context.prego;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: otherOpen ? _fg.withValues(alpha: 0.07) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _logoStack(_others(c), size: 14),
          const SizedBox(width: 6),
          Text("Other options", style: prego.textTheme.textSm.medium.copyWith(color: _fg.withValues(alpha: 0.7))),
          const SizedBox(width: 2),
          Icon(
            _desktop ? TablerRegular.chevron_down : TablerRegular.chevron_up,
            size: 15,
            color: _fg.withValues(alpha: 0.45),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- case iv

  Widget _severalReady(BuildContext context, {required LayerLink link}) {
    final prego = context.prego;
    return Column(
      children: [
        _card(
          child: Column(
            children: [
              for (final (i, t) in _ready.indexed) ...[
                if (i > 0) Divider(height: 1, color: _fg.withValues(alpha: 0.08)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      _radio(selected: i == 0),
                      const SizedBox(width: 12),
                      PregoBrandLogo(pluginId: t.id, size: 24, color: null),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.name, style: prego.textTheme.textMd.medium.copyWith(color: _fg)),
                            Text(
                              t.uses,
                              style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.55)),
                            ),
                          ],
                        ),
                      ),
                      if (i == 0) _label(context, "BEST"),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        _pill(context, "Use Claude Code", wide: true),
        const SizedBox(height: 6),
        CompositedTransformTarget(link: link, child: _otherRow(context)),
      ],
    );
  }

  Widget _radio({required bool selected}) => Container(
    width: 20,
    height: 20,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: _fg.withValues(alpha: selected ? 0.9 : 0.3), width: 1.5),
    ),
    child: selected
        ? DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: _fg),
          )
        : null,
  );

  // -------------------------------------------------------------- other options

  Widget _toolRow(BuildContext context, _Tool t) {
    final prego = context.prego;
    final (status, statusColor) = switch (t.setup) {
      _Setup.ready => ("Ready", _good),
      _Setup.signIn => ("Installed · needs sign-in", _warn),
      _Setup.install => (t.uses.isEmpty ? "Not installed" : "${t.uses} · not installed", _fg.withValues(alpha: 0.5)),
    };
    return Padding(
      padding: EdgeInsets.symmetric(vertical: _desktop ? 5 : 9),
      child: Row(
        children: [
          PregoBrandLogo(pluginId: t.id, size: _desktop ? 22 : 24, color: _fg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.name, style: prego.textTheme.textMd.medium.copyWith(color: _fg)),
                Text(status, style: prego.textTheme.textSm.regular.copyWith(color: statusColor)),
              ],
            ),
          ),
          switch (t.setup) {
            _Setup.ready => Icon(TablerRegular.check, size: 18, color: _good),
            _Setup.signIn => _smallAction(context, "Sign in", strong: true),
            _Setup.install => _smallAction(context, "Install"),
          },
        ],
      ),
    );
  }

  Widget _smallAction(BuildContext context, String text, {bool strong = false}) => Container(
    height: 32,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: strong ? _fg : null,
      borderRadius: BorderRadius.circular(99),
      border: strong ? null : Border.all(color: _fg.withValues(alpha: 0.18)),
    ),
    child: Text(
      text,
      style: context.prego.textTheme.textSm.medium.copyWith(color: strong ? _onFg : _fg),
    ),
  );

  Widget _otherHeader(BuildContext context) {
    final prego = context.prego;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Other AI tools", style: prego.textTheme.textLg.medium.copyWith(color: _fg)),
        const SizedBox(height: 2),
        Text(
          "Sesori sets up any of these on $_computer.",
          style: prego.textTheme.textSm.regular.copyWith(color: _fg.withValues(alpha: 0.55)),
        ),
      ],
    );
  }

  Widget _sheet(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(22, 10, 22, bottom + 8),
      decoration: BoxDecoration(
        color: _raised,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 5,
              decoration: BoxDecoration(
                color: _fg.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _otherHeader(context),
          const SizedBox(height: 8),
          for (final t in _others(c)) _toolRow(context, t),
        ],
      ),
    );
  }

  Widget _menu(BuildContext context) => Container(
    width: 340,
    padding: const EdgeInsets.fromLTRB(18, 16, 14, 8),
    decoration: BoxDecoration(
      color: _raised,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _fg.withValues(alpha: 0.10)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: _light ? 0.14 : 0.5),
          blurRadius: 30,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _otherHeader(context),
        const SizedBox(height: 6),
        for (final t in _others(c)) _toolRow(context, t),
      ],
    ),
  );
}

/// Owns one presence shader: the settled ring, still.
class _Ring extends StatefulWidget {
  const _Ring({required this.shaders, required this.diameter});
  final ProtoShaders shaders;
  final double diameter;

  @override
  State<_Ring> createState() => _RingState();
}

class _RingState extends State<_Ring> {
  late final _shader = widget.shaders.presence.fragmentShader();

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
    t: 9.4,
    diameter: widget.diameter,
    signals: const PresenceSignals(),
  );
}
