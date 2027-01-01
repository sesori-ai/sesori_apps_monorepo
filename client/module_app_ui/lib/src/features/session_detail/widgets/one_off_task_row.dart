import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../session_detail_presentation_scope.dart";
import "transcript_link_row.dart";
import "transcript_live_row.dart";

/// The transcript's line where Sesori or an agent started the one-off [task]:
/// "Started “Check the form” · Codex". A tap opens the task's session.
class const OneOffTaskRow({super.key, required final SesoriToolDetailStartedOneOffTask task}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: TranscriptStepRow.stepGap),
    child: TranscriptLinkRow(
      selectableText: false,
      onTap: () => SessionDetailPresentationScope.read(context).openSession(
        projectId: task.projectId,
        sessionId: task.sessionId,
        sessionTitle: task.name,
        readOnly: false,
      ),
      child: TranscriptStepRow(
        // Room for the longest name, 60 characters, at the largest text size.
        maxLines: 8,
        leading: Icon(TablerRegular.subtask, size: PregoIconSize.sm, color: context.prego.colors.textTertiary),
        label: context.loc.sesoriOneOffTaskStarted(task.name),
        detail: TextSpan(text: "· ${task.harnessName}"),
        live: false,
        color: null,
        trailing: null,
      ),
    ),
  );
}
