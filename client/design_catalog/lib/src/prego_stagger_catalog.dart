import "package:flutter/widgets.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";
import "package:widgetbook/widgetbook.dart";

import "stagger_scenario.dart";

WidgetbookComponent buildPregoStaggerComponent() => WidgetbookComponent(
  name: "Stagger",
  useCases: [
    WidgetbookUseCase(name: staggerUseCaseName, builder: (context) => const StaggerPreview()),
  ],
);

/// A Halo screen's text and action entering in order, with a replay button.
class const StaggerPreview({super.key}) extends StatefulWidget {
  @override
  State<StaggerPreview> createState() => _StaggerPreviewState();
}

class _StaggerPreviewState() extends State<StaggerPreview> {
  /// Bumped by Replay: a new key mounts fresh staggers, which enter again.
  int _run = 0;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final headline = prego.textTheme.displaySm.medium.copyWith(color: prego.colors.textPrimary, letterSpacing: -0.8);

    return ColoredBox(
      color: prego.colors.bgSurface1,
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          key: ValueKey(_run),
          crossAxisAlignment: .start,
          mainAxisAlignment: .center,
          children: [
            PregoStagger(
              beat: .label,
              child: Text(
                // ignore: no_slop_linter/avoid_string_literals_in_widgets, sample text of the internal catalog
                "WELCOME TO SESORI",
                style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textTertiary, letterSpacing: 1.8),
              ),
            ),
            const SizedBox(height: 14),
            PregoStagger(
              beat: .headline,
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: "Your computer's AI,\n"),
                    TextSpan(
                      text: "in your pocket.",
                      style: TextStyle(color: prego.colors.textTertiary),
                    ),
                  ],
                ),
                style: headline,
              ),
            ),
            const SizedBox(height: 14),
            PregoStagger(
              beat: .body,
              child: Text(
                // ignore: no_slop_linter/avoid_string_literals_in_widgets, sample text of the internal catalog
                "The body enters after the headline.",
                style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textSecondary),
              ),
            ),
            const SizedBox(height: 32),
            PregoStagger(
              beat: .actions,
              child: PregoButtonsSolid(
                label: "Replay",
                hierarchy: .primary,
                size: .md,
                onPressed: () => setState(() => _run++),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
