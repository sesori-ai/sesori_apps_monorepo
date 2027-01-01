import "dart:async";

import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../widgets/markdown_styles.dart";
import "../../sesori/sesori_chat_actions.dart";
import "../session_detail_presentation_scope.dart";
import "sesori_failure_card.dart";
import "text_part_widget.dart";

/// A card in Sesori's chat for something that happened around it: a check-in,
/// a duty that ran, a skill an agent learned, answers sent. A bold title says
/// what happened and the [body], as Markdown, the details.
class const SesoriNoticeCard({
  super.key,
  required final IconData icon,
  required final String title,
  required final String? body,

  /// Under the body, such as the Undo of a shared skill.
  required final Widget? action,

  /// Opens what the card is about; null leaves it a plain surface.
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final onTap = this.onTap;
    final body = this.body;
    final action = this.action;
    final borderRadius = BorderRadius.circular(PregoRadius.x2l);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: PregoSpacing.xs,
      children: [
        Row(
          spacing: PregoSpacing.sm,
          children: [
            Icon(icon, size: PregoIconSize.sm, color: prego.colors.textSecondary),
            Expanded(
              child: Text(title, style: prego.textTheme.textSm.bold.copyWith(color: prego.colors.textPrimary)),
            ),
          ],
        ),
        if (body != null) TextPartWidget(text: body),
        ?action,
      ],
    );
    final card = PregoTappable(
      onTap: onTap,
      selectableText: true,
      borderRadius: borderRadius,
      containerBuilder: (Widget child) => DecoratedBox(
        decoration: BoxDecoration(
          color: prego.colors.bgSecondary,
          border: Border.all(color: prego.colors.borderSecondary),
          borderRadius: borderRadius,
        ),
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.all(PregoSpacing.lg),
        child: switch (onTap) {
          null => content,
          // The chevron says the card opens something, as a list row's does.
          _ => Row(
            children: [
              Expanded(child: content),
              const SizedBox(width: PregoSpacing.md),
              Icon(TablerRegular.chevron_right, size: PregoIconSize.md, color: prego.colors.textTertiary),
            ],
          ),
        },
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: PregoSpacing.xs),
      child: onTap == null ? card : Semantics(button: true, child: card),
    );
  }
}

/// The card where Sesori shared the skill [name] ([skillId]) with everyone,
/// with Undo when the chat's shell can take it back.
class const SesoriSkillShareCard({super.key, required final String skillId, required final String name})
    extends StatefulWidget {
  /// Finds the Undo button in widget tests.
  static const undoKey = ValueKey("skillShare.undo");

  @override
  State<SesoriSkillShareCard> createState() => _SesoriSkillShareCardState();
}

class _SesoriSkillShareCardState() extends State<SesoriSkillShareCard> {
  bool _undoing = false;

  /// What the last Undo came to; null before one finishes.
  SkillShareUndo? _outcome;

  Future<void> _undoShare({required SesoriChatActions actions}) async {
    setState(() => _undoing = true);
    final outcome = await actions.undoSkillShare(skillId: widget.skillId);
    if (!mounted) return;
    setState(() {
      _undoing = false;
      _outcome = outcome;
    });
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final actions = SesoriChatActions.maybeOf(context);
    final note = switch (_outcome) {
      null => null,
      SkillShareUndo.undone => loc.sesoriSkillShareUndone,
      SkillShareUndo.alreadyUndone => loc.sesoriSkillShareAlreadyUndone,
      SkillShareUndo.skillGone => loc.sesoriSkillShareGone,
      SkillShareUndo.failed => loc.sesoriSkillShareUndoFailed,
    };
    // Only a failure leaves something to try again.
    final canUndo = _outcome == null || _outcome == SkillShareUndo.failed;
    return SesoriNoticeCard(
      icon: TablerRegular.users,
      title: loc.sesoriSkillShared,
      body: loc.sesoriSkillSharedBody(widget.name),
      // Size changes ease, so the card grows into its note.
      action: PregoAnimatedSize(
        duration: pregoPointerEnterDuration,
        alignment: AlignmentDirectional.topStart,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: PregoSpacing.xs,
          children: [
            if (note != null)
              Text(
                note,
                style: prego.textTheme.textSm.regular.copyWith(
                  color: _outcome == SkillShareUndo.failed ? prego.colors.textErrorPrimary : prego.colors.textSecondary,
                ),
              ),
            if (actions != null && canUndo)
              PregoButtonsSolid(
                key: SesoriSkillShareCard.undoKey,
                label: loc.sesoriSkillShareUndo,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.xs,
                onPressed: _undoing ? null : () => unawaited(_undoShare(actions: actions)),
              ),
          ],
        ),
      ),
      onTap: null,
    );
  }
}

/// A divider line in Sesori's chat for a change to Sesori itself, such as
/// "Sesori now runs on Codex · 9 Dec".
class const SesoriNoticeDivider({super.key, required final String label}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: PregoSpacing.md),
      child: Row(
        // A label shorter than its share leaves room over: keep the line centred.
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: PregoSpacing.md,
        children: [
          const Expanded(child: PregoDivider(flat: true)),
          Flexible(
            flex: 4,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textTertiary),
            ),
          ),
          const Expanded(child: PregoDivider(flat: true)),
        ],
      ),
    );
  }
}

/// The row a Sesori notice shows as in the chat, created at [createdAtMs], or
/// null for a kind that keeps the plain automation card.
Widget? sesoriNoticeRow({
  required BuildContext context,
  required SesoriNotice notice,
  required String summary,
  required int? createdAtMs,

  /// The chat's project, where a moved conversation's earlier one stays.
  required String? projectId,
}) {
  final loc = context.loc;
  final actions = SesoriChatActions.maybeOf(context);
  String dated(String label) => switch (createdAtMs) {
    final ms? => "$label · ${context.dateFormatFor(skeleton: "MMMd").format(DateTime.fromMillisecondsSinceEpoch(ms))}",
    null => label,
  };
  Widget card({required IconData icon, required String title, required String? body, required VoidCallback? onTap}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl),
        child: SesoriNoticeCard(icon: icon, title: title, body: body, action: null, onTap: onTap),
      );
  Widget divider({required String label}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl),
    child: SesoriNoticeDivider(label: dated(label)),
  );
  return switch (notice) {
    SesoriNoticeHarnessSet(:final harnessName) => divider(label: loc.sesoriHarnessSet(harnessName)),
    SesoriNoticeSesoriRestarted(:final harnessName) => divider(label: loc.sesoriRestarted(harnessName)),
    // Sesori's findings follow as its reply.
    SesoriNoticeCheckIn() => card(icon: TablerRegular.sun, title: loc.sesoriNoticeCheckIn, body: null, onTap: null),
    SesoriNoticeDutyFired(:final dutyName, :final itemName, :final subtaskCount) => card(
      icon: TablerRegular.calendar_time,
      title: loc.sesoriNoticeDutyFired(dutyName),
      body: loc.sesoriNoticeDutyFiredBody(itemName, subtaskCount),
      onTap: null,
    ),
    SesoriNoticeDutyOutputAdded(:final dutyName, :final itemName) => card(
      icon: TablerRegular.calendar_time,
      title: loc.sesoriNoticeDutyFired(dutyName),
      body: loc.sesoriNoticeDutyOutputAddedBody(itemName),
      onTap: null,
    ),
    // The summary counts the tasks and says how many were switched off.
    SesoriNoticeReassignDuties() => card(
      icon: TablerRegular.repeat,
      title: summary,
      body: null,
      onTap: null,
    ),
    SesoriNoticeSkillLearned(:final name, :final agentName) => card(
      icon: TablerRegular.school,
      title: loc.sesoriNoticeSkillLearned(agentName),
      body: loc.sesoriNoticeSkillLearnedBody(name, agentName),
      onTap: null,
    ),
    SesoriNoticePagesAnswered(:final pageIds, :final todoIds) => card(
      icon: TablerRegular.checks,
      title: loc.sesoriNoticePagesAnswered,
      body: summary,
      // Pages lead; a card with only To-do outcomes opens those.
      onTap: switch ((actions, pageIds, todoIds)) {
        (null, _, _) || (_, [], []) => null,
        (final actions?, [], _) => () => actions.openSettledTodos(todoIds: todoIds),
        (final actions?, _, _) => () => actions.openAnsweredPages(pageIds: pageIds),
      },
    ),
    // The summary names the duty; its notice carries only the id.
    SesoriNoticeDutyScriptFailing(:final lastLines) => card(
      icon: TablerRegular.alert_triangle,
      title: loc.sesoriNoticeDutyScriptFailing,
      body: [summary, if (lastLines.isNotEmpty) _codeBlock(lines: lastLines)].join("\n\n"),
      onTap: null,
    ),
    SesoriNoticeTodoQuestion(:final todoId, :final todoTitle, :final question) => card(
      icon: TablerRegular.help,
      title: loc.sesoriNoticeTodoQuestion(markdownLinePlainText(line: todoTitle)),
      // The wire's question is the user's optional refine note.
      body: question.trim().isEmpty ? null : question,
      onTap: actions == null ? null : () => actions.openTodo(todoId: todoId),
    ),
    // The earlier conversation stays in this one's project.
    SesoriNoticeHarnessChanged(:final harnessName, :final previousSessionId) => card(
      icon: TablerRegular.arrows_exchange,
      title: loc.sesoriNoticeHarnessChanged(harnessName),
      body: projectId == null ? null : loc.sesoriNoticeHarnessChangedBody,
      onTap: switch (projectId) {
        null => null,
        final projectId => () => SessionDetailPresentationScope.read(context).openSession(
          projectId: projectId,
          sessionId: previousSessionId,
          sessionTitle: null,
          readOnly: true,
        ),
      },
    ),
    SesoriNoticeFailure() => SesoriFailureCard(text: summary),
    final SesoriNoticeOneOffTaskEnded task => card(
      icon: TablerRegular.subtask,
      title: switch (task.done) {
        true => loc.sesoriOneOffTaskDone(task.name, task.harnessName),
        false => loc.sesoriOneOffTaskNotFinished(task.name, task.harnessName),
      },
      body: task.preview,
      onTap: () => SessionDetailPresentationScope.read(context).openSession(
        projectId: task.projectId,
        sessionId: task.sessionId,
        sessionTitle: task.name,
        readOnly: false,
      ),
    ),
    SesoriNoticeAgentMessage() ||
    SesoriNoticeWorkChanged() ||
    SesoriNoticeContinueWork() ||
    SesoriNoticeAgentStalled() ||
    SesoriNoticeQuestionGuidance() ||
    SesoriNoticeBridgeRestarted() ||
    SesoriNoticeFormsDeclined() ||
    SesoriNoticeUnknown() => null,
  };
}

/// [lines] as a fenced Markdown code block, with a fence longer than any run
/// of backticks in them so the output cannot close it.
String _codeBlock({required List<String> lines}) {
  final text = lines.join("\n");
  final longestRun = RegExp("`+")
      .allMatches(text)
      .fold(0, (longest, run) => run.end - run.start > longest ? run.end - run.start : longest);
  final fence = "`" * (longestRun < 3 ? 3 : longestRun + 1);
  return "$fence\n$text\n$fence";
}
