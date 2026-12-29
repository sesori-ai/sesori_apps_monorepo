import "dart:async";
import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "../../platform/external_link_opener.dart";
import "../../widgets/markdown_styles.dart";
import "../../widgets/voice_field_input.dart";
import "../../widgets/voice_fields.dart";
import "../../widgets/voice_text_field.dart";
import "../issue_report/issue_report_editor_view.dart";
import "../mcp/mcp_sign_in_sheet.dart";
import "../session_detail/question_page/question_page_question.dart";
import "../session_detail/question_page/question_page_screen.dart";
import "../session_detail/session_detail_presentation_scope.dart";
import "../session_list/session_list_headings.dart";
import "sesori_inbox_item_menu.dart";
import "sesori_status_view.dart";

part "sesori_approval_views.dart";

/// Links in the lists' Markdown open as on a page, a file through the
/// [InboxCubit].
MarkdownTapLinkCallback _inboxLinkTapHandler({
  required BuildContext context,
  required ExternalLinkOpener openExternalLink,
  required FilePreviewCubitFactory createFilePreviewCubit,
}) => buildPageLinkTapHandler(
  context: context,
  openExternalLink: openExternalLink,
  openFile: ({required raw}) => context.read<InboxCubit>().openFileReference(raw: raw),
  createFilePreviewCubit: createFilePreviewCubit,
);

/// The Inbox tab: the approvals pinned on top, then every question page and
/// To-do that waits on the user, most urgent first, then what the user
/// answered and closed lately. A page's row opens it through [onOpenPage]; a
/// To-do's row or approval card opens it through [onOpenTodo]. Its heading,
/// with the open count, scrolls away with the list, behind whatever its host
/// lays over its top. Loading, failing and the list cross-fade into each
/// other.
class const SesoriInboxView({
  super.key,
  required final void Function({required SesoriInboxPage page}) onOpenPage,
  required final void Function({required SesoriInboxTodo todo}) onOpenTodo,

  /// Whether the tab names itself over its list; a host whose tab strip
  /// already names it and counts what waits leaves it out.
  required final bool showsHeading,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final state = context.watch<InboxCubit>().state;
    final openCount = switch (state) {
      final InboxLoaded loaded => loaded.waitingCount,
      InboxLoading() || InboxLoadFailed() => null,
    };
    final duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);
    final heading = !showsHeading
        ? null
        : Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              PregoSpacing.xl,
              PregoSpacing.lg,
              PregoSpacing.xl,
              PregoSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    loc.sesoriTabInbox,
                    style: prego.textTheme.textXl.bold.copyWith(color: prego.colors.textPrimary),
                  ),
                ),
                AnimatedOpacity(
                  opacity: openCount == null ? 0 : 1,
                  duration: duration,
                  child: _Pill(label: loc.sesoriInboxOpenCount(openCount ?? 0)),
                ),
              ],
            ),
          );
    // Loading and failing have nothing to scroll: the heading stays above them.
    Widget unscrolled({required Key key, required Widget child}) => SafeArea(
      key: key,
      bottom: false,
      left: false,
      right: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?heading,
          Expanded(child: child),
        ],
      ),
    );
    return AnimatedSwitcher(
      duration: duration,
      child: switch (state) {
        InboxLoading() => unscrolled(
          key: const ValueKey("loading"),
          child: const Center(child: PregoActivityIndicator(color: null)),
        ),
        InboxLoadFailed() => unscrolled(
          key: const ValueKey("failed"),
          child: SesoriStatusView(
            leading: null,
            title: loc.sesoriInboxLoadFailed,
            body: null,
            actions: [
              PregoButtonsSolid(
                label: loc.sesoriRetry,
                hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                size: PregoButtonsSolidSize.md,
                onPressed: () => unawaited(context.read<InboxCubit>().refresh()),
              ),
            ],
          ),
        ),
        final InboxLoaded state => KeyedSubtree(
          key: const ValueKey("loaded"),
          child: _InboxItems(loaded: state, heading: heading, onOpenPage: onOpenPage, onOpenTodo: onOpenTodo),
        ),
      },
    );
  }
}

class const _Pill({required final String label}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: prego.colors.borderPrimary),
        borderRadius: BorderRadius.circular(PregoRadius.full),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.lg, vertical: PregoSpacing.xs),
        child: Text(label, style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary)),
      ),
    );
  }
}

/// A scrolling list of keyed rows under its [heading], when it has one, that
/// open and close as they come and go, with [empty] fading in once the last
/// row has closed. It starts below the host's top safe area and scrolls
/// behind it.
class const _InboxList({
  required final Widget? heading,
  required final List<_InboxEntry> entries,
  required final Key Function(_InboxEntry entry) entryKey,
  required final Widget Function(BuildContext context, int index, _InboxEntry entry) entryBuilder,
  required final String empty,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final heading = this.heading;
    return CustomScrollView(
      // Every tab stays built; none may take the route's primary controller.
      primary: false,
      slivers: [
        SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).top)),
        if (heading != null) SliverToBoxAdapter(child: heading),
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(
            PregoSpacing.xl,
            PregoSpacing.xl,
            PregoSpacing.xl,
            PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
          ),
          sliver: SliverMainAxisGroup(
            slivers: [
              PregoAnimatedSliverList<_InboxEntry>(
                items: entries,
                itemKey: entryKey,
                itemBuilder: entryBuilder,
                slidesWhenMoved: (_) => false,
                slidesBehind: (_) => false,
              ),
              if (entries.isEmpty) SliverFillRemaining(hasScrollBody: false, child: _EmptyText(text: empty)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Fades in once departing rows have had time to close.
class const _EmptyText({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: context.isReducedMotion ? Duration.zero : pregoAnimatedListItemDuration * 2,
    curve: const Interval(0.5, 1),
    builder: (context, opacity, child) => Opacity(opacity: opacity, child: child),
    child: Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
      ),
    ),
  );
}

// The list.

sealed class const _InboxEntry();

/// The heading over the approvals pinned on top.
final class const _ApprovalsHeadingEntry({required final int count}) extends _InboxEntry;

final class const _ApprovalEntry({required final SesoriInboxTodo todo, required final SesoriInboxApproval approval})
    extends _InboxEntry;

/// The heading over the open items of one priority, with how many there are.
final class const _PriorityHeadingEntry({required final SesoriInboxPriority priority, required final int count})
    extends _InboxEntry;

final class const _OpenEntry({required final InboxOpenItem item}) extends _InboxEntry;

/// The heading over the agents' bug reports for Sesori, which wait apart from
/// the user's To-dos.
final class const _IssueReportsHeadingEntry({required final int count}) extends _InboxEntry;

final class const _IssueReportEntry({required final InboxOpenTodo item}) extends _InboxEntry;

/// The Snoozed heading, which folds the snoozed items under it.
final class const _SnoozedHeadingEntry({required final int count, required final bool expanded}) extends _InboxEntry;

final class const _SnoozedEntry({required final InboxOpenItem item}) extends _InboxEntry;

/// The With Sesori heading, which folds what Sesori or an agent still acts on
/// under it.
final class const _WithSesoriHeadingEntry({required final int count, required final bool expanded}) extends _InboxEntry;

final class const _WithSesoriEntry({required final InboxOpenItem item, required final _Outcome outcome})
    extends _InboxEntry;

/// Stands where the open items were while snoozed or settled ones show below.
final class const _NoneOpenEntry() extends _InboxEntry;

/// The Answered heading, which folds the settled pages under it.
final class const _AnsweredHeadingEntry({required final int count, required final bool expanded}) extends _InboxEntry;

/// A settled page and how it settled.
final class const _AnsweredEntry({required final SesoriInboxPage page, required final _Outcome outcome})
    extends _InboxEntry;

final class const _OlderPagesEntry({required final InboxOlder older}) extends _InboxEntry;

/// The Closed heading, which folds the settled To-dos under it.
final class const _ClosedHeadingEntry({required final int count, required final bool expanded}) extends _InboxEntry;

final class const _ClosedTodoEntry({required final SesoriInboxTodo todo, required final _Outcome outcome})
    extends _InboxEntry;

final class const _OlderTodosEntry({required final InboxOlder older}) extends _InboxEntry;

class const _InboxItems({
  required final InboxLoaded loaded,
  required final Widget? heading,
  required final void Function({required SesoriInboxPage page}) onOpenPage,
  required final void Function({required SesoriInboxTodo todo}) onOpenTodo,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final InboxLoaded(
      :openTodos,
      :closedPages,
      :settledPageCount,
      :olderPages,
      :closedTodos,
      :settledTodoCount,
      :olderTodos,
      :expandedSections,
    ) = loaded;
    // Each priority's open items under its heading, most urgent first.
    final sections = <SesoriInboxPriority, List<InboxOpenItem>>{};
    for (final item in loaded.openItems) {
      (sections[_sectionOf(priority: _priorityOf(item: item))] ??= []).add(item);
    }
    final withSesori = loaded.withSesoriItems;
    final withSesoriExpanded = expandedSections.contains(InboxSettledSection.withSesori);
    // One the user sent back without ending it is still open, so it is not
    // among the settled.
    final settledPagesWithSesori = loaded.handedOverPages.where((page) => page.state is! SesoriInboxPagePending).length;
    final answeredCount = math.max(settledPageCount - settledPagesWithSesori, closedPages.length);
    final settledWithSesori = loaded.handedOverTodos.where((todo) => todo.state is! SesoriInboxTodoOpen).length;
    final closedCount = math.max(settledTodoCount - settledWithSesori, closedTodos.length);
    final answeredExpanded = expandedSections.contains(InboxSettledSection.answeredPages);
    final closedExpanded = expandedSections.contains(InboxSettledSection.closedTodos);
    final snoozed = loaded.snoozedItems;
    final issueReports = loaded.issueReports;
    final snoozedExpanded = expandedSections.contains(InboxSettledSection.snoozed);
    // Approvals wait on top: an agent is blocked until the user answers.
    final approvals = [
      for (final todo in openTodos)
        if (todo.kind case final SesoriInboxApproval approval) _ApprovalEntry(todo: todo, approval: approval),
    ];
    final entries = <_InboxEntry>[
      if (approvals.isNotEmpty) ...[
        _ApprovalsHeadingEntry(count: approvals.length),
        ...approvals,
      ],
      for (final priority in _sections)
        if (sections[priority] case final items?) ...[
          _PriorityHeadingEntry(priority: priority, count: items.length),
          for (final item in items) _OpenEntry(item: item),
        ],
      // Bug reports are not the user's work: nothing waits for them above them.
      if (approvals.isEmpty &&
          sections.isEmpty &&
          issueReports.length + snoozed.length + withSesori.length + answeredCount + closedCount > 0)
        const _NoneOpenEntry(),
      if (issueReports.isNotEmpty) ...[
        _IssueReportsHeadingEntry(count: issueReports.length),
        for (final item in issueReports) _IssueReportEntry(item: item),
      ],
      if (snoozed.isNotEmpty) _SnoozedHeadingEntry(count: snoozed.length, expanded: snoozedExpanded),
      if (snoozedExpanded)
        for (final item in snoozed) _SnoozedEntry(item: item),
      if (withSesori.isNotEmpty) _WithSesoriHeadingEntry(count: withSesori.length, expanded: withSesoriExpanded),
      if (withSesoriExpanded)
        for (final item in withSesori)
          if (_withSesoriOutcome(item: item, loc: loc) case final outcome?)
            _WithSesoriEntry(item: item, outcome: outcome),
      if (answeredCount > 0) _AnsweredHeadingEntry(count: answeredCount, expanded: answeredExpanded),
      if (answeredExpanded) ...[
        for (final page in closedPages)
          if (_pageOutcome(page: page, loc: loc) case (:final tag, :final detail))
            _AnsweredEntry(
              page: page,
              outcome: (tag: tag, detail: _resultLine(result: page.result) ?? detail),
            ),
        if (olderPages is! InboxOlderNone) _OlderPagesEntry(older: olderPages),
      ],
      if (closedCount > 0) _ClosedHeadingEntry(count: closedCount, expanded: closedExpanded),
      if (closedExpanded) ...[
        for (final todo in closedTodos)
          if (_todoOutcome(todo: todo, loc: loc) case (:final tag, :final detail))
            _ClosedTodoEntry(
              todo: todo,
              outcome: (tag: tag, detail: _resultLine(result: todo.result) ?? detail),
            ),
        if (olderTodos is! InboxOlderNone) _OlderTodosEntry(older: olderTodos),
      ],
    ];
    bool isLast({required int index, required bool Function(_InboxEntry entry) sameGroup}) =>
        index == entries.length - 1 || !sameGroup(entries[index + 1]);
    return _InboxList(
      heading: heading,
      entries: entries,
      empty: loc.sesoriInboxEmpty,
      // An item handed over or settling is a new row under With Sesori,
      // Answered or Closed.
      entryKey: (entry) => switch (entry) {
        _ApprovalsHeadingEntry() => const ValueKey("approvals-heading"),
        _ApprovalEntry(:final todo) => ValueKey("approval-${todo.id}"),
        _PriorityHeadingEntry(:final priority) => ValueKey("priority-heading-${priority.name}"),
        _OpenEntry(item: InboxOpenPage(:final page)) => ValueKey("waiting-${page.page.id}"),
        _OpenEntry(item: InboxOpenTodo(:final todo)) => ValueKey("open-${todo.id}"),
        _IssueReportsHeadingEntry() => const ValueKey("issue-reports-heading"),
        _IssueReportEntry(:final item) => ValueKey("open-${item.todo.id}"),
        _NoneOpenEntry() => const ValueKey("none-open"),
        _SnoozedHeadingEntry() => const ValueKey("snoozed-heading"),
        _SnoozedEntry(:final item) => ValueKey("snoozed-${item.id}"),
        _WithSesoriHeadingEntry() => const ValueKey("with-sesori-heading"),
        _WithSesoriEntry(:final item) => ValueKey("with-sesori-${item.id}"),
        _AnsweredHeadingEntry() => const ValueKey("answered-heading"),
        _AnsweredEntry(:final page) => ValueKey("answered-${page.page.id}"),
        _OlderPagesEntry() => const ValueKey("older-pages"),
        _ClosedHeadingEntry() => const ValueKey("closed-heading"),
        _ClosedTodoEntry(:final todo) => ValueKey("closed-${todo.id}"),
        _OlderTodosEntry() => const ValueKey("older-todos"),
      },
      entryBuilder: (context, index, entry) => switch (entry) {
        _ApprovalsHeadingEntry(:final count) => _ApprovalsHeading(count: count),
        _ApprovalEntry(:final todo, :final approval) => Padding(
          padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.lg),
          child: _ApprovalCard(
            todo: todo,
            approval: approval,
            send: loaded.todoOutcomes[todo.id],
            onOpen: () => onOpenTodo(todo: todo),
          ),
        ),
        _PriorityHeadingEntry(:final priority, :final count) => _PriorityHeading(
          priority: priority,
          count: count,
          isFirst: index == 0,
        ),
        _OpenEntry(:final item) => PregoGroupedRowPosition(
          isLast: isLast(index: index, sameGroup: (next) => next is _OpenEntry),
          child: SesoriInboxItemMenu(
            item: item,
            tracksRead: loaded.tracksRead,
            child: _InboxRow(
              item: item,
              mark: loaded.markOf(item: item),
              onTap: () => switch (item) {
                InboxOpenPage(:final page) => onOpenPage(page: page),
                InboxOpenTodo(:final todo) => onOpenTodo(todo: todo),
              },
            ),
          ),
        ),
        _IssueReportsHeadingEntry(:final count) => _IssueReportsHeading(count: count, isFirst: index == 0),
        _IssueReportEntry(:final item) => PregoGroupedRowPosition(
          isLast: isLast(index: index, sameGroup: (next) => next is _IssueReportEntry),
          child: SesoriInboxItemMenu(
            item: item,
            tracksRead: loaded.tracksRead,
            child: _InboxRow(
              item: item,
              mark: loaded.markOf(item: item),
              onTap: () => onOpenTodo(todo: item.todo),
            ),
          ),
        ),
        _NoneOpenEntry() => Padding(
          padding: const EdgeInsets.symmetric(vertical: PregoSpacing.lg),
          child: Text(
            loc.sesoriInboxEmpty,
            textAlign: TextAlign.center,
            style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
          ),
        ),
        _SnoozedHeadingEntry(:final count, :final expanded) => _SettledHeading(
          heading: loc.sesoriInboxSnoozedHeading(count),
          section: InboxSettledSection.snoozed,
          expanded: expanded,
          isFirst: index == 0,
        ),
        _SnoozedEntry(:final item) => PregoGroupedRowPosition(
          isLast: isLast(index: index, sameGroup: (next) => next is _SnoozedEntry),
          child: SesoriInboxItemMenu(
            item: item,
            tracksRead: loaded.tracksRead,
            child: _SettledRow(
              key: Key("sesori-snoozed-${item.id}"),
              title: switch (item) {
                InboxOpenPage(:final page) => page.page.title,
                InboxOpenTodo(:final todo) => markdownLinePlainText(line: todo.title),
              },
              outcome: (
                tag: sesoriInboxBackLabel(snoozedUntil: item.snoozedUntil ?? 0, now: DateTime.now(), loc: loc),
                detail: switch (item) {
                  InboxOpenPage(:final page) => _pageSummary(page: page.page, loc: loc),
                  InboxOpenTodo(:final todo) => _todoSummary(todo: todo),
                },
              ),
              tags: _snoozedTags(item: item, loc: loc),
              onTap: () => switch (item) {
                InboxOpenPage(:final page) => onOpenPage(page: page),
                InboxOpenTodo(:final todo) => onOpenTodo(todo: todo),
              },
            ),
          ),
        ),
        _WithSesoriHeadingEntry(:final count, :final expanded) => _SettledHeading(
          heading: loc.sesoriInboxWithSesoriHeading(count),
          section: InboxSettledSection.withSesori,
          expanded: expanded,
          isFirst: index == 0,
        ),
        _WithSesoriEntry(:final item, :final outcome) => PregoGroupedRowPosition(
          isLast: isLast(index: index, sameGroup: (next) => next is _WithSesoriEntry),
          child: _SettledRow(
            key: Key("sesori-with-sesori-${item.id}"),
            title: switch (item) {
              InboxOpenPage(:final page) => page.page.title,
              InboxOpenTodo(:final todo) => markdownLinePlainText(line: todo.title),
            },
            outcome: outcome,
            tags: null,
            onTap: () => switch (item) {
              InboxOpenPage(:final page) => onOpenPage(page: page),
              InboxOpenTodo(:final todo) => onOpenTodo(todo: todo),
            },
          ),
        ),
        _AnsweredHeadingEntry(:final count, :final expanded) => _SettledHeading(
          heading: loc.sesoriQuestionsAnsweredHeading(count),
          section: InboxSettledSection.answeredPages,
          expanded: expanded,
          isFirst: index == 0,
        ),
        _AnsweredEntry(:final page, :final outcome) => PregoGroupedRowPosition(
          isLast: isLast(index: index, sameGroup: (next) => next is _AnsweredEntry),
          child: _SettledRow(
            key: Key("sesori-answered-${page.page.id}"),
            title: page.page.title,
            outcome: outcome,
            tags: null,
            onTap: () => onOpenPage(page: page),
          ),
        ),
        _OlderPagesEntry(:final older) => _ShowOlder(older: older, section: InboxPagedSection.answeredPages),
        _ClosedHeadingEntry(:final count, :final expanded) => _SettledHeading(
          heading: loc.sesoriTodosHistory(count),
          section: InboxSettledSection.closedTodos,
          expanded: expanded,
          isFirst: index == 0,
        ),
        _ClosedTodoEntry(:final todo, :final outcome) => PregoGroupedRowPosition(
          isLast: isLast(index: index, sameGroup: (next) => next is _ClosedTodoEntry),
          child: _SettledRow(
            key: Key("sesori-todo-${todo.id}"),
            title: markdownLinePlainText(line: todo.title),
            outcome: outcome,
            tags: null,
            onTap: () => onOpenTodo(todo: todo),
          ),
        ),
        _OlderTodosEntry(:final older) => _ShowOlder(older: older, section: InboxPagedSection.closedTodos),
      },
    );
  }
}

/// How a settled item ended, as a tag that says who closed it and how, and
/// the detail that goes with it: the user's answer or note, Sesori's reason,
/// or what Sesori did about it.
typedef _Outcome = ({String tag, String? detail});

/// How a settled page ended: what the user answered, that they rejected it
/// (with their note), or that Sesori withdrew it (with its reason).
/// One the user sent back, to refine or with some answers, has neither.
_Outcome? _pageOutcome({required SesoriInboxPage page, required AppLocalizations loc}) => switch (page.state) {
  SesoriInboxPageAnswered(:final answers, :final note) => (
    tag: loc.sesoriQuestionsAnswered,
    detail: [_answerSummary(page: page.page, answers: answers, loc: loc), ?_nonBlank(text: note)].join(" · "),
  ),
  SesoriInboxPageRejected(:final note) => (tag: loc.questionPageRejected, detail: _nonBlank(text: note)),
  SesoriInboxPageWithdrawn(:final reason) => (tag: loc.questionPageWithdrawnTitle, detail: _nonBlank(text: reason)),
  SesoriInboxPagePending() || SesoriInboxPageUnknown() => null,
};

/// How the user answered or closed [item], which is with Sesori: their note, or
/// that Sesori is working on it.
_Outcome? _withSesoriOutcome({required InboxOpenItem item, required AppLocalizations loc}) {
  final (outcome, note) = switch (item) {
    InboxOpenPage(:final page) when page.state is SesoriInboxPagePending => (
      (tag: _sentAnswers(page: page) ? loc.sesoriQuestionsPartAnswered : loc.sesoriTodoRefiningTag, detail: null),
      _nonBlank(text: page.refineNote),
    ),
    InboxOpenPage(:final page) => (
      _pageOutcome(page: page, loc: loc),
      switch (page.state) {
        SesoriInboxPageAnswered(:final note) || SesoriInboxPageRejected(:final note) => _nonBlank(text: note),
        SesoriInboxPageWithdrawn() || SesoriInboxPagePending() || SesoriInboxPageUnknown() => null,
      },
    ),
    InboxOpenTodo(:final todo) => switch (_todoOutcome(todo: todo, loc: loc)) {
      final outcome => (outcome, outcome?.detail),
    },
  };
  return outcome == null ? null : (tag: outcome.tag, detail: note ?? loc.sesoriInboxWithSesoriWorking);
}

/// Whether answers went with [page] when the user last sent it back: those
/// are to questions still on it.
bool _sentAnswers({required SesoriInboxPage page}) {
  final onPage = {for (final question in _questionsOf(page: page.page)) question.id};
  return (page.sentParts ?? const []).any((part) => onPage.contains(part.question.id));
}

/// The first line of what Sesori did, for a row; null while it has not said.
String? _resultLine({required String? result}) => switch (_nonBlank(text: result)) {
  final result? => markdownLinePlainText(line: result.split("\n").first),
  null => null,
};

String? _nonBlank({required String? text}) => switch (text?.trim()) {
  final text? when text.isNotEmpty => text,
  _ => null,
};

/// The heading over a settled list, with its count, and Show or Hide to
/// unfold or fold the list, as the user last left it in this profile.
class const _SettledHeading({
  required final String heading,
  required final InboxSettledSection section,
  required final bool expanded,
  required final bool isFirst,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return SessionListHeading(
      key: Key("sesori-settled-heading-${section.name}"),
      heading: heading,
      isFirst: isFirst,
      action: (
        label: expanded ? loc.sesoriInboxHideSettled : loc.sesoriInboxShowSettled,
        onTap: () => context.read<InboxCubit>().setExpanded(section: section, expanded: !expanded),
      ),
      accent: null,
    );
  }
}

/// A settled page or To-do, quieter than a waiting one: its title muted, then
/// who closed it and how. The row opens the item read-only.
class const _SettledRow({
  super.key,
  required final String title,
  required final _Outcome outcome,

  /// Shown below the outcome, as for a snoozed bug report; null for none.
  required final Widget? tags,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final detail = outcome.detail;
    final tags = this.tags;
    return PregoGroupedRow(
      iconDot: null,
      selectableText: true,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: prego.colors.textSecondary),
      ),
      subtitle: Padding(
        padding: const EdgeInsetsDirectional.only(top: PregoSpacing.xxs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: PregoSpacing.xs,
          children: [
            Row(
              children: [
                PregoTag(label: outcome.tag, accent: null),
                if (detail != null) ...[
                  const SizedBox(width: PregoSpacing.xs),
                  Expanded(child: Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ],
            ),
            ?tags,
          ],
        ),
      ),
      trailing: const Icon(TablerRegular.chevron_right),
      onTap: onTap,
    );
  }
}

/// A snoozed bug report's chip and filer, so it still reads as one; null for
/// any other snoozed item, whose row says only when it comes back.
Widget? _snoozedTags({required InboxOpenItem item, required AppLocalizations loc}) => switch (item) {
  InboxOpenPage() => null,
  InboxOpenTodo(:final todo) => switch (InboxTodoPlacement.of(kind: todo.kind)) {
    InboxTodoPlacement.bugReport => _Tags(
      priority: null,
      issueReport: true,
      labels: _todoTags(todo: todo, loc: loc),
      changedSinceRead: false,
    ),
    InboxTodoPlacement.approval || InboxTodoPlacement.usersWork => null,
  },
};

/// Below a settled list that continues: Show older loads the next slice, with
/// a spinner while it comes and Try again after it failed.
class const _ShowOlder({required final InboxOlder older, required final InboxPagedSection section})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: PregoSpacing.md),
      child: Center(
        child: PregoButtonsSolid(
          key: Key("sesori-show-older-${section.name}"),
          label: switch (older) {
            InboxOlderFailed() => loc.sesoriShowOlderFailed,
            InboxOlderNone() || InboxOlderAvailable() || InboxOlderLoading() => loc.sesoriShowOlder,
          },
          hierarchy: PregoButtonsSolidHierarchy.tertiary,
          size: PregoButtonsSolidSize.sm,
          isLoading: older is InboxOlderLoading,
          onPressed: () => unawaited(context.read<InboxCubit>().showOlder(section: section)),
        ),
      ),
    );
  }
}

/// The page's questions the app can show.
List<PageQuestion> _questionsOf({required PendingPage page}) => [
  for (final section in page.sections)
    for (final question in section.questions)
      if (question.kind is! PageQuestionKindUnknown) question,
];

/// What the user answered, short: the one answer's text or options, or how
/// many answers they gave.
String _answerSummary({required PendingPage page, required List<PageAnswer> answers, required AppLocalizations loc}) {
  if (answers case [PageAnswer(:final questionId, :final value)]) {
    final options = {
      for (final question in _questionsOf(page: page))
        if (question.id == questionId)
          ...switch (question.kind) {
            PageSingleChoice(:final options) || PageMultipleChoice(:final options) => {
              for (final option in options) option.id: option.label,
            },
            PageTextInput() || PageSecretInput() || PageQuestionKindUnknown() => const <String, String>{},
          },
    };
    final summary = switch (value) {
      PageChoiceAnswer(:final optionId) => options[optionId],
      PageChoicesAnswer(:final optionIds) => [for (final id in optionIds) ?options[id]].join(", "),
      PageTextAnswer(:final text) => text,
      // A secret's summary is the answer count, never its id.
      PageSecretKeyAnswer() || PageSecretLoginAnswer() || PageSecretProvided() || PageAnswerUnknown() || null => null,
    };
    if (summary != null && summary.isNotEmpty) return summary;
  }
  return loc.sesoriAnswerCount(answers.length);
}

/// An open page or To-do in the list: a glyph for its kind, its title, a
/// one-line summary and its tags. An unread item has a red dot on its glyph
/// and a bold title; one that changed since the user read it has an
/// orange dot and an orange Updated tag instead. An urgent or high item has a bar in its priority's
/// colour at its leading edge; a Whenever one is dimmed. The row opens the
/// item.
class const _InboxRow({
  required final InboxOpenItem item,
  required final InboxItemMark mark,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final (:key, :icon, :title, :summary, :priority, :tags) = switch (item) {
      InboxOpenPage(:final page) => (
        key: Key("sesori-question-${page.page.id}"),
        icon: TablerRegular.help,
        title: page.page.title,
        summary: _pageSummary(page: page.page, loc: loc),
        priority: page.priority,
        tags: _pageTags(page: page, loc: loc),
      ),
      InboxOpenTodo(:final todo) => (
        key: Key("sesori-todo-${todo.id}"),
        icon: switch (InboxTodoPlacement.of(kind: todo.kind)) {
          InboxTodoPlacement.bugReport => TablerRegular.bug,
          InboxTodoPlacement.approval || InboxTodoPlacement.usersWork => TablerRegular.checklist,
        },
        title: markdownLinePlainText(line: todo.title),
        summary: _todoSummary(todo: todo),
        priority: todo.priority,
        tags: _todoTags(todo: todo, loc: loc),
      ),
    };
    final row = PregoGroupedRow(
      key: key,
      selectableText: true,
      icon: icon,
      iconDot: switch (mark) {
        InboxItemMark.none => null,
        InboxItemMark.unread => context.prego.colors.fgErrorPrimary,
        InboxItemMark.changed => _warningColors(context: context).shape,
      },
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: mark == InboxItemMark.none ? null : const TextStyle(fontWeight: FontWeight.w700),
        semanticsLabel: switch (mark) {
          InboxItemMark.none => null,
          InboxItemMark.unread => loc.sesoriInboxUnreadTitle(title),
          InboxItemMark.changed => loc.sesoriInboxUpdatedTitle(title),
        },
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (summary != null && summary.isNotEmpty) Text(summary, maxLines: 1, overflow: TextOverflow.ellipsis),
          // Its section's heading says the priority, so the row leaves it out.
          if (tags.isNotEmpty || mark == InboxItemMark.changed)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: PregoSpacing.xs),
              child: _Tags(
                priority: null,
                issueReport: item.isIssueReport,
                labels: tags,
                changedSinceRead: mark == InboxItemMark.changed,
              ),
            ),
        ],
      ),
      trailing: const Icon(TablerRegular.chevron_right),
      onTap: onTap,
    );
    // A bug report waits in its own section, apart from the priorities.
    if (item.isIssueReport) return row;
    final colors = _priorityColors(context: context, priority: priority);
    return switch ((colors, _sectionOf(priority: priority))) {
      ((text: _, :final shape), _) => Stack(
        children: [
          row,
          PositionedDirectional(
            start: 0,
            top: PregoSpacing.md,
            bottom: PregoSpacing.md,
            width: 3,
            child: IgnorePointer(
              child: DecoratedBox(
                key: Key("sesori-priority-bar-${_idOf(item: item)}"),
                decoration: BoxDecoration(color: shape, borderRadius: BorderRadius.circular(3)),
              ),
            ),
          ),
        ],
      ),
      (null, SesoriInboxPriority.whenever) => Opacity(opacity: 0.75, child: row),
      (null, _) => row,
    };
  }
}

/// [priority]'s tag, when there is one, the bug report chip for an
/// [issueReport], the other [labels], then Updated in orange for one that
/// changed since the user read it.
class const _Tags({
  required final SesoriInboxPriority? priority,
  required final bool issueReport,
  required final List<String> labels,
  required final bool changedSinceRead,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: PregoSpacing.xs,
    runSpacing: PregoSpacing.xs,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      if (priority case final priority?) _PriorityTag(priority: priority),
      if (issueReport)
        PregoTag(
          key: const Key("sesori-issue-report-tag"),
          icon: TablerRegular.bug,
          label: context.loc.sesoriIssueReportTag,
          accent: context.prego.colors.textDonePrimary,
        ),
      for (final label in labels) PregoTag(label: label, accent: null),
      if (changedSinceRead)
        PregoTag(
          label: context.loc.sesoriTodoUpdatedTag,
          accent: _warningColors(context: context).text,
        ),
    ],
  );
}

/// The heading over the agents' bug reports for Sesori, with how many there
/// are, set apart from the priorities of the user's own items.
class const _IssueReportsHeading({required final int count, required final bool isFirst}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final style = prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary);
    return Padding(
      padding: EdgeInsetsDirectional.only(top: isFirst ? 0 : PregoSpacing.lg, bottom: PregoSpacing.sm),
      child: Row(
        key: const Key("sesori-issue-reports-heading"),
        children: [
          Icon(TablerRegular.bug, size: PregoIconSize.md, color: prego.colors.fgTertiary),
          const SizedBox(width: PregoSpacing.sm),
          Expanded(child: Text(context.loc.sesoriIssueReportsHeading, style: style)),
          Text("$count", style: prego.textTheme.textSm.bold.copyWith(color: prego.colors.textSecondary)),
        ],
      ),
    );
  }
}

/// The open items' sections, in order. An unknown priority joins Normal.
const _sections = [
  SesoriInboxPriority.urgent,
  SesoriInboxPriority.high,
  SesoriInboxPriority.normal,
  SesoriInboxPriority.whenever,
];

SesoriInboxPriority _sectionOf({required SesoriInboxPriority priority}) => switch (priority) {
  SesoriInboxPriority.unknown => SesoriInboxPriority.normal,
  SesoriInboxPriority.urgent ||
  SesoriInboxPriority.high ||
  SesoriInboxPriority.normal ||
  SesoriInboxPriority.whenever => priority,
};

SesoriInboxPriority _priorityOf({required InboxOpenItem item}) => switch (item) {
  InboxOpenPage(:final page) => page.priority,
  InboxOpenTodo(:final todo) => todo.priority,
};

String _idOf({required InboxOpenItem item}) => switch (item) {
  InboxOpenPage(:final page) => page.page.id,
  InboxOpenTodo(:final todo) => todo.id,
};

/// The orange of an urgent item, and of one that changed since the user read
/// it: [text] for words, [shape] for fills.
({Color text, Color shape}) _warningColors({required BuildContext context}) {
  final colors = context.prego.colors;
  return colors.brightness == Brightness.dark
      ? (text: colors.fgWarningPrimary, shape: colors.fgWarningPrimary)
      // Warning 600 misses AA as text on the light panel.
      : (text: colors.smallWarningText, shape: colors.pointerWarningFill);
}

/// The colours of an urgent or high item: [text] for its section's heading,
/// [shape] for the heading's band and its rows' bars. Urgent is orange and high
/// blue; never red, which stands for unread. Normal and Whenever have none.
({Color text, Color shape})? _priorityColors({required BuildContext context, required SesoriInboxPriority priority}) {
  final colors = context.prego.colors;
  final dark = colors.brightness == Brightness.dark;
  return switch (priority) {
    SesoriInboxPriority.urgent => _warningColors(context: context),
    SesoriInboxPriority.high =>
      dark
          ? (text: colors.borderBrand, shape: colors.borderBrand)
          : (text: colors.textBrandSecondary, shape: colors.fgBrandPrimary),
    SesoriInboxPriority.normal || SesoriInboxPriority.whenever || SesoriInboxPriority.unknown => null,
  };
}

/// The heading over one priority's open items, with how many there are: in
/// the priority's colour on a soft band of it for Urgent and High, plain for
/// Normal, and grey for Whenever.
class const _PriorityHeading({
  required final SesoriInboxPriority priority,
  required final int count,
  required final bool isFirst,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final colors = _priorityColors(context: context, priority: priority);
    final label = switch (priority) {
      SesoriInboxPriority.urgent => loc.sesoriPriorityUrgent,
      SesoriInboxPriority.high => loc.sesoriPriorityHigh,
      SesoriInboxPriority.whenever => loc.sesoriPriorityWhenever,
      SesoriInboxPriority.normal || SesoriInboxPriority.unknown => loc.sesoriPriorityNormal,
    };
    final style = switch (colors) {
      (:final text, shape: _) => prego.textTheme.textSm.bold.copyWith(color: text),
      null => prego.textTheme.textSm.medium.copyWith(
        color: priority == SesoriInboxPriority.whenever ? prego.colors.textTertiary : prego.colors.textSecondary,
      ),
    };
    return Padding(
      key: Key("sesori-priority-heading-${priority.name}"),
      padding: EdgeInsetsDirectional.only(top: isFirst ? 0 : PregoSpacing.lg, bottom: PregoSpacing.sm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors?.shape.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(PregoRadius.sm),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.md, vertical: PregoSpacing.xs),
          child: SizedBox(
            width: double.infinity,
            child: Text(loc.sesoriInboxPrioritySection(label, count), style: style),
          ),
        ),
      ),
    );
  }
}

/// [page]'s one-line summary: its one question's title when that differs from
/// the page's, the choices of its one choice question, or how many questions
/// it asks.
String? _pageSummary({required PendingPage page, required AppLocalizations loc}) => switch (_questionsOf(page: page)) {
  [] => null,
  [PageQuestion(:final title)] when title != page.title => title,
  [PageQuestion(kind: PageSingleChoice(:final options) || PageMultipleChoice(:final options))]
      when options.isNotEmpty =>
    loc.sesoriQuestionChoices(options.map((option) => option.label).join(" / ")),
  final questions => loc.sesoriQuestionCount(questions.length),
};

/// A waiting page's tags after its priority: who asks.
List<String> _pageTags({required SesoriInboxPage page, required AppLocalizations loc}) => [
  if (page.forAgent case final agent?) loc.sesoriQuestionFrom(agent.name),
];

/// An open To-do's tags after its priority: who waits on it,
/// or who filed a bug report, and whether it is back with Sesori to refine.
List<String> _todoTags({required SesoriInboxTodo todo, required AppLocalizations loc}) => [
  ?_todoAgentTag(todo: todo, loc: loc),
  if (todo.question is SesoriInboxTodoQuestionAsked) loc.sesoriTodoRefiningTag,
];

/// Who filed, sent or waits on [todo]: a bug report's agent filed it (Sesori
/// when it has none), a notification's agent sent it, and any other To-do's
/// agent waits on it. Null when no agent is named.
String? _todoAgentTag({required SesoriInboxTodo todo, required AppLocalizations loc}) {
  final agent = todo.forAgent;
  return switch (todo.kind) {
    SesoriInboxIssueReport() =>
      agent == null ? loc.sesoriIssueReportFiledBySesori : loc.sesoriIssueReportFiledBy(agent.name),
    SesoriInboxTodoNotification() => agent == null ? null : loc.sesoriTodoFrom(agent.name),
    SesoriInboxTodoOrdinary() ||
    SesoriInboxTodoMcpSignIn() ||
    SesoriInboxApproval() => agent == null ? null : loc.sesoriTodoFor(agent.name),
  };
}

/// [todo]'s one-line summary: Sesori's own, or the first line of its details
/// as plain text, without its list or heading marker, link targets, bold or
/// code marks.
String _todoSummary({required SesoriInboxTodo todo}) {
  final summary = todo.summary?.trim();
  if (summary != null && summary.isNotEmpty) return summary;
  final line = todo.details.split("\n").map((line) => line.trim()).where((line) => line.isNotEmpty).firstOrNull;
  return markdownLinePlainText(line: line ?? "");
}

/// Who closed [todo] and how, or that Sesori refines it; null while it waits
/// for the user.
_Outcome? _todoOutcome({required SesoriInboxTodo todo, required AppLocalizations loc}) => switch ((
  InboxTodoPlacement.of(kind: todo.kind),
  todo.state,
)) {
  (_, SesoriInboxTodoOpen()) when todo.handedOverAt != null => (tag: loc.sesoriTodoRefiningTag, detail: null),
  (_, SesoriInboxTodoOpen() || SesoriInboxTodoUnknown()) => null,
  // What Sesori did with one it refined is also its reason; it shows once.
  (_, SesoriInboxTodoWithdrawn(:final reason)) => (
    tag: loc.questionPageWithdrawnTitle,
    detail: todo.result == null ? _nonBlank(text: reason) : null,
  ),
  // An approval closes as the user answered it.
  (InboxTodoPlacement.approval, SesoriInboxTodoDone()) => (tag: loc.sesoriApprovalOutcomeApproved, detail: null),
  (InboxTodoPlacement.approval, SesoriInboxTodoCantDo()) => (tag: loc.sesoriApprovalOutcomeDenied, detail: null),
  // A bug report closes as sent to Sesori, or not sent with the user's note.
  (InboxTodoPlacement.bugReport, SesoriInboxTodoDone()) => (tag: loc.sesoriIssueReportOutcomeSent, detail: null),
  (InboxTodoPlacement.bugReport, SesoriInboxTodoCantDo(:final note)) => (
    tag: loc.sesoriIssueReportOutcomeNotSent,
    detail: _nonBlank(text: note),
  ),
  (InboxTodoPlacement.usersWork, SesoriInboxTodoDone(:final note)) => (
    tag: loc.sesoriTodoOutcomeDone,
    detail: _nonBlank(text: note),
  ),
  // The wire's "can't do" is the user's rejection; its note may be empty.
  (InboxTodoPlacement.usersWork, SesoriInboxTodoCantDo(:final note)) => (
    tag: loc.sesoriTodoOutcomeRejected,
    detail: _nonBlank(text: note),
  ),
};

/// Shows [todo] in a sheet on touch and a dialog under a pointer, with the
/// [InboxCubit] above [context].
Future<void> showSesoriTodo({
  required BuildContext context,
  required SesoriInboxTodo todo,
  required ExternalLinkOpener openExternalLink,
  required FilePreviewCubitFactory createFilePreviewCubit,

  /// As [SesoriTodoDetail.knownClosed].
  required bool knownClosed,
  required McpSignInCubitFactory createMcpSignInCubit,
  required IssueReportEditorOpener openIssueReportEditor,
  required SesoriSenderOpener openSender,
}) {
  final cubit = context.read<InboxCubit>();
  return showPregoModal<void>(
    context: context,
    title: _todoTitle(todo: todo, loc: context.loc),
    bodySize: PregoBottomSheetBodySize.seventyPercent,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: SingleChildScrollView(
        child: SesoriTodoDetail(
          todo: todo,
          openExternalLink: openExternalLink,
          createFilePreviewCubit: createFilePreviewCubit,
          knownClosed: knownClosed,
          createMcpSignInCubit: createMcpSignInCubit,
          openIssueReportEditor: openIssueReportEditor,
          openSender: openSender,
        ),
      ),
    ),
  );
}

/// Shows the Inbox in a sheet on touch and a dialog under a pointer, with the
/// [InboxCubit] above [context], for a host whose Inbox tab is out of sight. A
/// page's row opens it through [onOpenPage]; a To-do's opens it through
/// [onOpenTodo], with [closeList] to close the list once the To-do leads
/// elsewhere, such as to a chat.
Future<void> showSesoriInbox({
  required BuildContext context,
  required void Function({required SesoriInboxPage page}) onOpenPage,
  required void Function({required SesoriInboxTodo todo, required VoidCallback closeList}) onOpenTodo,
}) {
  final cubit = context.read<InboxCubit>();
  return showPregoModal<void>(
    context: context,
    title: context.loc.sesoriTabInbox,
    bodySize: PregoBottomSheetBodySize.seventyPercent,
    builder: (listContext) => BlocProvider.value(
      value: cubit,
      child: SesoriInboxView(
        onOpenPage: onOpenPage,
        onOpenTodo: ({required todo}) {
          final route = ModalRoute.of(listContext);
          onOpenTodo(
            todo: todo,
            closeList: () => _closeRoute(route: route),
          );
        },
        showsHeading: false,
      ),
    ),
  );
}

/// A To-do as its own page, for a panel that stacks pages, with the
/// [InboxCubit] above it.
class const SesoriTodoPage({
  super.key,
  required final SesoriInboxTodo todo,
  required final ExternalLinkOpener openExternalLink,
  required final FilePreviewCubitFactory createFilePreviewCubit,

  /// As [SesoriTodoDetail.knownClosed].
  required final bool knownClosed,
  required final McpSignInCubitFactory createMcpSignInCubit,
  required final IssueReportEditorOpener openIssueReportEditor,
  required final SesoriSenderOpener openSender,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PregoGlassScaffold(
      title: _todoTitle(todo: todo, loc: context.loc),
      titleLeading: null,
      titleKeptSuffix: null,
      titleMode: PregoTopNavigationTitleMode.inline,
      slivers: [
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(0, PregoSpacing.lg, 0, MediaQuery.paddingOf(context).bottom),
          sliver: SliverToBoxAdapter(
            child: SesoriTodoDetail(
              todo: todo,
              openExternalLink: openExternalLink,
              createFilePreviewCubit: createFilePreviewCubit,
              knownClosed: knownClosed,
              createMcpSignInCubit: createMcpSignInCubit,
              openIssueReportEditor: openIssueReportEditor,
              openSender: openSender,
            ),
          ),
        ),
      ],
    );
  }
}

/// The title over [todo] in full.
String _todoTitle({required SesoriInboxTodo todo, required AppLocalizations loc}) => switch (todo.kind) {
  SesoriInboxApproval() => loc.sesoriApprovalTag,
  SesoriInboxIssueReport() => loc.sesoriIssueReportTag,
  SesoriInboxTodoOrdinary() || SesoriInboxTodoMcpSignIn() || SesoriInboxTodoNotification() => loc.sesoriTodoTitle,
};

/// Closes [route], unless it already went: the user dismissed it, or another
/// To-do replaced it, while an outcome was on its way.
void _closeRoute({required ModalRoute<void>? route}) {
  if (route != null && route.isActive) route.navigator?.removeRoute(route);
}

/// Opens the chat of a notification To-do's sender: [agent]'s page, or
/// Sesori's chat when [agent] is null.
typedef SesoriSenderOpener = void Function({required SesoriInboxAgentTag? agent});

/// One To-do in full: its tags, title, Markdown details with tappable
/// links, a Sign in button while an MCP sign-in To-do is open, a
/// notification's reason and Open chat, the user's
/// refine request and Sesori's reply, then, while it is
/// open, an optional note and Done, Reject and Refine, which each send the
/// note (an agent's bug report for Sesori offers Send report to Sesori, and
/// Don't send; a
/// notification a single Dismiss); or who closed it. It follows the
/// [InboxCubit]'s copy of [todo], and
/// closes its own route once the user closed the To-do.
class const SesoriTodoDetail({
  super.key,
  required final SesoriInboxTodo todo,
  required final ExternalLinkOpener openExternalLink,
  required final FilePreviewCubitFactory createFilePreviewCubit,

  /// Whether the To-do is known to be closed, as when it opens from a card in
  /// Sesori's chat about its outcome: while the lists still hold it open, it
  /// says it is closed instead of offering its actions.
  required final bool knownClosed,

  /// Opens the MCP inventory where an MCP sign-in To-do's server signs in.
  required final McpSignInCubitFactory createMcpSignInCubit,

  /// Opens the issue report editor on an agent's report To-do's draft.
  required final IssueReportEditorOpener openIssueReportEditor,

  /// Opens the chat of the agent, or Sesori, that sent a notification To-do.
  required final SesoriSenderOpener openSender,
}) extends StatefulWidget {
  @override
  State<SesoriTodoDetail> createState() => _SesoriTodoDetailState();
}

/// The longest note this app sends with a To-do's outcome, in UTF-16 units
/// once trimmed, as Dart counts [String.length]. The bridge refuses a longer
/// one.
const _maxNoteLength = 4000;

class _SesoriTodoDetailState() extends State<SesoriTodoDetail> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _note;
  late final AppLifecycleListener _lifecycle;
  VoiceFields? _voiceFields;

  VoiceFieldId get _voiceField => (surface: widget.todo.id, kind: VoiceFieldKind.note, id: widget.todo.id);

  /// The version of the To-do read here, by when it last changed; null before
  /// the first. Each is read once, so one marked unread elsewhere stays so.
  ({int? updatedAt})? _read;

  @override
  void initState() {
    super.initState();
    final inbox = context.read<InboxCubit>()..dropClosedTodoNote(todoId: widget.todo.id);
    _note = TextEditingController(text: inbox.todoNote(todoId: widget.todo.id));
    _lifecycle = AppLifecycleListener(onResume: _markRead);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _voiceFields = VoiceFieldsScope.maybeOf(context)?..open(surface: widget.todo.id, receiver: _addWords);
    // Depends on the ticker mode, so a To-do left open in a hidden tab is read
    // once the tab shows again.
    _isShown = TickerMode.valuesOf(context).enabled;
    _markRead();
  }

  bool _isShown = false;

  /// Marks the To-do as it stands read, if it is in front of the user.
  void _markRead() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (!_isShown || (lifecycle != null && lifecycle != AppLifecycleState.resumed)) return;
    final inbox = context.read<InboxCubit>();
    if (inbox.state case final InboxLoaded loaded) {
      final todo = loaded.todoById(id: widget.todo.id);
      if (todo == null || _read == (updatedAt: todo.updatedAt)) return;
      _read = (updatedAt: todo.updatedAt);
      unawaited(inbox.markTodoRead(todoId: todo.id));
    }
  }

  @override
  void dispose() {
    _voiceFields?.close(surface: widget.todo.id, receiver: _addWords);
    _lifecycle.dispose();
    _note.dispose();
    super.dispose();
  }

  /// The field shows the unsent note, which goes once it is sent or the To-do
  /// closes. Typing never needs it: the unsent note follows the field.
  void _syncNote({required InboxCubit inbox}) {
    inbox.dropClosedTodoNote(todoId: widget.todo.id);
    final unsent = inbox.todoNote(todoId: widget.todo.id) ?? "";
    if (_note.text != unsent) _note.text = unsent;
  }

  static bool _takesNote({required InboxCubit inbox, required String todoId}) => switch (inbox.state) {
    final InboxLoaded loaded => loaded.todoById(id: todoId)?.state is SesoriInboxTodoOpen,
    InboxLoading() || InboxLoadFailed() => true,
  };

  /// Puts [words] spoken for the note in at its cursor.
  bool _addWords({required VoiceFieldId field, required String words}) {
    final inbox = context.read<InboxCubit>();
    if (!_takesNote(inbox: inbox, todoId: widget.todo.id)) return false;
    _note.value = insertSpokenWords(value: _note.value, words: words, maxLength: null);
    // Text set from here never reaches the field's own onChanged.
    inbox.setTodoNote(todoId: widget.todo.id, note: _note.text);
    return true;
  }

  /// Takes words that arrive once the To-do's screen has closed: they go to the
  /// end of its unsent note, for when it opens again.
  static VoiceWordsReceiver _keepWords({required InboxCubit inbox, required String todoId}) =>
      ({required field, required words}) {
        if (!_takesNote(inbox: inbox, todoId: todoId)) return false;
        inbox.setTodoNote(
          todoId: todoId,
          note: insertSpokenWords(
            value: TextEditingValue(text: inbox.todoNote(todoId: todoId) ?? ""),
            words: words,
            maxLength: null,
          ).text,
        );
        return true;
      };

  @override
  Widget build(BuildContext context) => BlocListener<InboxCubit, InboxState>(
    listener: (context, _) => _syncNote(inbox: context.read<InboxCubit>()),
    child: _buildDetail(context: context),
  );

  Widget _buildDetail({required BuildContext context}) {
    final loc = context.loc;
    final prego = context.prego;
    final state = context.watch<InboxCubit>().state;
    // Until the lists load, and once they no longer hold it (another profile
    // opened, or Sesori removed it), the To-do shows as it opened without
    // its actions' effect: the reason replaces or disables them.
    final (todo, send, blocked) = switch (state) {
      final InboxLoaded loaded => switch (loaded.todoById(id: widget.todo.id)) {
        final todo? => (todo, loaded.todoOutcomes[todo.id], null),
        null => (widget.todo, null, _Blocked.gone),
      },
      InboxLoading() => (widget.todo, null, _Blocked.loading),
      InboxLoadFailed() => (widget.todo, null, _Blocked.failed),
    };
    final onTapLink = _inboxLinkTapHandler(
      context: context,
      openExternalLink: widget.openExternalLink,
      createFilePreviewCubit: widget.createFilePreviewCubit,
    );
    if (todo.kind case final SesoriInboxApproval approval) {
      return QuestionPageLinks(
        onTapLink: onTapLink,
        child: _ApprovalDetail(
          todo: todo,
          approval: approval,
          send: send,
          blocked: blocked,
          knownClosed: widget.knownClosed,
        ),
      );
    }
    final outcome = _todoOutcome(todo: todo, loc: loc);
    final question = todo.question;
    final notification = switch (todo.kind) {
      final SesoriInboxTodoNotification notification => notification,
      SesoriInboxTodoOrdinary() ||
      SesoriInboxTodoMcpSignIn() ||
      SesoriInboxIssueReport() ||
      SesoriInboxApproval() => null,
    };
    final sending = switch (send) {
      InboxSending(:final choice) => choice,
      InboxSendFailed() || null => null,
    };
    final secondaryStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final issueReport = switch (todo.kind) {
      final SesoriInboxIssueReport report => report,
      SesoriInboxTodoOrdinary() ||
      SesoriInboxTodoNotification() ||
      SesoriInboxApproval() ||
      SesoriInboxTodoMcpSignIn() => null,
    };
    final pendingSignIn = switch (todo.kind) {
      final SesoriInboxTodoMcpSignIn signIn when todo.state is SesoriInboxTodoOpen && !widget.knownClosed => signIn,
      SesoriInboxTodoOrdinary() ||
      SesoriInboxIssueReport() ||
      SesoriInboxTodoNotification() ||
      SesoriInboxApproval() ||
      SesoriInboxTodoMcpSignIn() => null,
    };
    final outcomeLine = [
      if (todo.handedOverAt != null) loc.sesoriInboxWithSesori,
      ?outcome?.tag,
      ?outcome?.detail,
    ].join(" · ");
    return QuestionPageLinks(
      onTapLink: onTapLink,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, 0, PregoSpacing.xl, PregoSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A closed To-do says who closed it below instead.
            if (outcome == null) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _Tags(
                  // A bug report waits apart from the priorities of the user's work.
                  priority: issueReport == null ? todo.priority : null,
                  issueReport: issueReport != null,
                  labels: _todoTags(todo: todo, loc: loc),
                  changedSinceRead: false,
                ),
              ),
              const SizedBox(height: PregoSpacing.md),
            ],
            // A To-do often holds text to reuse, such as a draft to send, so
            // its title and details can be selected and copied.
            PregoReadableSelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  QuestionPageMarkdown(
                    data: todo.title,
                    textStyle: prego.textTheme.textLg.bold.copyWith(color: prego.colors.textPrimary),
                    linkStyle: null,
                  ),
                  if (todo.details.trim().isNotEmpty) ...[
                    const SizedBox(height: PregoSpacing.md),
                    QuestionPageMarkdown(data: todo.details, textStyle: null, linkStyle: null),
                  ],
                  if (notification != null) ...[
                    const SizedBox(height: PregoSpacing.md),
                    Text(
                      loc.sesoriTodoNotificationReason(notification.reason),
                      key: const Key("sesori-todo-notification-reason"),
                      style: secondaryStyle,
                    ),
                  ],
                ],
              ),
            ),
            // Open or settled, the sender's chat is where to follow up.
            if (notification != null) ...[
              const SizedBox(height: PregoSpacing.lg),
              PregoButtonsSolid(
                key: const Key("sesori-todo-open-chat"),
                label: loc.sesoriTodoOpenChat,
                hierarchy: PregoButtonsSolidHierarchy.primary,
                size: PregoButtonsSolidSize.md,
                onPressed: () => _openChat(context: context, agent: todo.forAgent),
              ),
            ],
            // The To-do settles by itself once the sign-in succeeds.
            if (pendingSignIn != null) ...[
              const SizedBox(height: PregoSpacing.lg),
              PregoButtonsSolid(
                key: const Key("sesori-todo-mcp-sign-in"),
                label: loc.sesoriTodoMcpSignIn(pendingSignIn.serverName ?? pendingSignIn.serverKey),
                hierarchy: PregoButtonsSolidHierarchy.primary,
                size: PregoButtonsSolidSize.md,
                onPressed: () => unawaited(_signIn(context: context, todo: todo, signIn: pendingSignIn)),
              ),
              const SizedBox(height: PregoSpacing.sm),
              Text(
                loc.sesoriTodoMcpSignInHelp(pendingSignIn.serverName ?? pendingSignIn.serverKey),
                textAlign: TextAlign.center,
                style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
              ),
            ],
            if (question
                case SesoriInboxTodoQuestionAsked(question: final asked) ||
                    SesoriInboxTodoQuestionAnswered(question: final asked)) ...[
              const SizedBox(height: PregoSpacing.lg),
              DecoratedBox(
                key: const Key("sesori-todo-question"),
                decoration: BoxDecoration(
                  color: prego.colors.bgSurface3,
                  border: Border.all(color: prego.colors.borderSecondary),
                  borderRadius: BorderRadius.circular(PregoRadius.lg),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(PregoSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: PregoSpacing.sm,
                    children: [
                      Text(
                        switch (asked.trim()) {
                          "" => loc.sesoriTodoRefineSent,
                          final note => loc.sesoriTodoRefineSentNote(note),
                        },
                        style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
                      ),
                      if (question case SesoriInboxTodoQuestionAnswered(:final reply))
                        switch (reply?.trim()) {
                          final reply? when reply.isNotEmpty => QuestionPageMarkdown(
                            data: reply,
                            textStyle: null,
                            linkStyle: null,
                          ),
                          _ => Text(loc.sesoriTodoAnsweredNoReply, style: secondaryStyle),
                        },
                    ],
                  ),
                ),
              ),
            ],
            if (outcome != null) ...[
              const SizedBox(height: PregoSpacing.lg),
              // Fades to the new outcome and grows the result in when Sesori
              // is done while the To-do is open.
              PregoAnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedSwitcher(
                      key: const Key("sesori-todo-outcome"),
                      duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
                      layoutBuilder: (current, previous) =>
                          Stack(alignment: AlignmentDirectional.topStart, children: [...previous, ?current]),
                      child: Text(
                        key: ValueKey(outcomeLine),
                        outcomeLine,
                        style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
                      ),
                    ),
                    if (todo.result case final result?)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: PregoSpacing.lg),
                        child: PregoReadableSelectionArea(
                          child: QuestionPageResult(heading: loc.sesoriInboxResultHeading, result: result),
                        ),
                      ),
                  ],
                ),
              ),
            ] else if (blocked == _Blocked.gone) ...[
              const SizedBox(height: PregoSpacing.lg),
              Text(loc.sesoriTodoGone, key: const Key("sesori-todo-gone"), style: secondaryStyle),
            ] else if (widget.knownClosed) ...[
              const SizedBox(height: PregoSpacing.lg),
              Text(loc.sesoriTodoKnownClosed, key: const Key("sesori-todo-known-closed"), style: secondaryStyle),
            ] else if (todo.state is SesoriInboxTodoOpen && notification != null) ...[
              // A notification is only read: no note, and the sender is not told.
              const SizedBox(height: PregoSpacing.md),
              PregoButtonsSolid(
                key: Key("sesori-todo-dismiss-${todo.id}"),
                label: loc.sesoriTodoDismiss,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.md,
                isLoading: sending == TodoOutcomeKind.done,
                onPressed: sending != null || blocked != null
                    ? null
                    : () => unawaited(_sendDone(context: context, note: "")),
              ),
              _TodoSendFeedback(send: send, blocked: blocked),
            ] else if (todo.state is SesoriInboxTodoOpen) ...[
              const SizedBox(height: PregoSpacing.x2l),
              Form(
                key: _formKey,
                child: PregoInputField(
                  key: const Key("sesori-todo-note"),
                  controller: _note,
                  onChanged: (note) => context.read<InboxCubit>().setTodoNote(todoId: todo.id, note: note),
                  overlay: voiceInputFieldOverlay(
                    context: context,
                    field: _voiceField,
                    enabled: sending == null,
                    whenClosed: _keepWords(inbox: context.read<InboxCubit>(), todoId: todo.id),
                  ),
                  label: loc.sesoriTodoNoteLabel,
                  hintText: loc.sesoriTodoNoteHint,
                  enabled: sending == null,
                  minLines: 2,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) => switch ((value ?? "").trim()) {
                    // The bridge refuses longer, so retrying could never succeed.
                    final text when text.length > _maxNoteLength => loc.sesoriTodoTextTooLong,
                    _ => null,
                  },
                ),
              ),
              const SizedBox(height: PregoSpacing.sm),
              Text(
                issueReport == null ? loc.sesoriTodoNoteHelp : loc.sesoriTodoIssueReportHelp,
                style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
              ),
              const SizedBox(height: PregoSpacing.xl),
              Wrap(
                spacing: PregoSpacing.md,
                runSpacing: PregoSpacing.md,
                children: [
                  // The report goes out from the editor, which settles the To-do.
                  if (issueReport != null) ...[
                    PregoButtonsSolid(
                      key: Key("sesori-todo-review-report-${todo.id}"),
                      label: loc.sesoriIssueReportSend,
                      hierarchy: PregoButtonsSolidHierarchy.primary,
                      size: PregoButtonsSolidSize.md,
                      onPressed: sending != null || blocked != null
                          ? null
                          : () => unawaited(
                              widget.openIssueReportEditor(
                                context: context,
                                origin: IssueReportFromAgent(
                                  todoId: todo.id,
                                  title: todo.title,
                                  description: todo.details,
                                  report: issueReport,
                                ),
                              ),
                            ),
                    ),
                    PregoButtonsSolid(
                      key: Key("sesori-todo-discard-${todo.id}"),
                      label: loc.sesoriIssueReportDontSend,
                      hierarchy: PregoButtonsSolidHierarchy.secondary,
                      size: PregoButtonsSolidSize.md,
                      isLoading: sending == TodoOutcomeKind.reject,
                      onPressed: sending != null || blocked != null ? null : () => unawaited(_reject(context: context)),
                    ),
                  ] else ...[
                    // Done would close a sign-in To-do without signing in;
                    // Not now leaves it open for later.
                    if (pendingSignIn != null)
                      PregoButtonsSolid(
                        key: Key("sesori-todo-not-now-${todo.id}"),
                        label: loc.sesoriTodoNotNow,
                        hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                        size: PregoButtonsSolidSize.md,
                        onPressed: () => _closeRoute(route: ModalRoute.of(context)),
                      )
                    else
                      PregoButtonsSolid(
                        key: Key("sesori-todo-done-${todo.id}"),
                        label: loc.sesoriTodoDone,
                        hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                        size: PregoButtonsSolidSize.md,
                        isLoading: sending == TodoOutcomeKind.done,
                        onPressed: sending != null || blocked != null
                            ? null
                            : () => unawaited(_markDone(context: context)),
                      ),
                    PregoButtonsSolid(
                      key: Key("sesori-todo-reject-${todo.id}"),
                      label: loc.sesoriTodoReject,
                      hierarchy: PregoButtonsSolidHierarchy.secondary,
                      size: PregoButtonsSolidSize.md,
                      isLoading: sending == TodoOutcomeKind.reject,
                      onPressed: sending != null || blocked != null ? null : () => unawaited(_reject(context: context)),
                    ),
                    PregoButtonsSolid(
                      key: Key("sesori-todo-refine-${todo.id}"),
                      label: loc.sesoriTodoRefine,
                      hierarchy: PregoButtonsSolidHierarchy.secondary,
                      size: PregoButtonsSolidSize.md,
                      isLoading: sending == TodoOutcomeKind.refine,
                      onPressed: sending != null || blocked != null ? null : () => unawaited(_refine(context: context)),
                    ),
                  ],
                ],
              ),
              _TodoSendFeedback(send: send, blocked: blocked),
            ],
          ],
        ),
      ),
    );
  }

  /// Signs the To-do's server in, in its own sheet. Once it is signed in,
  /// the bridge marks the To-do done and this one closes with the sheet;
  /// Ask Sesori for help sends the failure to Sesori as a refine request.
  Future<void> _signIn({
    required BuildContext context,
    required SesoriInboxTodo todo,
    required SesoriInboxTodoMcpSignIn signIn,
  }) async {
    final route = ModalRoute.of(context);
    final inbox = context.read<InboxCubit>();
    final connected = await showMcpSignIn(
      context: context,
      signIn: signIn,
      agentName: todo.forAgent?.name,
      createCubit: widget.createMcpSignInCubit,
      askForHelp: ({required note}) async {
        await inbox.refine(todoId: todo.id, note: note);
      },
    );
    if (connected) _closeRoute(route: route);
  }

  /// The note to send, or null while the user still speaks it or when it is
  /// too long, which each say so.
  String? _checkedNote() {
    if (_voiceFields?.holdsBack(context: context, surface: widget.todo.id) ?? false) return null;
    return (_formKey.currentState?.validate() ?? false) ? _note.text.trim() : null;
  }

  /// Closes this To-do, then opens its sender's chat over what it showed in.
  void _openChat({required BuildContext context, required SesoriInboxAgentTag? agent}) {
    _closeRoute(route: ModalRoute.of(context));
    widget.openSender(agent: agent);
  }

  Future<void> _markDone({required BuildContext context}) async {
    final note = _checkedNote();
    if (note == null) return;
    await _sendDone(context: context, note: note);
  }

  Future<void> _sendDone({required BuildContext context, required String note}) async {
    final route = ModalRoute.of(context);
    final alerts = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    switch (await context.read<InboxCubit>().markDone(todoId: widget.todo.id, note: note)) {
      case TodoOutcomeResult.sent:
        _closeRoute(route: route);
      case TodoOutcomeResult.alreadySettled:
        _showAlreadyClosed(alerts: alerts, loc: loc);
      // The To-do says so under its actions.
      case TodoOutcomeResult.failed:
        break;
    }
  }

  Future<void> _reject({required BuildContext context}) async {
    final note = _checkedNote();
    if (note == null) return;
    final route = ModalRoute.of(context);
    final alerts = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    switch (await context.read<InboxCubit>().reject(todoId: widget.todo.id, note: note)) {
      case TodoOutcomeResult.sent:
        _closeRoute(route: route);
      case TodoOutcomeResult.alreadySettled:
        _showAlreadyClosed(alerts: alerts, loc: loc);
      // The To-do says so under its actions.
      case TodoOutcomeResult.failed:
        break;
    }
  }

  Future<void> _refine({required BuildContext context}) async {
    final note = _checkedNote();
    if (note == null) return;
    final alerts = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    switch (await context.read<InboxCubit>().refine(todoId: widget.todo.id, note: note)) {
      // The To-do stays open and shows the request; the note went with it.
      case TodoRefineResult.sent:
        break;
      // Nothing is left to refine: the To-do shows how it closed.
      case TodoRefineResult.settled:
        _showAlreadyClosed(alerts: alerts, loc: loc);
      // The To-do says so under its actions, and keeps the note to retry.
      case TodoRefineResult.failed:
        break;
    }
  }

  static void _showAlreadyClosed({required PregoPopupAlertPresenter alerts, required AppLocalizations loc}) =>
      alerts.show(
        title: loc.sesoriTodoAlreadyClosed,
        content: const PregoPopupAlertContent(),
        variant: PregoPopupAlertsNotificationsVariant.info,
      );
}

/// Why a To-do's actions are out of reach.
/// Under a To-do's actions: why its last outcome did not send, or why the
/// actions wait, with Retry for lists that failed to load.
class const _TodoSendFeedback({
  required final InboxSend? send,
  required final _Blocked? blocked,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final secondaryStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return PregoAnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: switch ((send, blocked)) {
        (InboxSendFailed(), _) => Padding(
          padding: const EdgeInsetsDirectional.only(top: PregoSpacing.md),
          child: Text(
            loc.sesoriInboxSendFailed,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
          ),
        ),
        (_, _Blocked.loading) => Padding(
          padding: const EdgeInsetsDirectional.only(top: PregoSpacing.md),
          child: Text(loc.sesoriTodoReloading, key: const Key("sesori-todo-loading"), style: secondaryStyle),
        ),
        // The list's Retry is behind the sheet: the To-do offers its own.
        (_, _Blocked.failed) => Padding(
          padding: const EdgeInsetsDirectional.only(top: PregoSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  loc.sesoriTodoLoadFailed,
                  key: const Key("sesori-todo-load-failed"),
                  style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
                ),
              ),
              PregoButtonsSolid(
                key: const Key("sesori-todo-retry"),
                label: loc.sesoriRetry,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.sm,
                onPressed: () => unawaited(context.read<InboxCubit>().refresh()),
              ),
            ],
          ),
        ),
        _ => const SizedBox(width: double.infinity),
      },
    );
  }
}

enum _Blocked() {
  /// The To-do lists are loading.
  loading,

  /// The To-do lists failed to load.
  failed,

  /// The lists no longer hold the To-do.
  gone,
}

/// Urgent is filled so it reads first; the others are outlined.
class const _PriorityTag({required final SesoriInboxPriority priority}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    return switch (priority) {
      SesoriInboxPriority.urgent => DecoratedBox(
        decoration: BoxDecoration(color: prego.colors.fgPrimary, borderRadius: BorderRadius.circular(PregoRadius.sm)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xs, vertical: PregoSpacing.xxs),
          child: Text(
            loc.sesoriPriorityUrgent,
            style: prego.textTheme.textXs.bold.copyWith(color: prego.colors.bgSurface3),
          ),
        ),
      ),
      SesoriInboxPriority.high => PregoTag(label: loc.sesoriPriorityHigh, accent: null),
      SesoriInboxPriority.normal => PregoTag(label: loc.sesoriPriorityNormal, accent: null),
      SesoriInboxPriority.whenever => PregoTag(label: loc.sesoriPriorityWhenever, accent: null),
      SesoriInboxPriority.unknown => const SizedBox.shrink(),
    };
  }
}
