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

  testWidgets("settling fades the ring out, then neither the field nor the ring asks for frames", (tester) async {
    material.Widget preview({required bool settled}) => material.MaterialApp(
      theme: pregoCatalogDarkTheme,
      home: HaloFieldPreview(arrived: true, settled: settled),
    );
    await tester.pumpWidget(preview(settled: false));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.hasScheduledFrame, isTrue);

    await tester.pumpWidget(preview(settled: true));
    await tester.pump(const Duration(milliseconds: 300));
    final fadingRing = find
        .ancestor(of: find.byType(PregoPresence), matching: find.byType(material.FadeTransition))
        .first;
    expect(tester.widget<material.FadeTransition>(fadingRing).opacity.value, inExclusiveRange(0, 1));

    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.byType(PregoPresence), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
