import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" as material;
import "package:sesori_design_catalog/src/prego_catalog_theme.dart";
import "package:sesori_design_catalog/src/prego_presence_catalog.dart";
import "package:sesori_design_catalog/src/presence_scenario.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  testWidgets("the presence preview shows the ring in both themes", (tester) async {
    expect(buildPregoPresenceComponent().useCases.map((useCase) => useCase.name), [
      presenceUseCaseName,
      presenceSpeakingUseCaseName,
    ]);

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

  testWidgets("the speaking preview shows the centred and docked rings in both themes", (tester) async {
    for (final theme in [pregoCatalogLightTheme, pregoCatalogDarkTheme]) {
      await tester.pumpWidget(
        material.MaterialApp(theme: theme, home: const PresenceSpeakingPreview(speaking: true)),
      );
      final sizes = tester.widgetList<PregoPresence>(find.byType(PregoPresence)).map((ring) => ring.diameter);
      expect(sizes, [PresenceSpeakingPreview.centredDiameter, PresenceSpeakingPreview.dockedDiameter]);
      expect(tester.widgetList<PregoPresence>(find.byType(PregoPresence)).every((ring) => ring.speaking), isTrue);
      expect(tester.takeException(), isNull);
    }
  });
}
