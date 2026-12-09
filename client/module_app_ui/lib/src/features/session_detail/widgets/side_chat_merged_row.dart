import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "text_part_widget.dart";
import "transcript_disclosure.dart";
import "transcript_live_row.dart";

/// The transcript's folded line where a side chat was merged into the
/// session: "Side chat merged · N exchanges", a step row like a tool's. A tap
/// eases the summary that was sent open in place below it, selectable.
class const SideChatMergedRow({
  super.key,

  /// How many question-and-answer exchanges the merged side chat held.
  required final int exchanges,

  /// The summary that was sent into the session, as Markdown.
  required final String summary,
}) extends StatelessWidget {
  /// Finds the line that folds the summary open and shut in widget tests.
  static const toggleKey = ValueKey("sideChatMerged.toggle");

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TranscriptStepRow.stepGap),
      child: TranscriptDisclosure(
        toggleKey: toggleKey,
        headerBuilder: ({required expanded}) => TranscriptStepRow(
          leading: Icon(TablerRegular.arrow_merge, size: PregoIconSize.sm, color: prego.colors.textTertiary),
          label: loc.sessionDetailSideChatMerged,
          detail: TextSpan(text: "· ${loc.sessionDetailSideChatMergedExchanges(exchanges)}"),
          live: false,
          color: null,
          trailing: null,
        ),
        onOpenChanged: null,
        panelContentKey: const ValueKey("summary"),
        panel: Padding(
          padding: EdgeInsetsDirectional.only(top: prego.spacing.xs),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: prego.spacing.md, vertical: prego.spacing.xs),
            decoration: BoxDecoration(
              color: prego.colors.bgSecondary,
              border: Border.all(color: prego.colors.borderSecondary),
              borderRadius: BorderRadius.circular(PregoRadius.xs),
            ),
            child: PregoReadableSelectionArea(child: TextPartWidget(text: summary)),
          ),
        ),
      ),
    );
  }
}
