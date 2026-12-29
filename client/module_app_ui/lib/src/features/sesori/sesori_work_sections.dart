import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../session_list/session_list_headings.dart";
import "sesori_agent_parts.dart";

/// The open and blocked items of a work list as last shown, by id, so an
/// item that blocks or unblocks keeps its place until the user lets go.
typedef SesoriShownWork = ({List<String> open, List<String> blocked});

/// [openItems] and [blockedItems] split into the sections [shown] last held,
/// with new items added by their state, and what the sections now show.
({List<SesoriWorkItem> open, List<SesoriWorkItem> blocked, SesoriShownWork shown}) sesoriArrangeWork({
  required List<SesoriWorkItem> openItems,
  required List<SesoriWorkItem> blockedItems,
  required SesoriShownWork? shown,
}) {
  final byId = {
    for (final item in [...openItems, ...blockedItems]) item.id: item,
  };
  final last = shown ?? (open: const <String>[], blocked: const <String>[]);
  final known = {...last.open, ...last.blocked};
  List<SesoriWorkItem> section({required List<String> shownIds, required List<SesoriWorkItem> current}) => [
    for (final id in shownIds) ?byId[id],
    for (final item in current)
      if (!known.contains(item.id)) item,
  ];
  final open = section(shownIds: last.open, current: openItems);
  final blocked = section(shownIds: last.blocked, current: blockedItems);
  return (
    open: open,
    blocked: blocked,
    shown: (open: [for (final item in open) item.id], blocked: [for (final item in blocked) item.id]),
  );
}

/// Whether an arranged section holds an item whose state is no longer its
/// own.
bool sesoriWorkMisgrouped({required List<SesoriWorkItem> open, required List<SesoriWorkItem> blocked}) =>
    open.any((item) => item.state is! SesoriWorkItemOpen) ||
    blocked.any((item) => item.state is! SesoriWorkItemBlocked);

/// A work list's Open and Blocked sections, read-only, in the order
/// [sesoriArrangeWork] gave them.
class const SesoriActiveWorkSections({
  super.key,
  required final List<SesoriWorkItem> open,
  required final List<SesoriWorkItem> blocked,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (open.isNotEmpty) ...[
          SessionListHeading(heading: loc.sesoriWorkOpen(open.length), isFirst: true, action: null, accent: null),
          for (final item in open) _WorkCard(item: item),
        ],
        if (blocked.isNotEmpty) ...[
          SessionListHeading(
            heading: loc.sesoriWorkBlocked(blocked.length),
            isFirst: open.isEmpty,
            action: null,
            accent: null,
          ),
          for (final item in blocked) _WorkCard(item: item),
        ],
      ],
    );
  }
}

/// A work list's Done section, folded until the user unfolds it or it
/// [startsUnfolded]. It also unfolds when [startsUnfolded] turns true on an
/// open page, but never folds on its own, and the user's own choice wins while
/// the page is open.
class const SesoriDoneWorkSection({
  super.key,
  required final List<SesoriWorkItem> doneItems,
  required final bool isFirst,
  required final bool startsUnfolded,
}) extends StatefulWidget {
  @override
  State<SesoriDoneWorkSection> createState() => _SesoriDoneWorkSectionState();
}

class _SesoriDoneWorkSectionState() extends State<SesoriDoneWorkSection> {
  /// Whether the user picked Show or Hide on this page; `null` until they do.
  bool? _userShowsDone;
  late bool _hasUnfolded = widget.startsUnfolded;

  @override
  void didUpdateWidget(SesoriDoneWorkSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.startsUnfolded) _hasUnfolded = true;
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final secondary = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final showsDone = _userShowsDone ?? _hasUnfolded;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SessionListHeading(
          heading: loc.sesoriWorkDone(widget.doneItems.length),
          isFirst: widget.isFirst,
          action: (
            label: showsDone ? loc.sesoriWorkHideDone : loc.sesoriWorkShowDone,
            onTap: () => setState(() => _userShowsDone = !showsDone),
          ),
          accent: null,
        ),
        PregoAnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: showsDone
              ? PregoGroupedRows(
                  children: [
                    for (final item in widget.doneItems)
                      PregoGroupedRow(
                        iconDot: null,
                        key: Key("sesori-agent-done-${item.id}"),
                        icon: TablerRegular.circle_check,
                        title: Text(item.name),
                        subtitle: Text(
                          [
                            if (item.state case SesoriWorkItemCompleted(:final note?)) note,
                            if (item.state case SesoriWorkItemCompleted(:final completedAt))
                              context.formatTimestamp(completedAt),
                          ].join(" · "),
                          style: secondary,
                        ),
                      ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// A work item's card for its state, with the list's spacing below it.
class const _WorkCard({required final SesoriWorkItem item}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.lg),
    child: switch (item.state) {
      final SesoriWorkItemBlocked blocked => _BlockedItemCard(id: item.id, name: item.name, blocked: blocked),
      SesoriWorkItemOpen() || SesoriWorkItemCompleted() => _OpenItemCard(item: item),
    },
  );
}

/// An open work item with its steps.
class const _OpenItemCard({required final SesoriWorkItem item}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final summary = item.summary;
    final secondary = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final done = item.subtasks.where((subtask) => subtask.completedAt != null).length;
    return PregoContentCard(
      key: Key("sesori-agent-work-${item.id}"),
      // A work item's name, summary and steps can be selected and copied.
      child: PregoReadableSelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.name, style: prego.textTheme.textMd.bold.copyWith(color: prego.colors.textPrimary)),
            if (summary != null) Text(summary, style: secondary),
            if (item.subtasks.isNotEmpty) ...[
              Text(loc.sesoriWorkSubtasksDone(done, item.subtasks.length), style: secondary),
              const SizedBox(height: PregoSpacing.sm),
              for (final subtask in item.subtasks)
                PregoIconTextLine(
                  icon: subtask.completedAt == null ? TablerRegular.square_rounded : TablerRegular.square_rounded_check,
                  iconLabel: subtask.completedAt == null ? loc.sesoriWorkLineNotDone : loc.sesoriWorkLineDone,
                  text: subtask.text,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A blocked work item: why it waits, and one line per thing it waits on,
/// checked once that ended.
class const _BlockedItemCard({
  required final String id,
  required final String name,
  required final SesoriWorkItemBlocked blocked,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final secondary = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return PregoContentCard(
      key: Key("sesori-agent-blocked-$id"),
      // Like an open item, its name, reason and waits can be copied.
      child: PregoReadableSelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: prego.textTheme.textMd.bold.copyWith(color: prego.colors.textPrimary)),
            Text(blocked.reason, style: secondary),
            const SizedBox(height: PregoSpacing.sm),
            Text(loc.sesoriWorkWaitingOn, style: secondary),
            if (blocked.until case SesoriWorkUnblockLinks(:final links))
              for (final link in links) _linkLine(context: context, link: link),
            // Without waits, or after a refused one, the block lasts until
            // Sesori lifts it.
            if (blocked.waitsOnSesori)
              PregoIconTextLine(icon: TablerRegular.user_circle, iconLabel: null, text: loc.sesoriWorkSesoriDecides),
          ],
        ),
      ),
    );
  }

  static Widget _linkLine({required BuildContext context, required SesoriWorkLink link}) {
    final loc = context.loc;
    final label = switch (link) {
      SesoriWorkLinkPullRequest(:final number) => loc.sesoriWorkLinkPullRequest("$number"),
      SesoriWorkLinkWorkItem(:final itemName, agentName: final agent?) => loc.sesoriWorkLinkItem(itemName, agent),
      SesoriWorkLinkWorkItem(:final itemName, agentName: null) => loc.sesoriWorkLinkItemUnowned(itemName),
      SesoriWorkLinkTodo(:final title) => loc.sesoriWorkLinkTodo(title),
      SesoriWorkLinkQuestionPage(:final title) => loc.sesoriWorkLinkQuestion(title),
      SesoriWorkLinkTime(:final at) => loc.sesoriWorkLinkTime(sesoriWhenText(context: context, ms: at)),
      SesoriWorkLinkUnknown() => loc.sesoriWorkLinkUnknown,
    };
    return switch (link.resolution?.outcome) {
      null => PregoIconTextLine(icon: TablerRegular.circle, iconLabel: loc.sesoriWorkLineWaiting, text: label),
      SesoriWorkLinkOutcome.rejected => PregoIconTextLine(
        icon: TablerRegular.circle_x,
        iconLabel: null,
        text: loc.sesoriWorkLinkRejected(label),
      ),
      SesoriWorkLinkOutcome.cantDo => PregoIconTextLine(
        icon: TablerRegular.circle_x,
        iconLabel: null,
        text: loc.sesoriWorkLinkCantDo(label),
      ),
      SesoriWorkLinkOutcome.closed || SesoriWorkLinkOutcome.deleted => PregoIconTextLine(
        icon: TablerRegular.circle_x,
        iconLabel: loc.sesoriWorkLineNotDone,
        text: label,
      ),
      // The wait ended in a way only a newer app can name.
      SesoriWorkLinkOutcome.unknown => PregoIconTextLine(icon: TablerRegular.circle, iconLabel: null, text: label),
      SesoriWorkLinkOutcome.approved ||
      SesoriWorkLinkOutcome.merged ||
      SesoriWorkLinkOutcome.completed ||
      SesoriWorkLinkOutcome.done ||
      SesoriWorkLinkOutcome.answered ||
      SesoriWorkLinkOutcome.reached => PregoIconTextLine(
        icon: TablerRegular.circle_check,
        iconLabel: loc.sesoriWorkLineDone,
        text: label,
      ),
    };
  }
}
