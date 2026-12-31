import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";

/// Asks for a day up to today, starting at [initial]; null when dismissed.
Future<DateTime?> showPromptDateSheet({required BuildContext context, required DateTime initial}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  var day = initial.isAfter(today) ? today : DateTime(initial.year, initial.month, initial.day);
  return showPregoModal<DateTime>(
    context: context,
    title: context.loc.transcriptPromptsGoToDate,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsetsDirectional.only(
        start: PregoSpacing.xl,
        end: PregoSpacing.xl,
        bottom: PregoSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: PregoSpacing.xl,
        children: [
          PregoDateTimeWheel(
            mode: PregoDateTimeFieldMode.date,
            initial: day,
            minimum: null,
            maximum: today,
            onChanged: (value) => day = value,
          ),
          PregoButtonsSolid(
            key: const Key("session-prompts-date-go"),
            label: sheetContext.loc.transcriptPromptsGo,
            hierarchy: PregoButtonsSolidHierarchy.primary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () => sheetContext.popModal(day),
          ),
        ],
      ),
    ),
  );
}
