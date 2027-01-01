import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "agent_part_widget.dart";
import "agent_talk_row.dart";
import "attachment_collection_widget.dart";
import "compaction_part_widget.dart";
import "one_off_task_row.dart";
import "retry_part_widget.dart";
import "sesori_notice_card.dart";
import "text_part_widget.dart";
import "transcript_group_widget.dart";
import "transcript_motion.dart";

/// An assistant message's row, rendering the blocks [TranscriptBuilder] made
/// for it. A row whose steps joined an earlier message's group is empty. A
/// group or part that joins the row later eases in, including the first one
/// of a streamed message whose envelope arrived before its parts.
class const AssistantMessageCard({
  super.key,
  required final String? projectId,
  required final List<TranscriptBlock> blocks,
  required final Map<String, String> streamingText,

  /// When the message was created, in epoch ms; a running compaction counts
  /// from it.
  required final int? createdAtMs,
  required final EdgeInsets contentPadding,

  /// The key of the card's selection area, through which a message menu
  /// selects its text; null where no menu does.
  required final GlobalKey<PregoReadableSelectionAreaState>? selectionArea,

  /// Whether a card holding one step in all shows that step's row in place of
  /// a one-step summary; see [TranscriptGroupWidget.showsLoneStep]. Steps
  /// split across groups by text still count together.
  required final bool showsLoneStep,
}) extends StatelessWidget {
  /// The reply's text as Markdown, its paragraphs as they stream, or null when
  /// it has none yet.
  static String? markdownOf({required List<TranscriptBlock> blocks, required Map<String, String> streamingText}) {
    final texts = [
      for (final block in blocks)
        if (block case TranscriptPartsBlock(:final parts))
          for (final part in parts)
            if (part case MessagePartText(:final id, :final text)) streamingText[id] ?? text,
    ].where((text) => text.isNotEmpty);
    return texts.isEmpty ? null : texts.join("\n\n");
  }

  @override
  Widget build(BuildContext context) {
    // The column stays mounted while empty, so the first block counts as
    // joining; the vertical padding waits for it, so an empty row has no
    // height, and eases in with it, so the row grows as one. The horizontal
    // inset stays, so the first block fades in where it will sit.
    final showsGroupLoneStep =
        showsLoneStep &&
        blocks.whereType<TranscriptGroupBlock>().fold(0, (count, group) => count + group.steps.length) == 1;
    return AnimatedPadding(
      duration: context.isReducedMotion ? Duration.zero : transcriptMotionDuration,
      curve: transcriptMotionCurve,
      padding: blocks.isEmpty ? contentPadding.copyWith(top: 0, bottom: 0) : contentPadding,
      child: PregoReadableSelectionArea(
        key: selectionArea,
        child: TranscriptPresenceColumn(
          children: [
            for (final block in blocks)
              ...switch (block) {
                TranscriptPartsBlock(:final parts) => _buildParts(context: context, parts: parts),
                TranscriptGroupBlock() => [
                  TranscriptGroupWidget(
                    key: ValueKey(block.id),
                    projectId: projectId,
                    group: block,
                    showsLoneStep: showsGroupLoneStep,
                  ),
                ],
                TranscriptAgentTalkBlock() => [AgentTalkRow(key: ValueKey(block.id), talk: block)],
                TranscriptOneOffTaskBlock(:final id, :final task) => [OneOffTaskRow(key: ValueKey(id), task: task)],
                TranscriptSkillShareBlock(:final id, :final skillId, :final name) => [
                  SesoriSkillShareCard(key: ValueKey(id), skillId: skillId, name: name),
                ],
              },
          ],
        ),
      ),
    );
  }

  List<Widget> _buildParts({required BuildContext context, required List<MessagePart> parts}) {
    final widgets = <Widget>[];
    var index = 0;
    while (index < parts.length) {
      final part = parts[index];
      if (part is! MessagePartFile) {
        if (_isVisible(part)) widgets.add(_buildPart(context: context, part: part));
        index++;
        continue;
      }

      final run = <MessagePartFile>[];
      while (index < parts.length) {
        final candidate = parts[index];
        if (candidate is! MessagePartFile) break;
        run.add(candidate);
        index++;
      }
      final attachments = run.map((part) => part.attachment).whereType<MessageAttachment>().toList();
      if (attachments.isNotEmpty) {
        widgets.add(
          AttachmentCollectionWidget(
            key: ValueKey(run.first.id),
            sessionId: run.first.sessionID,
            attachments: attachments,
          ),
        );
      }
    }
    return widgets;
  }

  bool _isVisible(MessagePart part) => switch (part) {
    MessagePartText() ||
    MessagePartAgent() ||
    MessagePartRetry() ||
    MessagePartCompaction() ||
    MessagePartFile() => true,
    MessagePartReasoning() ||
    MessagePartTool() ||
    MessagePartSubtask() ||
    MessagePartStepStart() ||
    MessagePartStepFinish() ||
    MessagePartSnapshot() ||
    MessagePartPatch() => false,
  };

  Widget _buildPart({required BuildContext context, required MessagePart part}) {
    final streaming = streamingText[part.id];

    return switch (part) {
      MessagePartText(:final text) => TextPartWidget(
        key: ValueKey(part.id),
        text: streaming ?? text,
        isStreaming: streaming != null,
      ),
      MessagePartAgent(:final agentName) => AgentPartWidget(
        key: ValueKey(part.id),
        agentName: agentName,
      ),
      MessagePartRetry(:final attempt, :final retryError) => RetryPartWidget(
        key: ValueKey(part.id),
        attempt: attempt,
        retryError: retryError,
      ),
      MessagePartCompaction(:final state) => CompactionPartWidget(
        key: ValueKey(part.id),
        state: state,
        sinceMs: createdAtMs,
        streamingText: streaming,
      ),
      // Steps render in their group; the builder never puts them here.
      MessagePartReasoning() ||
      MessagePartTool() ||
      MessagePartSubtask() ||
      MessagePartStepStart() ||
      MessagePartStepFinish() ||
      MessagePartFile() ||
      MessagePartSnapshot() ||
      MessagePartPatch() => const SizedBox.shrink(),
    };
  }
}
