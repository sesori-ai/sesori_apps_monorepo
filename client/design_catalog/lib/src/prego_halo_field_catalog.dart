import "package:flutter/widgets.dart";
import "package:theme_prego/module_prego.dart";
import "package:widgetbook/widgetbook.dart";

import "halo_field_scenario.dart";

WidgetbookComponent buildPregoHaloFieldComponent() => WidgetbookComponent(
  name: "Halo field",
  useCases: [
    WidgetbookUseCase(
      name: haloFieldUseCaseName,
      builder: (context) => HaloFieldPreview(
        arrived: context.knobs.boolean(label: "Arrived", initialValue: false),
        settled: context.knobs.boolean(label: "Settled", initialValue: false),
      ),
    ),
  ],
);

/// The field filling the page, with the presence where a Halo screen shows it.
class const HaloFieldPreview({super.key, required final bool arrived, required final bool settled})
    extends StatelessWidget {
  static const _presenceAt = Alignment(0, -0.35);

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: PregoHaloField(arrived: arrived, settled: settled, presenceAt: _presenceAt),
      ),
      Align(
        alignment: _presenceAt,
        child: AnimatedOpacity(
          opacity: settled ? 0 : 1,
          duration: PregoMotion.gentle,
          curve: PregoMotion.standardCurve,
          child: PregoPresence(phase: arrived ? .arrived : .waiting, diameter: 96),
        ),
      ),
    ],
  );
}
