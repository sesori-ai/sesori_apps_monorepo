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
  static const _presenceDiameter = 96.0;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: PregoHaloField(arrived: arrived, settled: settled, presenceAt: _presenceAt),
      ),
      Align(
        alignment: _presenceAt,
        // Settling fades the ring out and then removes it, so it stops asking
        // for frames once it is invisible.
        child: AnimatedSwitcher(
          duration: PregoMotion.gentle,
          switchInCurve: PregoMotion.standardCurve,
          switchOutCurve: PregoMotion.standardCurve,
          // The default transition keys both children alike, which drops the
          // outgoing ring at once; an unkeyed fade keeps it for the exit.
          transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
          child: settled
              ? const SizedBox.square(dimension: _presenceDiameter)
              : PregoPresence(phase: arrived ? .arrived : .waiting, diameter: _presenceDiameter, speaking: false),
        ),
      ),
    ],
  );
}
