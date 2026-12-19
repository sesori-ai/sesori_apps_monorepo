import "package:flutter/widgets.dart";
import "package:widgetbook/widgetbook.dart";

import "src/prego_button_catalog.dart";
import "src/prego_catalog_theme.dart";
import "src/prego_detent_sheet_catalog.dart";
import "src/prego_halo_field_catalog.dart";
import "src/prego_motion_catalog.dart";
import "src/prego_presence_catalog.dart";
import "src/prego_stagger_catalog.dart";

void main() {
  runApp(const DesignCatalogApp());
}

const _catalogHeader = "Sesori design catalog";

/// Interactive, dependency-light catalog for Sesori's production components.
class const DesignCatalogApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Widgetbook.material(
      appBuilder: buildPregoCatalogApp,
      addons: [
        buildPregoThemeAddon(),
        ViewportAddon(const [Viewports.none, IosViewports.iPhone13, AndroidViewports.samsungGalaxyS20]),
        AlignmentAddon(),
      ],
      directories: [
        WidgetbookFolder(
          name: "Prego",
          isInitiallyExpanded: true,
          children: [
            buildPregoSolidButtonComponent(),
            buildPregoDetentSheetComponent(),
            buildPregoPresenceComponent(),
            buildPregoHaloFieldComponent(),
            buildPregoStaggerComponent(),
            buildPregoMotionComponent(),
          ],
        ),
      ],
      header: const Text(_catalogHeader),
      headerPadding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 8),
    );
  }
}
