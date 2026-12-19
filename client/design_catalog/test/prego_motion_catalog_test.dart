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
}
