import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "restart_impact_lines.dart";

/// Asks to restart now or not at all: [lead], what the restart stops, and
/// [after] below it. Pops true for a restart.
class const RestartQuestionBody({
  super.key,
  required final String lead,

  /// Null when the bridge couldn't say what a restart stops.
  required final RestartImpact? impact,
  required final String? after,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final bodyStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PregoSpacing.md,
        children: [
          Text(lead, style: bodyStyle),
          RestartImpactLines(impact: impact, impactIncomplete: false, unsentFileCount: 0),
          if (after case final after?) Text(after, style: bodyStyle),
          const SizedBox(height: PregoSpacing.md),
          PregoButtonsSolid(
            key: const Key("restart_question_now"),
            label: loc.settingsHostRestartNow,
            hierarchy: PregoButtonsSolidHierarchy.primary,
            size: PregoButtonsSolidSize.xl,
            fullWidth: true,
            onPressed: () => context.popModal(true),
          ),
          PregoButtonsSolid(
            key: const Key("restart_question_cancel"),
            label: loc.settingsHostRestartCancel,
            hierarchy: PregoButtonsSolidHierarchy.tertiary,
            size: PregoButtonsSolidSize.xl,
            fullWidth: true,
            onPressed: () => context.popModal(false),
          ),
        ],
      ),
    );
  }
}
