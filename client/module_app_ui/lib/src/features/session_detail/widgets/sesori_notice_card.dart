import "dart:async";

import "package:intl/intl.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../sesori/sesori_chat_actions.dart";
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

enum _UndoState() {
  idle,
  undoing,
  undone,
  failed,
}

class _SesoriSkillShareCardState() extends State<SesoriSkillShareCard> {
  _UndoState _undo = _UndoState.idle;

  Future<void> _undoShare({required SesoriChatActions actions}) async {
    setState(() => _undo = _UndoState.undoing);
    final undone = await actions.undoSkillShare(skillId: widget.skillId);
    if (!mounted) return;
    setState(() => _undo = undone ? _UndoState.undone : _UndoState.failed);
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final actions = SesoriChatActions.maybeOf(context);
    final note = switch (_undo) {
      _UndoState.undone => loc.sesoriSkillShareUndone,
      _UndoState.failed => loc.sesoriSkillShareUndoFailed,
      _UndoState.idle || _UndoState.undoing => null,
    };
    return SesoriNoticeCard(
      icon: TablerRegular.users,
      title: loc.sesoriSkillShared,
      body: loc.sesoriSkillSharedBody(widget.name),
      // Size changes ease, so the card grows into its note.
      action: AnimatedSize(
        duration: context.isReducedMotion ? Duration.zero : pregoPointerEnterDuration,
        alignment: AlignmentDirectional.topStart,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: PregoSpacing.xs,
          children: [
            if (note != null)
              Text(
                note,
                style: prego.textTheme.textSm.regular.copyWith(
                  color: _undo == _UndoState.failed ? prego.colors.textErrorPrimary : prego.colors.textSecondary,
                ),
              ),
            if (actions != null && _undo != _UndoState.undone)
              PregoButtonsSolid(
                key: SesoriSkillShareCard.undoKey,
                label: loc.sesoriSkillShareUndo,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.xs,
                onPressed: _undo == _UndoState.undoing ? null : () => unawaited(_undoShare(actions: actions)),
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
}) {
  final loc = context.loc;
  final actions = SesoriChatActions.maybeOf(context);
  String dated(String label) => switch (createdAtMs) {
    final ms? => "$label · ${DateFormat.MMMd(loc.localeName).format(DateTime.fromMillisecondsSinceEpoch(ms))}",
    null => label,
  };
  Widget card({required IconData icon, required String title, required String? body, required VoidCallback? onTap}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl),
        child: SesoriNoticeCard(icon: icon, title: title, body: body, action: null, onTap: onTap),
      );
  return switch (notice) {
    SesoriNoticeHarnessSet(:final harnessName) => SesoriNoticeDivider(label: dated(loc.sesoriHarnessSet(harnessName))),
    SesoriNoticeSesoriRestarted(:final harnessName) => SesoriNoticeDivider(
      label: dated(loc.sesoriRestarted(harnessName)),
    ),
    // Sesori's findings follow as its reply.
    SesoriNoticeCheckIn() => card(icon: TablerRegular.sun, title: loc.sesoriNoticeCheckIn, body: null, onTap: null),
    SesoriNoticeDutyFired(:final dutyName, :final itemName, :final subtaskCount) => card(
      icon: TablerRegular.calendar_time,
      title: loc.sesoriNoticeDutyFired(dutyName),
      body: loc.sesoriNoticeDutyFiredBody(itemName, subtaskCount),
      onTap: null,
    ),
    SesoriNoticeReassignDuties(:final dutyIds) => card(
      icon: TablerRegular.repeat,
      title: loc.sesoriNoticeReassignDuties(dutyIds.length),
      body: null,
      onTap: null,
    ),
    SesoriNoticeSkillLearned(:final name, :final agentName) => card(
      icon: TablerRegular.school,
      title: loc.sesoriNoticeSkillLearned(agentName),
      body: loc.sesoriNoticeSkillLearnedBody(name, agentName),
      onTap: null,
    ),
    SesoriNoticePagesAnswered(:final pageIds) => card(
      icon: TablerRegular.checks,
      title: loc.sesoriNoticePagesAnswered,
      body: summary,
      onTap: actions == null || pageIds.isEmpty ? null : () => actions.openAnsweredPages(pageIds: pageIds),
    ),
    SesoriNoticeAgentMessage() ||
    SesoriNoticeWorkChanged() ||
    SesoriNoticeQuestionGuidance() ||
    SesoriNoticeUnknown() => null,
  };
}
