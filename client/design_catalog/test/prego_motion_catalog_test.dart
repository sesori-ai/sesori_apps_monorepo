import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" as material;
import "package:sesori_design_catalog/src/motion_tokens_scenario.dart";
import "package:sesori_design_catalog/src/prego_catalog_theme.dart";
import "package:sesori_design_catalog/src/prego_motion_catalog.dart";

void main() {
  testWidgets("the motion tokens preview lists every duration and curve in both themes", (tester) async {
    expect(buildPregoMotionComponent().useCases.single.name, motionTokensUseCaseName);

    for (final theme in [pregoCatalogLightTheme, pregoCatalogDarkTheme]) {
      await tester.pumpWidget(material.MaterialApp(theme: theme, home: const MotionTokensPreview()));
      for (final (name, duration) in MotionTokensPreview.durations) {
        expect(find.text(name), findsOneWidget);
        expect(find.text("${duration.inMilliseconds} ms"), findsOneWidget);
      }
      for (final (name, _) in MotionTokensPreview.curves) {
        expect(find.text(name), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets("the motion tokens preview fits phone widths with no overflow", (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    // The iPhone 13 and Galaxy S20 viewports the catalog offers.
    for (final width in [390.0, 360.0]) {
      tester.view.physicalSize = material.Size(width, 800);
      await tester.pumpWidget(material.MaterialApp(theme: pregoCatalogLightTheme, home: const MotionTokensPreview()));
      expect(tester.takeException(), isNull);
    }
  });
}
