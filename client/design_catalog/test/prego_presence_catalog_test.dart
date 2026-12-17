import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" as material;
import "package:sesori_design_catalog/src/prego_catalog_theme.dart";
import "package:sesori_design_catalog/src/prego_presence_catalog.dart";
import "package:sesori_design_catalog/src/presence_scenario.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  testWidgets("the presence preview shows the ring in both themes", (tester) async {
    expect(buildPregoPresenceComponent().useCases.single.name, presenceUseCaseName);

    for (final theme in [pregoCatalogLightTheme, pregoCatalogDarkTheme]) {
      await tester.pumpWidget(
        material.MaterialApp(
          theme: theme,
          home: const PresencePreview(phase: PregoPresencePhase.waiting, diameter: 120),
        ),
      );
      expect(tester.getSize(find.byType(PregoPresence)), const material.Size.square(120));
      expect(tester.takeException(), isNull);
    }
  });
}
