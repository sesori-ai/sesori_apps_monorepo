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
    WidgetbookUseCase(
      name: presenceSpeakingUseCaseName,
      builder: (context) => PresenceSpeakingPreview(
        speaking: context.knobs.boolean(label: "Speaking", initialValue: true),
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
      child: PregoPresence(phase: phase, diameter: diameter, speaking: false),
    ),
  );
}

/// Sesori's ring speaking at its two sizes in the app: centred above the
/// opening's lines, and docked in the header.
class const PresenceSpeakingPreview({super.key, required final bool speaking}) extends StatelessWidget {
  /// The ring's size centred above the opening's lines.
  static const centredDiameter = 80.0;

  /// The ring's size docked in the header.
  static const dockedDiameter = 26.0;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.prego.colors.bgSurface1,
    child: Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: PregoSpacing.x4l,
        children: [
          for (final diameter in [centredDiameter, dockedDiameter])
            PregoPresence(phase: PregoPresencePhase.resting, diameter: diameter, speaking: speaking),
        ],
      ),
    ),
  );
}
