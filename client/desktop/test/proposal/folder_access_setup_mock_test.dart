import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop/features/sesori/desktop_file_access_setup_view.dart";
import "package:theme_prego/module_prego.dart";

import "folder_access_setup_view.dart";

/// Proposal only, never merged. Draws the folder access screen's states:
/// `flutter test --dart-define=SHOTS_DIR=<dir> test/proposal/folder_access_setup_mock_test.dart`
const _shotsDir = String.fromEnvironment("SHOTS_DIR");

void main() {
  setUpAll(() async {
    final font = FontLoader("packages/theme_prego/Satoshi Prego");
    for (final weight in ["Regular", "Medium", "Bold"]) {
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await font.load();
    final icons = FontLoader("packages/theme_prego/TablerRegular")
      ..addFont(rootBundle.load("packages/theme_prego/assets/fonts/TablerIcons/TablerIcons-Regular.ttf"));
    await icons.load();
  });

  final states = <(String, Widget)>[
    (
      "1-before",
      const FolderAccessSetupView(
        step: FolderAccessStep.ask,
        desktop: FolderAccess.notAsked,
        documents: FolderAccess.notAsked,
        downloads: FolderAccess.notAsked,
      ),
    ),
    (
      "2-macos-asks",
      const FolderAccessSetupView(
        step: FolderAccessStep.waiting,
        desktop: FolderAccess.allowed,
        documents: FolderAccess.notAsked,
        downloads: FolderAccess.notAsked,
      ),
    ),
    (
      "3-one-refused",
      const FolderAccessSetupView(
        step: FolderAccessStep.refused,
        desktop: FolderAccess.allowed,
        documents: FolderAccess.off,
        downloads: FolderAccess.allowed,
      ),
    ),
    (
      "4-all-allowed",
      DesktopFileAccessSetupView(
        granted: true,
        waiting: false,
        onOpenSettings: () {},
        onNotNow: () {},
        onGone: () {},
      ),
    ),
  ];

  for (final brightness in Brightness.values) {
    for (final (name, child) in states) {
      testWidgets(
        "$name ${brightness.name}",
        (tester) async {
          tester.view.physicalSize = const Size(1100, 780) * 2;
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.reset);
          final boundary = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(
              key: boundary,
              child: PregoInteractionScope(
                mode: PregoInteractionMode.pointer,
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: buildPregoDesktopThemeData(brightness: brightness),
                  localizationsDelegates: AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: Scaffold(body: child),
                ),
              ),
            ),
          );
          for (var i = 0; i < 40; i++) {
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.runAsync(() async {
            final image = await tester.renderObject<RenderRepaintBoundary>(find.byKey(boundary)).toImage(pixelRatio: 2);
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            if (data == null) fail("No PNG for $name");
            File("$_shotsDir/$name-${brightness.name}.png").writeAsBytesSync(data.buffer.asUint8List());
          });
        },
        variant: TargetPlatformVariant.only(TargetPlatform.windows),
        skip: _shotsDir.isEmpty,
      );
    }
  }
}
