import "catalog_scenarios.dart";
import "detent_sheet_scenario.dart";
import "halo_field_scenario.dart";
import "motion_tokens_scenario.dart";
import "presence_scenario.dart";
import "stagger_scenario.dart";

const catalogManifestPath = "web/catalog_manifest.json";
const catalogScenarioSourcePath = "client/design_catalog/lib/src/catalog_scenarios.dart";
const catalogComponentSourcePath = "client/module_prego/lib/components/buttons/prego_buttons_solid.dart";
const catalogDetentSheetSourcePath = "client/module_prego/lib/components/surfaces/prego_detent_sheet.dart";
const catalogPresenceSourcePath = "client/module_prego/lib/components/presence/prego_presence.dart";
const catalogHaloFieldSourcePath = "client/module_prego/lib/components/surfaces/prego_halo_field.dart";
const catalogStaggerSourcePath = "client/module_prego/lib/motion/prego_stagger.dart";
const catalogMotionSourcePath = "client/module_prego/lib/motion/prego_motion.dart";

/// Agent-readable design graph generated from the same registry as Widgetbook.
Map<String, Object?> buildCatalogManifest() => {
  "schemaVersion": 1,
  "catalog": "Sesori Flutter design catalog",
  "source": catalogScenarioSourcePath,
  "dependencies": [
    {
      "from": "client/design_catalog",
      "to": "client/module_prego",
      "package": "theme_prego",
    },
  ],
  "components": [
    {
      "id": "prego-buttons-solid",
      "name": "PregoButtonsSolid",
      "source": catalogComponentSourcePath,
      "scenarioCount": catalogScenarios.length,
      "scenarios": catalogScenarios.map((scenario) => scenario.toJson()).toList(growable: false),
    },
    {
      "id": "prego-detent-sheet",
      "name": "showPregoDetentSheet",
      "source": catalogDetentSheetSourcePath,
      "scenarioCount": 1,
      "scenarios": [
        {"id": "detent-sheet-side-chat", "name": detentSheetUseCaseName, "description": detentSheetUseCaseDescription},
      ],
    },
    {
      "id": "prego-presence",
      "name": "PregoPresence",
      "source": catalogPresenceSourcePath,
      "scenarioCount": 2,
      "scenarios": [
        {"id": "presence-phases", "name": presenceUseCaseName, "description": presenceUseCaseDescription},
        {
          "id": "presence-speaking",
          "name": presenceSpeakingUseCaseName,
          "description": presenceSpeakingUseCaseDescription,
        },
      ],
    },
    {
      "id": "prego-halo-field",
      "name": "PregoHaloField",
      "source": catalogHaloFieldSourcePath,
      "scenarioCount": 1,
      "scenarios": [
        {"id": "halo-field-arrival-hand-off", "name": haloFieldUseCaseName, "description": haloFieldUseCaseDescription},
      ],
    },
    {
      "id": "prego-stagger",
      "name": "PregoStagger",
      "source": catalogStaggerSourcePath,
      "scenarioCount": 1,
      "scenarios": [
        {"id": "stagger-paced-entrance", "name": staggerUseCaseName, "description": staggerUseCaseDescription},
      ],
    },
    {
      "id": "prego-motion",
      "name": "PregoMotion",
      "source": catalogMotionSourcePath,
      "scenarioCount": 1,
      "scenarios": [
        {"id": "motion-tokens", "name": motionTokensUseCaseName, "description": motionTokensUseCaseDescription},
      ],
    },
  ],
};
