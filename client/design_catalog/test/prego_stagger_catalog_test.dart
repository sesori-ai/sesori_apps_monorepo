import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" as material;
import "package:sesori_design_catalog/src/prego_catalog_theme.dart";
import "package:sesori_design_catalog/src/prego_stagger_catalog.dart";
import "package:sesori_design_catalog/src/stagger_scenario.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  testWidgets("the stagger preview enters in both themes and replays", (tester) async {
    expect(buildPregoStaggerComponent().useCases.single.name, staggerUseCaseName);

    for (final theme in [pregoCatalogLightTheme, pregoCatalogDarkTheme]) {
      await tester.pumpWidget(material.MaterialApp(theme: theme, home: const StaggerPreview()));
      await tester.pumpAndSettle();
      expect(find.byType(PregoStagger), findsNWidgets(PregoStaggerBeat.values.length));
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.byType(PregoButtonsSolid));
    await tester.pump();
    final label = find.descendant(of: find.byType(PregoStagger).first, matching: find.byType(material.Opacity));
    expect(tester.widget<material.Opacity>(label).opacity, 0);
    await tester.pumpAndSettle();
    expect(tester.widget<material.Opacity>(label).opacity, 1);
  });
}
