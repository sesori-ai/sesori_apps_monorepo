import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" as material;
import "package:sesori_design_catalog/src/halo_field_scenario.dart";
import "package:sesori_design_catalog/src/prego_catalog_theme.dart";
import "package:sesori_design_catalog/src/prego_halo_field_catalog.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  testWidgets("the halo field preview fills the page in both themes", (tester) async {
    expect(buildPregoHaloFieldComponent().useCases.single.name, haloFieldUseCaseName);

    for (final theme in [pregoCatalogLightTheme, pregoCatalogDarkTheme]) {
      await tester.pumpWidget(
        material.MaterialApp(
          theme: theme,
          home: const HaloFieldPreview(arrived: false, settled: false),
        ),
      );
      expect(tester.getSize(find.byType(PregoHaloField)), tester.view.physicalSize / tester.view.devicePixelRatio);
      expect(find.byType(PregoPresence), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
