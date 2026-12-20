// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Phone stills of the proposed "Full Disk Access is off on <computer>" row in
// Settings › Bridge, and the fix steps it opens. Built from the real
// SettingsSection, PregoGroupedRows/PregoGroupedRow and showPregoModal; the
// computer entry above the rows is a stand-in row, since the real
// ComputerSettingsEntry needs live cubits.
//
// Run from client/module_app_ui:
//   flutter test test/proposal/full_disk_access_phone_row_mock_test.dart
// PNGs land in /tmp/fda-mocks/ at 3x.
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

const _rowTitle = "Full Disk Access is off";
const _rowSubtitle = "Agents on $_computer can stop at macOS prompts you can't answer from here.";
const _sheetTitle = "Turn on Full Disk Access";
const _sheetBody =
    "macOS asks on $_computer before an agent opens folders like Desktop or Documents. From your phone you "
    "can't answer, so the agent waits. Do this once on $_computer:";
const _steps = [
  "Open Sesori on $_computer.",
  "Go to System Settings › Privacy & Security › Full Disk Access.",
  "Turn on Sesori, then quit and reopen it if macOS asks.",
];
const _gotIt = "Got it";

class const _SheetBody() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, 0, PregoSpacing.xl, PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PregoSpacing.md,
        children: [
          Text(_sheetBody, style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textSecondary)),
          for (final (index, step) in _steps.indexed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    "${index + 1}.",
                    style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textTertiary),
                  ),
                ),
                Expanded(
                  child: Text(step, style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textPrimary)),
                ),
              ],
            ),
          const SizedBox(height: PregoSpacing.sm),
          PregoButtonsSolid(
            label: _gotIt,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class const _BridgeSectionMock() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: ListView(
        padding: const EdgeInsets.all(PregoSpacing.xl),
        children: [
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
                      subtitle: const Text("Connected"),
                      trailing: const Icon(TablerRegular.selector),
                      onTap: () {},
                    ),
                  ],
                ),
                const SizedBox(height: PregoSpacing.md),
                PregoGroupedRows(
                  children: [
                    PregoGroupedRow(
                      key: const Key("fda-row"),
                      iconDot: prego.colors.fgWarningPrimary,
                      icon: TablerRegular.shield_lock,
                      title: const Text(_rowTitle),
                      subtitle: const Text(_rowSubtitle),
                      trailing: const Icon(TablerRegular.chevron_right),
                      onTap: () => showPregoModal<void>(
                        context: context,
                        title: _sheetTitle,
                        builder: (_) => const _SheetBody(),
                      ),
                    ),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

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

  for (final sheet in [false, true]) {
    for (final brightness in Brightness.values) {
      final file = "phone-${sheet ? "fix-steps-sheet" : "settings-row"}-${brightness.name}";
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
                home: const _BridgeSectionMock(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (sheet) {
          await tester.tap(find.byKey(const Key("fda-row")));
          await tester.pumpAndSettle();
        }
        final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey("shot")));
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 3);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          expect(bytes, isNotNull);
          if (bytes == null) return;
          final out = File("/tmp/fda-mocks/$file.png");
          await out.parent.create(recursive: true);
          await out.writeAsBytes(bytes.buffer.asUint8List());
        });
      });
    }
  }
}
