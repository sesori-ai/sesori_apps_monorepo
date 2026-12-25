import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../session_detail_presentation_scope.dart";
import "reasoning_part_card.dart";
import "subtask_part_widget.dart";
import "tool_part_widget.dart";
import "transcript_live_row.dart";
import "transcript_motion.dart";
import "transcript_rolling_line.dart";

/// A run of tool, thinking and sub-agent steps: one summary row, with each
/// running step below it as a live row until it finishes and folds into the
/// summary, whose count rolls to take it in.
///
/// Tapping the summary opens the finished steps outside the transcript, so a
/// long group never pushes the conversation around: an anchored popover under
/// a pointer, a sheet under touch.
class const TranscriptGroupWidget({
  super.key,
  required final String? projectId,
  required final TranscriptGroupBlock group,

  /// Whether a group of one step shows that step's row in place of a
  /// one-step summary. An Automation card's does, so a lone background report
  /// reads, and opens, at a glance.
  required final bool showsLoneStep,
}) extends StatelessWidget {
  /// The popover's size: wide enough for a command, short enough to stay a
  /// glance; past the height its steps scroll.
  static const double panelWidth = 588;
  static const double panelMaxHeight = 480;

  @override
  Widget build(BuildContext context) {
    // A lone step keeps its key whether it runs or has finished, so its live
    // row settles in place instead of folding into a summary.
    if (group.steps case [final step] when showsLoneStep) {
      return TranscriptPresenceColumn(children: [_step(step: step)]);
    }
    final finishedCount = group.finishedSteps.length;
    return TranscriptPresenceColumn(
      children: [
        if (finishedCount > 0) _summary(context: context, finishedCount: finishedCount),
        for (final step in group.runningSteps) _step(step: step),
      ],
    );
  }

  Widget _summary({required BuildContext context, required int finishedCount}) {
    final prego = context.prego;
    Widget button({required VoidCallback onPressed, required bool open}) => TextButton(
      key: ValueKey("transcriptGroup.toggle.${group.id}"),
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: prego.colors.textSecondary,
        // The chevron's slot already insets the start; the end mirrors it so
        // the target and its hover run past the label instead of stopping at it.
        padding: EdgeInsetsDirectional.only(end: prego.spacing.md),
        // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
        minimumSize: PregoInteractionScope.of(context) == PregoInteractionMode.pointer
            ? const Size(44, 28)
            : const Size(44, 44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        alignment: AlignmentDirectional.centerStart,
        // The default stadium hover reads as a pill across the whole row.
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PregoRadius.xs)),
      ),
      child: _SummaryRow(finishedCount: finishedCount, open: open),
    );
    // Spaced as a step row is.
    return Padding(
      key: const ValueKey("transcriptGroup.summary"),
      padding: const EdgeInsets.symmetric(vertical: TranscriptStepRow.stepGap),
      // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: presenter
      child: switch (PregoInteractionScope.of(context)) {
        PregoInteractionMode.pointer => _OpenState(
          builder: (context, opened, setOpened) => PregoPopover(
            popoverWidth: panelWidth,
            popoverMaxHeight: panelMaxHeight,
            contentScrolls: false,
            onClosed: () => setOpened(null),
            popoverBorderRadius: PregoRadius.xl,
            hasPageHalo: true,
            // Hangs from the summary's start, so it stays over the transcript.
            placement: AnchoredPanelPlacement.atCorner,
            triggerBuilder: (_, open) => button(
              open: opened() != null,
              onPressed: () {
                setOpened(_PanelSource.of(context));
                open();
              },
            ),
            contentBuilder: (_, close) => switch (opened()) {
              final source? => _panel(source: source, close: close, padding: EdgeInsets.all(prego.spacing.lg)),
              null => const SizedBox.shrink(),
            },
          ),
        ),
        PregoInteractionMode.touch => button(
          open: false,
          onPressed: () {
            final source = _PanelSource.of(context);
            showPregoModal<void>(
              context: context,
              title: context.loc.transcriptSummarySteps(finishedCount),
              builder: (sheetContext) =>
                  _panel(source: source, close: () => sheetContext.pop(), padding: EdgeInsets.zero),
            );
          },
        ),
      },
    );
  }

  /// The finished steps, as they were when the group opened. The panel is a
  /// route of its own, so it takes the session page's scope and cubit along
  /// from [source], and its own selection area. Opening a sub-agent leaves the
  /// session, so the panel [close]s first rather than waiting under the next
  /// page.
  Widget _panel({required _PanelSource source, required VoidCallback close, required EdgeInsetsGeometry padding}) {
    final _PanelSource(:scope, :cubit) = source;
    return scope.around(
      openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {
        close();
        scope.openSession(projectId: projectId, sessionId: sessionId, sessionTitle: sessionTitle, readOnly: readOnly);
      },
      child: BlocProvider.value(
        value: cubit,
        child: PregoReadableSelectionArea(
          child: Padding(
            padding: padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final step in group.finishedSteps) _step(step: step)],
            ),
          ),
        ),
      ),
    );
  }

  Widget _step({required TranscriptStep step}) => switch (step) {
    TranscriptToolStep(:final part) => ToolPartWidget(key: ValueKey(step.id), part: part),
    final TranscriptThinkingStep step => _ThinkingRow(key: ValueKey(step.id), step: step),
    TranscriptSubAgentStep(:final part, :final childSession, :final status) => SubtaskPartWidget(
      key: ValueKey(step.id),
      projectId: projectId,
      part: part,
      childSession: childSession,
      status: status,
    ),
  };
}

/// Sesori thinks about its own instructions and tools, so its chat shows only
/// that it thinks; any other session shows the words.
class const _ThinkingRow({super.key, required final TranscriptThinkingStep step}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ReasoningPartCard(
    text: step.text,
    isStreaming: step.status == TranscriptStepStatus.running,
    showsWords: context.select(
      (SessionDetailCubit cubit) => switch (cubit.state) {
        SessionDetailLoaded(:final sesoriChatMatch) => sesoriChatMatch != SesoriChatMatch.sesoriChat,
        SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => true,
      },
    ),
    partId: step.part.id,
    messageId: step.part.messageID,
  );
}

/// The keys of a summary line's segments.
enum _SummarySegment() {
  steps,
}

/// What a panel takes from the session page. Read when the group opens,
/// while its row is live: the panel is a route that can outlive the row, as
/// when the row scrolls away under an open sheet.
class const _PanelSource._({
  required final SessionDetailPresentationScope scope,
  required final SessionDetailCubit cubit,
}) {
  factory of(BuildContext context) => _PanelSource._(
    scope: SessionDetailPresentationScope.read(context),
    cubit: context.read<SessionDetailCubit>(),
  );
}

/// The open popover's source, null while closed, for a trigger that shows it.
///
/// [builder] gets a getter rather than the value: the popover's route keeps
/// the content builder from before the tap, so it reads the source when it
/// builds.
class const _OpenState({
  required final Widget Function(
    BuildContext context,
    _PanelSource? Function() opened,
    ValueChanged<_PanelSource?> setOpened,
  )
  builder,
}) extends StatefulWidget {
  @override
  State<_OpenState> createState() => _OpenStateState();
}

class _OpenStateState() extends State<_OpenState> {
  _PanelSource? _opened;

  @override
  Widget build(BuildContext context) => widget.builder(context, () => _opened, (value) {
    if (mounted) setState(() => _opened = value);
  });
}

class const _SummaryRow({required final int finishedCount, required final bool open}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final style = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    // Hugs its text, so the popover centres under the summary, not the row.
    // The chevron sits in a step row's icon slot, so the text lines up.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: TranscriptLiveSparkle.size,
          child: AnimatedRotation(
            turns: open ? 0.25 : 0,
            duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: Icon(TablerRegular.chevron_right, size: PregoIconSize.sm, color: style.color),
          ),
        ),
        SizedBox(width: prego.spacing.md),
        // Rolls its count as a live row folds in; ellipsizes on a narrow screen.
        Flexible(
          child: TranscriptRollingLine(
            segments: [(key: _SummarySegment.steps, text: context.loc.transcriptSummarySteps(finishedCount))],
            style: style,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
