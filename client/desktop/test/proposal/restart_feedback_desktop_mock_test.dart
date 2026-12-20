// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Desktop stills for "Restart to update" feedback: what the window shows today
// after the click, and three proposed options. The title line is a stand-in
// laid out like DesktopTitleLineControls (computer button, then the restart
// button in the same metrics and text style as _RestartToUpdateButton); the
// page is Settings › Desktop updates built from the real PregoGroupedRows and
// PregoGroupedRow, PregoInlineAlertsNotifications and PregoActivityIndicator,
// rendered with the real desktop theme and fonts. All new wording is a draft.
//
// Run from client/desktop:
//   flutter test test/proposal/restart_feedback_desktop_mock_test.dart
// PNGs land in /tmp/restart-feedback-mocks/ at 2x.
import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

const _computer = "Studio Mac";
const _version = "2.0.1";

/// How the title line's restart button looks in one still.
enum TitleButton() {
  /// Today's "Restart to update" in the brand colour.
  ready,

  /// Today after the click: the same label, greyed.
  greyed,

  /// A spinner and a label naming what happens.
  busy,

  /// Gone: the window runs the new version.
  none,
}

/// Where a step of the restart is.
enum StepState() {
  done,
  active,
  pending,
}

class const RestartStep({required final String label, required final StepState state, final String? detail});

/// One still of the window.
class const DesktopFrame({
  required final TitleButton button,
  final String buttonLabel = "Restart to update",

  /// A tooltip under the button, as a second click shows it.
  final String? tooltip,

  /// The connection pill or a banner at the top of the page.
  final Widget? banner,

  /// The Settings row's look.
  required final String rowTitle,
  required final String rowSubtitle,
  final bool rowBusy = false,

  /// Option C's progress card over the dimmed window.
  final List<RestartStep>? overlaySteps,
  final String overlayTitle = "Restarting to update",
  final Widget? overlayNotice,
});

class const _Window({required final DesktopFrame frame}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    final banner = frame.banner;
    final overlaySteps = frame.overlaySteps;
    final tooltip = frame.tooltip;
    return ColoredBox(
      color: colors.bgSecondary,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 52, child: _TitleLine(frame: frame)),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 240, child: const _Sidebar()),
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(0, 0, PregoSpacing.md, PregoSpacing.md),
                        decoration: BoxDecoration(
                          color: colors.bgSurface1,
                          borderRadius: BorderRadius.circular(PregoRadius.xl),
                          border: Border.all(color: colors.borderSecondary),
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 560),
                            child: ListView(
                              padding: const EdgeInsets.symmetric(vertical: PregoSpacing.x3l),
                              children: [
                                if (banner != null) ...[banner, const SizedBox(height: PregoSpacing.x2l)],
                                Text("Settings", style: prego.textTheme.displayXs.bold),
                                const SizedBox(height: PregoSpacing.x2l),
                                Text(
                                  "Desktop updates",
                                  style: prego.textTheme.textSm.medium.copyWith(color: colors.textTertiary),
                                ),
                                const SizedBox(height: PregoSpacing.md),
                                PregoGroupedRows(
                                  children: [
                                    PregoGroupedRow(
                                      iconDot: null,
                                      icon: TablerRegular.rotate_clockwise,
                                      busy: frame.rowBusy,
                                      title: Text(frame.rowTitle),
                                      subtitle: Text(frame.rowSubtitle),
                                      onTap: () {},
                                    ),
                                    PregoGroupedRow(
                                      iconDot: null,
                                      icon: TablerRegular.refresh,
                                      title: const Text("Automatic updates"),
                                      subtitle: const Text("Look for new versions in the background."),
                                      trailing: Switch(value: true, onChanged: (_) {}),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (tooltip != null)
            Positioned(
              left: 300,
              top: 44,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.md, vertical: PregoSpacing.sm),
                decoration: BoxDecoration(
                  color: const Color(0xFF333333),
                  borderRadius: BorderRadius.circular(PregoRadius.sm),
                ),
                child: Text(tooltip, style: prego.textTheme.textXs.medium.copyWith(color: Colors.white)),
              ),
            ),
          if (overlaySteps != null) ...[
            const Positioned.fill(child: ColoredBox(color: Color(0x66000000))),
            Center(
              child: _ProgressCard(frame: frame, steps: overlaySteps),
            ),
          ],
        ],
      ),
    );
  }
}

class const _TitleLine({required final DesktopFrame frame}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    final locked = frame.button == TitleButton.greyed;
    final busy = frame.button == TitleButton.busy;
    final style = prego.textTheme.textSm.medium.copyWith(
      color: locked || busy ? colors.textTertiary : colors.textBrandSecondary,
    );
    return Row(
      children: [
        const SizedBox(width: PregoSpacing.xl),
        // Stand-ins for the traffic lights.
        for (final color in const [Color(0xFFFF5F57), Color(0xFFFEBC2E), Color(0xFF28C840)])
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        const SizedBox(width: PregoSpacing.x3l),
        Icon(TablerLight.device_laptop, size: 16, color: colors.fgSecondary),
        const SizedBox(width: PregoSpacing.sm),
        Text(_computer, style: prego.textTheme.textSm.medium.copyWith(color: colors.textSecondary)),
        const SizedBox(width: PregoSpacing.lg),
        if (frame.button != TitleButton.none)
          Row(
            spacing: PregoSpacing.sm,
            children: [
              if (busy)
                const SizedBox.square(dimension: 16, child: FittedBox(child: PregoActivityIndicator(color: null)))
              else
                Icon(TablerLight.rotate_clockwise, size: 16, color: style.color),
              Text(frame.buttonLabel, style: style),
            ],
          ),
        const Spacer(),
        Icon(TablerLight.settings, size: 16, color: colors.fgSecondary),
        const SizedBox(width: PregoSpacing.xl),
      ],
    );
  }
}

class const _Sidebar() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final style = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return Padding(
      padding: const EdgeInsets.all(PregoSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: PregoSpacing.lg,
        children: [
          for (final label in const ["Sesori", "Inbox", "Agents", "Projects", "Settings"]) Text(label, style: style),
        ],
      ),
    );
  }
}

class const _ProgressCard({required final DesktopFrame frame, required final List<RestartStep> steps})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    final notice = frame.overlayNotice;
    return Container(
      width: 420,
      padding: const EdgeInsets.all(PregoSpacing.x2l),
      decoration: BoxDecoration(
        color: colors.bgSurface1,
        borderRadius: BorderRadius.circular(PregoRadius.xl),
        border: Border.all(color: colors.borderSecondary),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PregoSpacing.xl,
        children: [
          Text(frame.overlayTitle, style: prego.textTheme.textLg.bold),
          for (final step in steps)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: PregoSpacing.md,
              children: [
                SizedBox.square(
                  dimension: 18,
                  child: switch (step.state) {
                    StepState.done => Icon(TablerSolid.circle_check, size: 18, color: colors.fgSuccessPrimary),
                    StepState.active => const FittedBox(child: PregoActivityIndicator(color: null)),
                    StepState.pending => Icon(TablerRegular.circle_dashed, size: 18, color: colors.fgQuaternary),
                  },
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: PregoSpacing.xxs,
                    children: [
                      Text(
                        step.label,
                        style: switch (step.state) {
                          StepState.active => prego.textTheme.textSm.medium.copyWith(color: colors.textPrimary),
                          StepState.done => prego.textTheme.textSm.regular.copyWith(color: colors.textSecondary),
                          StepState.pending => prego.textTheme.textSm.regular.copyWith(color: colors.textQuaternary),
                        },
                      ),
                      if (step.detail case final detail?)
                        Text(detail, style: prego.textTheme.textXs.regular.copyWith(color: colors.textTertiary)),
                    ],
                  ),
                ),
              ],
            ),
          ?notice,
        ],
      ),
    );
  }
}

List<RestartStep> _steps({required int active, required bool relaunched}) {
  final labels = [
    ("Stop 2 running agents", "They save their place and continue after the restart."),
    ("Install Sesori $_version", null),
    ("Restart Sesori", null),
    (relaunched ? "Start the bridge" : "Start the bridge and reconnect", "Your phone reconnects on its own."),
  ];
  return [
    for (final (index, (label, detail)) in labels.indexed)
      RestartStep(
        label: label,
        state: index < active
            ? StepState.done
            : index == active
            ? StepState.active
            : StepState.pending,
        detail: index == active ? detail : null,
      ),
  ];
}

const _readyTitle = "Restart to update";
const _readySubtitle = "Version $_version is ready. Restart Sesori to start using it.";

final Map<String, DesktopFrame> _frames = {
  // Today, a moment after the click: the button greys out, the pill says the
  // bridge is disconnected, the Settings row is unchanged. Then the window
  // vanishes and comes back.
  "desktop-0-today-after-click": const DesktopFrame(
    button: TitleButton.greyed,
    tooltip: "Sesori is already quitting.",
    banner: PregoInlineAlertsNotifications(
      type: PregoInlineAlertsNotificationsType.warning,
      title: "Bridge disconnected",
      icon: TablerRegular.broadcast_off,
    ),
    rowTitle: _readyTitle,
    rowSubtitle: _readySubtitle,
  ),
  // Option A: instant, honest press feedback; nothing else changes.
  "desktop-a1-restarting": const DesktopFrame(
    button: TitleButton.busy,
    buttonLabel: "Restarting…",
    tooltip: "Already restarting. Sesori reopens on its own.",
    rowTitle: "Restarting…",
    rowSubtitle: "Sesori closes and reopens with version $_version.",
    rowBusy: true,
  ),
  "desktop-a2-reopened": const DesktopFrame(
    button: TitleButton.none,
    banner: PregoInlineAlertsNotifications(
      type: PregoInlineAlertsNotificationsType.success,
      title: "Updated to Sesori $_version",
    ),
    rowTitle: "Check for updates",
    rowSubtitle: "You're up to date",
  ),
  // Option B: the button and row name the stage.
  "desktop-b1-stopping": const DesktopFrame(
    button: TitleButton.busy,
    buttonLabel: "Stopping 2 agents…",
    rowTitle: "Stopping 2 agents…",
    rowSubtitle: "They continue after the restart. Then Sesori installs $_version and reopens.",
    rowBusy: true,
  ),
  "desktop-b2-reopened-starting": const DesktopFrame(
    button: TitleButton.none,
    banner: PregoInlineAlertsNotifications(
      type: PregoInlineAlertsNotificationsType.loading,
      title: "Updated to Sesori $_version · Starting the bridge…",
    ),
    rowTitle: "Check for updates",
    rowSubtitle: "You're up to date",
  ),
  // Option C: a card that walks the stages, and comes back after the relaunch.
  "desktop-c1-overlay-stopping": DesktopFrame(
    button: TitleButton.busy,
    buttonLabel: "Restarting…",
    rowTitle: _readyTitle,
    rowSubtitle: _readySubtitle,
    overlaySteps: _steps(active: 0, relaunched: false),
  ),
  "desktop-c2-overlay-reopened": DesktopFrame(
    button: TitleButton.none,
    rowTitle: "Check for updates",
    rowSubtitle: "You're up to date",
    overlayTitle: "Updated to Sesori $_version",
    overlaySteps: _steps(active: 3, relaunched: true),
  ),
  "desktop-c3-overlay-slow": DesktopFrame(
    button: TitleButton.busy,
    buttonLabel: "Restarting…",
    rowTitle: _readyTitle,
    rowSubtitle: _readySubtitle,
    overlaySteps: _steps(active: 0, relaunched: false),
    overlayNotice: const PregoInlineAlertsNotifications(
      type: PregoInlineAlertsNotificationsType.warning,
      title: "An agent is slow to stop",
      supportingText: "Sesori stops it within a minute.",
    ),
  ),
};

Future<void> _loadFonts() async {
  final satoshi = FontLoader(PregoTextTheme.fontFamily);
  for (final weight in ["Regular", "Medium", "Bold"]) {
    satoshi.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
  }
  await satoshi.load();
  for (final (family, file) in [
    ("TablerRegular", "Regular"),
    ("TablerLight", "Light"),
    ("TablerSolid", "Solid"),
  ]) {
    final loader = FontLoader("packages/theme_prego/$family");
    loader.addFont(rootBundle.load("packages/theme_prego/assets/fonts/TablerIcons/TablerIcons-$file.ttf"));
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  for (final MapEntry(key: name, value: frame) in _frames.entries) {
    for (final brightness in Brightness.values) {
      final file = "$name-${brightness.name}";
      testWidgets(file, (tester) async {
        tester.view.physicalSize = const Size(2200, 1400);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          PregoInteractionScope(
            mode: PregoInteractionMode.pointer,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: buildPregoDesktopThemeData(brightness: brightness),
              home: RepaintBoundary(
                key: const ValueKey("shot"),
                child: Material(child: _Window(frame: frame)),
              ),
            ),
          ),
        );
        // Spinners never settle; pump past the entry animations instead.
        await tester.pump(const Duration(seconds: 1));
        final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey("shot")));
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          expect(bytes, isNotNull);
          if (bytes == null) return;
          final out = File("/tmp/restart-feedback-mocks/$file.png");
          await out.parent.create(recursive: true);
          await out.writeAsBytes(bytes.buffer.asUint8List());
        });
      });
    }
  }
}
