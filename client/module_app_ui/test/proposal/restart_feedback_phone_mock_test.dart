// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Phone stills for "Restart to update" feedback: what the phone shows today
// after "Restart now", and three proposed options. Built from the real
// SettingsSection, PregoGroupedRows/PregoGroupedRow (with its busy spinner),
// PregoInlineAlertsNotifications (the connection banner's component),
// PregoPopupAlertsNotifications (the toast) and showPregoModal. Everything
// above the restart row is a stand-in, since the real Bridge settings need
// live cubits. All new wording is a draft.
//
// Run from client/module_app_ui:
//   flutter test test/proposal/restart_feedback_phone_mock_test.dart
// PNGs land in /tmp/restart-feedback-mocks/ at 3x.
import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

const _computer = "Studio Mac";
const _version = "2.0.1";

/// Where a step of the restart is.
enum StepState() {
  done,
  active,
  pending,
}

/// One line of the progress list.
class const RestartStep({required final String label, required final StepState state, final String? detail});

/// The progress list Option C shows, in a sheet on the phone and a card on
/// Desktop.
class const RestartStepList({super.key, required final List<RestartStep> steps}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PregoSpacing.lg,
      children: [
        for (final step in steps)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: PregoSpacing.md,
            children: [
              SizedBox.square(
                dimension: 22,
                child: switch (step.state) {
                  StepState.done => Icon(TablerSolid.circle_check, size: 22, color: colors.fgSuccessPrimary),
                  StepState.active => const FittedBox(child: PregoActivityIndicator(color: null)),
                  StepState.pending => Icon(TablerRegular.circle_dashed, size: 22, color: colors.fgQuaternary),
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
                        StepState.active => prego.textTheme.textMd.medium.copyWith(color: colors.textPrimary),
                        StepState.done => prego.textTheme.textMd.regular.copyWith(color: colors.textSecondary),
                        StepState.pending => prego.textTheme.textMd.regular.copyWith(color: colors.textQuaternary),
                      },
                    ),
                    if (step.detail case final detail?)
                      Text(detail, style: prego.textTheme.textSm.regular.copyWith(color: colors.textTertiary)),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// What the restart row and the screen around it show in one still.
class const PhoneFrame({
  /// The connection banner above the settings, as the nav banner slot shows it.
  required final Widget? banner,

  /// The restart row; none once Desktop runs the new version.
  required final Widget? restartRow,

  /// A toast at the bottom, as PregoPopupAlertPresenter shows it.
  required final Widget? toast,

  /// Whether the bridge is unreachable, which dims the computer's rows.
  required final bool offline,
});

/// The Option C sheet's content for one still.
class const SheetFrame({
  required final String title,
  required final String? lead,
  required final List<RestartStep> steps,
  required final Widget? notice,
  required final String button,
});

class const _SettingsMock({required final PhoneFrame frame, required final SheetFrame? sheet}) extends StatefulWidget {
  @override
  State<_SettingsMock> createState() => _SettingsMockState();
}

class _SettingsMockState() extends State<_SettingsMock> {
  @override
  void initState() {
    super.initState();
    if (widget.sheet case final sheet?) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => showPregoModal<void>(
          context: context,
          title: sheet.title,
          builder: (_) => _SheetBody(sheet: sheet),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final frame = widget.frame;
    final restartRow = frame.restartRow;
    final banner = frame.banner;
    final toast = frame.toast;
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(PregoSpacing.xl),
            children: [
              if (banner != null) ...[banner, const SizedBox(height: PregoSpacing.xl)],
              SettingsSection(
                title: "Bridge",
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Stand-in for ComputerSettingsEntry.
                    PregoGroupedRows(
                      children: [
                        PregoGroupedRow(
                          iconDot: null,
                          icon: TablerRegular.device_laptop,
                          title: const Text(_computer),
                          subtitle: Text(frame.offline ? "Offline" : "Connected"),
                          trailing: const Icon(TablerRegular.selector),
                          onTap: () {},
                        ),
                      ],
                    ),
                    const SizedBox(height: PregoSpacing.md),
                    Opacity(
                      opacity: frame.offline ? 0.5 : 1,
                      child: PregoGroupedRows(
                        children: [
                          ?restartRow,
                          PregoGroupedRow(
                            iconDot: null,
                            icon: TablerRegular.plug,
                            title: const Text("Harnesses"),
                            trailing: const Icon(TablerRegular.chevron_right),
                            onTap: () {},
                          ),
                          PregoGroupedRow(
                            iconDot: null,
                            icon: TablerRegular.key,
                            title: const Text("Secrets"),
                            trailing: const Icon(TablerRegular.chevron_right),
                            onTap: () {},
                          ),
                          PregoGroupedRow(
                            iconDot: null,
                            icon: TablerRegular.moon,
                            title: const Text("Keep computer awake"),
                            trailing: Switch(value: true, onChanged: (_) {}),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (toast != null)
            Positioned(left: PregoSpacing.xl, right: PregoSpacing.xl, bottom: PregoSpacing.x4l, child: toast),
        ],
      ),
    );
  }
}

class const _SheetBody({required final SheetFrame sheet}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final lead = sheet.lead;
    final notice = sheet.notice;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (lead != null) ...[
            Text(lead, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary)),
            const SizedBox(height: PregoSpacing.xl),
          ],
          RestartStepList(steps: sheet.steps),
          if (notice != null) ...[const SizedBox(height: PregoSpacing.xl), notice],
          const SizedBox(height: PregoSpacing.x2l),
          PregoButtonsSolid(
            label: sheet.button,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.xl,
            fullWidth: true,
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

PregoGroupedRow _restartRow({
  required String subtitle,
  required bool busy,
  IconData icon = TablerRegular.rotate_clockwise,
}) => PregoGroupedRow(
  iconDot: null,
  icon: icon,
  busy: busy,
  title: const Text("Restart to update"),
  subtitle: Text(subtitle),
);

const _sheetLead = "Sessions on $_computer pick up where they left off once Sesori Desktop is back.";

List<RestartStep> _steps({required int active}) {
  const labels = [
    ("Stop 2 running agents", "Each agent saves its place first."),
    // The phone sees one offline gap for install, quit and relaunch, so they are one step.
    ("Install $_version and restart", "Usually under 20 seconds."),
    ("Reconnect to $_computer", null),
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

Map<String, (PhoneFrame, SheetFrame?)> _frames() => {
  // Today: "Restart now" closed the sheet; the row says it is restarting and the
  // connection banner says the bridge is disconnected until it returns. Then the
  // row disappears without a word.
  "phone-0-today-restarting": (
    PhoneFrame(
      banner: const PregoInlineAlertsNotifications(
        type: PregoInlineAlertsNotificationsType.warning,
        title: "Bridge disconnected",
        icon: TablerRegular.broadcast_off,
      ),
      restartRow: _restartRow(subtitle: "Restarting Sesori Desktop…", busy: true),
      toast: null,
      offline: true,
    ),
    null,
  ),
  // Option A: the expected drop reads as a restart, not a failure, and the
  // return is confirmed.
  "phone-a1-restarting": (
    PhoneFrame(
      banner: const PregoInlineAlertsNotifications(
        type: PregoInlineAlertsNotificationsType.loading,
        title: "$_computer is restarting to update",
        supportingText: "Back in under a minute. Sessions continue afterwards.",
      ),
      restartRow: _restartRow(subtitle: "Restarting Sesori Desktop…", busy: true),
      toast: null,
      offline: true,
    ),
    null,
  ),
  "phone-a2-updated": (
    const PhoneFrame(
      banner: null,
      restartRow: null,
      toast: PregoPopupAlertsNotifications(
        title: "Sesori Desktop updated to $_version",
        variant: PregoPopupAlertsNotificationsVariant.success,
      ),
      offline: false,
    ),
    null,
  ),
  // Option B: the row and banner name the stage.
  "phone-b1-stopping": (
    PhoneFrame(
      banner: null,
      restartRow: _restartRow(subtitle: "Stopping 2 agents…", busy: true),
      toast: null,
      offline: false,
    ),
    null,
  ),
  "phone-b2-installing": (
    PhoneFrame(
      banner: const PregoInlineAlertsNotifications(
        type: PregoInlineAlertsNotificationsType.loading,
        title: "$_computer is restarting to update",
      ),
      restartRow: _restartRow(subtitle: "Installing $_version and restarting…", busy: true),
      toast: null,
      offline: true,
    ),
    null,
  ),
  "phone-b3-reconnecting": (
    PhoneFrame(
      banner: null,
      restartRow: _restartRow(subtitle: "Reconnecting…", busy: true),
      toast: null,
      offline: false,
    ),
    null,
  ),
  "phone-b4-updated": (
    PhoneFrame(
      banner: null,
      restartRow: _restartRow(
        subtitle: "Updated to $_version",
        busy: false,
        icon: TablerRegular.circle_check,
      ),
      toast: null,
      offline: false,
    ),
    null,
  ),
  // Option C: one sheet that stays until the new version reports back.
  "phone-c1-sheet-installing": (
    PhoneFrame(
      banner: null,
      restartRow: _restartRow(subtitle: "Installing $_version and restarting…", busy: true),
      toast: null,
      offline: true,
    ),
    SheetFrame(
      title: "Restarting Sesori Desktop",
      lead: _sheetLead,
      steps: _steps(active: 1),
      notice: null,
      button: "Hide",
    ),
  ),
  "phone-c2-sheet-updated": (
    const PhoneFrame(banner: null, restartRow: null, toast: null, offline: false),
    SheetFrame(
      title: "Sesori Desktop updated",
      lead: "$_computer runs Sesori Desktop $_version.",
      steps: _steps(active: 3),
      notice: null,
      button: "Done",
    ),
  ),
  "phone-c3-sheet-slow": (
    PhoneFrame(
      banner: null,
      restartRow: _restartRow(subtitle: "Installing $_version and restarting…", busy: true),
      toast: null,
      offline: true,
    ),
    SheetFrame(
      title: "Restarting Sesori Desktop",
      lead: _sheetLead,
      steps: _steps(active: 1),
      notice: const PregoInlineAlertsNotifications(
        type: PregoInlineAlertsNotificationsType.warning,
        title: "This is taking longer than usual",
        supportingText: "If Sesori Desktop doesn't come back, open it on $_computer.",
      ),
      button: "Hide",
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

  for (final MapEntry(key: name, value: (frame, sheet)) in _frames().entries) {
    for (final brightness in Brightness.values) {
      final file = "$name-${brightness.name}";
      testWidgets(file, (tester) async {
        tester.view.physicalSize = const Size(1179, 2556);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          PregoInteractionScope(
            mode: PregoInteractionMode.touch,
            child: RepaintBoundary(
              key: const ValueKey("shot"),
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: buildPregoThemeData(brightness: brightness),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: _SettingsMock(frame: frame, sheet: sheet),
              ),
            ),
          ),
        );
        // Spinners never settle; pump past every entry animation instead.
        await tester.pump(const Duration(seconds: 1));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey("shot")));
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 3);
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
