import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../widgets/markdown_styles.dart";
import "text_part_widget.dart";

/// A Sesori notice about something that failed: the automation card with its
/// tag and first paragraph in a failed step's red, so it stands out from one
/// where all went well.
class const SesoriFailureCard({
  super.key,

  /// The notice's summary: its first paragraph says what failed, in plain
  /// text, and the rest, as Markdown, what that means.
  required final String text,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final color = prego.colors.textErrorPrimary;
    final [title, ...details] = text.split("\n\n");
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl, vertical: PregoSpacing.xs),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: prego.colors.bgSecondary,
          border: Border.all(color: prego.colors.borderSecondary),
          borderRadius: BorderRadius.circular(PregoRadius.x2l),
        ),
        child: Padding(
          padding: const EdgeInsets.all(PregoSpacing.lg),
          child: PregoReadableSelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: PregoSpacing.md,
              children: [
                PregoTag(
                  // A failed step's icon.
                  icon: TablerSolid.alert_circle,
                  iconSemanticLabel: context.loc.sessionDetailToolError,
                  label: context.loc.sessionDetailSesoriAutomation,
                  accent: color,
                ),
                Text(
                  title,
                  style: (buildChatMessageMarkdownStyleSheet(prego: prego).p ?? prego.textTheme.textSm.regular)
                      .copyWith(
                        color: color,
                        fontWeight: prego.textTheme.textSm.medium.fontWeight,
                      ),
                ),
                if (details.isNotEmpty) TextPartWidget(text: details.join("\n\n")),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
