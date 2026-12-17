// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Desktop renders of the round-5 "which AI tool" opening. Run with
// flutter test; the PNGs land in build/proto_r5/ at 2x.
import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_mobile/proto_first_run/no_ai_v5_main.dart";
import "package:sesori_mobile/proto_first_run/presence.dart";
import "package:theme_prego/module_prego.dart";

Future<void> _loadFonts() async {
  final satoshi = FontLoader("packages/theme_prego/Satoshi Prego");
  for (final weight in ["Regular", "Medium", "Bold"]) {
    satoshi.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
  }
  await satoshi.load();
  final tabler = FontLoader("packages/theme_prego/TablerRegular");
  tabler.addFont(rootBundle.load("packages/theme_prego/assets/fonts/TablerIcons/TablerIcons-Regular.ttf"));
  await tabler.load();
}

void main() {
  late ProtoShaders shaders;

  setUpAll(() async {
    await _loadFonts();
    shaders = await ProtoShaders.load();
  });

  for (final (name, c, open, brightness) in [
    ("desktop-nothing-light", NoAiCase.nothing, false, Brightness.light),
    ("desktop-nothing-menu-dark", NoAiCase.nothing, true, Brightness.dark),
    ("desktop-signed-out-menu-light", NoAiCase.signedOut, true, Brightness.light),
    ("desktop-several-ready-dark", NoAiCase.severalReady, false, Brightness.dark),
  ]) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = const Size(2560, 1920);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildPregoThemeData(brightness: brightness),
          home: RepaintBoundary(
            key: const ValueKey("shot"),
            child: NoAiMock(shaders: shaders, c: c, layout: MockLayout.desktop, otherOpen: open),
          ),
        ),
      );
      // The brand marks are SVGs, decoded off the test clock.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump();
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey("shot")));
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        expect(bytes, isNotNull);
        if (bytes == null) return;
        final out = File("build/proto_r5/$name.png");
        await out.parent.create(recursive: true);
        await out.writeAsBytes(bytes.buffer.asUint8List());
      });
    });
  }
}
