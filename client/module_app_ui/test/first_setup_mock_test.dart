// MOCK, not for merge. Writes the sheets to build/setup_mock/.
import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart" show ByteData, FontLoader, rootBundle;
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/sesori/sesori_first_run_view.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

const _titles = {
  FirstSetupStep.nothing: "1  Nothing installed (as today)",
  FirstSetupStep.choose: "2  New: after Set up",
  FirstSetupStep.installing: "3  Installing",
  FirstSetupStep.signInNeeded: "4  Needs sign-in",
  FirstSetupStep.signingInClaude: "5a  Signing in, Claude Code",
  FirstSetupStep.signingInCodex: "5b  Signing in, Codex",
  FirstSetupStep.cancelled: "5c  Sign-in cancelled",
  FirstSetupStep.ready: "6  Ready, goes on by itself",
  FirstSetupStep.failed: "7  Install failed",
};

void main() {
  setUpAll(() async {
    final satoshi = FontLoader("packages/theme_prego/Satoshi Prego");
    for (final w in ["Regular", "Medium", "Bold"]) {
      satoshi.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$w.otf"));
    }
    await satoshi.load();
    final tabler = FontLoader("packages/theme_prego/TablerRegular")
      ..addFont(rootBundle.load("packages/theme_prego/assets/fonts/TablerIcons/TablerIcons-Regular.ttf"));
    await tabler.load();
    for (final family in ["monospace", "Menlo", "SF Mono", "Courier"]) {
      final bytes = File("/System/Library/Fonts/SFNSMono.ttf").readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  final harnesses = [
    for (final (id, name) in const [
      ("codex", "Codex"), ("cursor", "Cursor"), ("opencode", "OpenCode"), ("claude", "Claude Code"),
      ("copilot", "GitHub Copilot"), ("pi", "Pi"), ("hermes", "Hermes Agent"), ("grok", "Grok Build"),
    ])
      SesoriEligibleHarness(
        pluginId: id, name: name, available: false, unavailableReason: SesoriHarnessUnavailableReason.notInstalled,
      ),
  ];
  for (final (device, size, columns) in [("phone", const Size(393, 852), 3), ("desktop", const Size(980, 760), 3)]) {
    for (final brightness in Brightness.values) {
      testWidgets("$device ${brightness.name}", (tester) async {
        final rows = (FirstSetupStep.values.length / columns).ceil();
        final sheet = Size(columns * (size.width + 40) + 40, rows * (size.height + 90) + 40);
        const ratio = 1.5;
        tester.view.physicalSize = sheet * ratio;
        tester.view.devicePixelRatio = ratio;
        addTearDown(tester.view.reset);
        final theme = buildPregoThemeData(brightness: brightness);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RepaintBoundary(
              key: const ValueKey("shot"),
              child: ColoredBox(
                color: const Color(0xFF7D828C),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Wrap(
                    children: [
                      for (final step in FirstSetupStep.values)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 60, width: size.width,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    _titles[step] ?? "",
                                    style: const TextStyle(
                                      fontFamily: "packages/theme_prego/Satoshi Prego",
                                      fontSize: 22, color: Colors.white, decoration: TextDecoration.none,
                                    ),
                                  ),
                                ),
                              ),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(device == "phone" ? 36 : 12),
                                child: SizedBox.fromSize(
                                  size: size,
                                  child: MediaQuery(
                                    data: MediaQueryData(
                                      size: size, devicePixelRatio: ratio, disableAnimations: true,
                                      padding: EdgeInsets.only(top: device == "phone" ? 24 : 0),
                                    ),
                                    child: Scaffold(body: FirstSetupMock(step: step, harnesses: harnesses)),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 30),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        for (var i = 0; i < 3; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
          await tester.pump(const Duration(milliseconds: 400));
        }
        final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey("shot")));
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: ratio);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          if (bytes == null) fail("no picture");
          final out = File("build/setup_mock/$device-${brightness.name}.png");
          await out.parent.create(recursive: true);
          await out.writeAsBytes(bytes.buffer.asUint8List());
        });
      });
    }
  }
}
