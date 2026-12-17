import "package:flutter/widgets.dart";
import "package:theme_prego/module_prego.dart";
import "package:widgetbook/widgetbook.dart";

import "presence_scenario.dart";

WidgetbookComponent buildPregoPresenceComponent() => WidgetbookComponent(
  name: "Presence",
  useCases: [
    WidgetbookUseCase(
      name: presenceUseCaseName,
      builder: (context) => PresencePreview(
        phase: context.knobs.object.dropdown(
          label: "Phase",
          options: PregoPresencePhase.values,
          initialOption: PregoPresencePhase.waiting,
          labelBuilder: (phase) => phase.name,
        ),
        diameter: context.knobs.double.slider(label: "Diameter", initialValue: 120, min: 26, max: 240),
      ),
    ),
  ],
);

/// The presence centred on the page's own surface, where its glow lands.
class const PresencePreview({super.key, required final PregoPresencePhase phase, required final double diameter})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.prego.colors.bgSurface1,
    child: Center(
      child: PregoPresence(phase: phase, diameter: diameter),
    ),
  );
}
