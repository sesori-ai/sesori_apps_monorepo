import "dart:async";

import "package:clock/clock.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/components/menus/more_below_fade.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "../../platform/external_link_opener.dart";
import "../../platform/go_router_route_source.dart";
import "../../widgets/facts_box.dart";
import "../../widgets/markdown_styles.dart";
import "../../widgets/secret_input.dart";
import "../../widgets/voice_field_input.dart";
import "../../widgets/voice_fields.dart";
import "../../widgets/voice_text_field.dart";
import "../issue_report/issue_report_editor_view.dart";
import "../mcp/mcp_sign_in_sheet.dart";
import "../session_detail/question_page/question_page_question.dart";
import "../session_detail/question_page/question_page_screen.dart";
import "../session_detail/session_detail_presentation_scope.dart";
import "../session_detail/widgets/transcript_motion.dart";
import "../settings/widgets/added_mcp_server_try.dart";
import "secret_time_sheet.dart";
import "sesori_agent_parts.dart";
import "sesori_inbox_filter_view.dart";
import "sesori_inbox_item_menu.dart";
import "sesori_status_view.dart";

part "sesori_approval_views.dart";
part "sesori_setup_request_views.dart";

/// Links in the lists' Markdown open as on a page, a file through the
/// [InboxCubit].
MarkdownTapLinkCallback _inboxLinkTapHandler({
  required BuildContext context,
  required OnlyComputer computer,
  required ExternalLinkOpener openExternalLink,
  required PageFilePreviewCubitFactory createFilePreviewCubit,
}) => buildPageLinkTapHandler(
  context: context,
  openExternalLink: openExternalLink,
  openFile: ({required raw}) => context.read<InboxCubit>().openFileReference(raw: raw, computer: computer),
  createFilePreviewCubit: createFilePreviewCubit,
);

/// The Inbox tab: a row of filters over the one list they choose, of what
/// waits on the user, what Sesori has, what is snoozed, or what is done. A
/// page's row opens it through [onOpenPage]; a To-do's row or pinned approval
/// opens it through [onOpenTodo]. Its heading and filters scroll away with the
/// list, behind whatever its host lays over its top. Loading, failing and the
/// list cross-fade into each other.
class const SesoriInboxView({
  super.key,
  required final void Function({required SesoriInboxPage page}) onOpenPage,
  required final void Function({required SesoriInboxTodo todo}) onOpenTodo,

  /// Whether the tab names itself over its list. A narrow panel whose tab
  /// strip already names it leaves it out, and gets the small filters.
  required final bool showsHeading,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final state = context.watch<InboxCubit>().state;
    final duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);
    final heading = !showsHeading
        ? null
        : Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              PregoSpacing.xl,
              PregoSpacing.lg,
              PregoSpacing.lg,
              PregoSpacing.md,
            ),
            child: ConstrainedBox(
              // As tall with the filter button as before it shows.
              constraints: const BoxConstraints(minHeight: 36),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      loc.sesoriTabInbox,
                      style: prego.textTheme.textXl.bold.copyWith(color: prego.colors.textPrimary),
                    ),
                  ),
                  if (state case final InboxLoaded loaded) SesoriInboxFilterButton(loaded: loaded, compact: false),
                ],
              ),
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

final class const _ApprovalEntry({required final InboxOpenTodo item, required final _RowContent content})
    extends _InboxEntry;

final class const _ItemEntry({required final InboxOpenItem item, required final _RowContent content})
    extends _InboxEntry;

/// Below Done while it continues past what is loaded.
final class const _OlderEntry({required final InboxDoneList list, required final InboxOlder older}) extends _InboxEntry;

/// The filters and the list the chosen one shows, under the tab's [heading]
/// when it has one. Rows open and close as they come and go. A change of
/// either filter fades the other list in, from its top.
class const _InboxItems({
  required final InboxLoaded loaded,
  required final Widget? heading,
  required final void Function({required SesoriInboxPage page}) onOpenPage,
  required final void Function({required SesoriInboxTodo todo}) onOpenTodo,
}) extends StatefulWidget {
  @override
  State<_InboxItems> createState() => _InboxItemsState();
}

class _InboxItemsState() extends State<_InboxItems> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  List<_InboxEntry> _entries({required AppLocalizations loc}) {
    final loaded = widget.loaded;
    return switch (loaded.filter) {
      InboxFilter.open => [
        // Approvals wait on top: an agent is blocked until the user answers.
        if (loaded.openApprovals case final approvals when approvals.isNotEmpty) ...[
          _ApprovalsHeadingEntry(count: approvals.length),
          for (final item in approvals.map((todo) => InboxOpenTodo(todo: todo)))
            _ApprovalEntry(
              item: item,
              content: _openContent(item: item, loc: loc),
            ),
        ],
        for (final item in loaded.openItems)
          _ItemEntry(
            item: item,
            content: _openContent(item: item, loc: loc),
          ),
      ],
      InboxFilter.withSesori => [
        for (final item in loaded.withSesoriItems)
          if (_withSesoriOutcome(item: item, loc: loc) case final outcome?)
            _ItemEntry(
              item: item,
              content: _withSesoriContent(item: item, outcome: outcome, loc: loc),
            ),
      ],
      InboxFilter.snoozed => [
        for (final item in loaded.snoozedItems)
          _ItemEntry(
            item: item,
            content: _snoozedContent(item: item, loc: loc),
          ),
      ],
      InboxFilter.done => [
        for (final item in loaded.doneItems)
          if (_doneContent(item: item, loc: loc) case final content?) _ItemEntry(item: item, content: content),
        if (loaded.olderDone case (:final list, :final older)) _OlderEntry(list: list, older: older),
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final loaded = widget.loaded;
    final heading = widget.heading;
    final compact = heading == null;
    final entries = _entries(loc: loc);
    final hidden = loaded.copyWith(itemFilter: InboxItemFilter.none).countOf(filter: loaded.filter);
    // Rows reach closer to the edges than the rest, for the priority bars.
    final rowInset = compact ? 0.0 : PregoSpacing.xs;
    return BlocListener<InboxCubit, InboxState>(
      listenWhen: (previous, current) => switch ((previous, current)) {
        (final InboxLoaded was, final InboxLoaded now) => was.filter != now.filter || was.itemFilter != now.itemFilter,
        _ => false,
      },
      listener: (_, _) {
        if (_scroll.hasClients) _scroll.jumpTo(0);
      },
      child: CustomScrollView(
        controller: _scroll,
        // Every tab stays built; none may take the route's primary controller.
        primary: false,
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.paddingOf(context).top + (compact ? PregoSpacing.xl : 0)),
          ),
          if (heading != null) SliverToBoxAdapter(child: heading),
          SliverToBoxAdapter(
            child: _Filters(loaded: loaded, compact: compact),
          ),
          SliverToBoxAdapter(
            child: SesoriInboxActiveFilters(itemFilter: loaded.itemFilter, compact: compact),
          ),
          SesoriSliverFadeIn(
            key: ValueKey((loaded.filter, loaded.itemFilter)),
            sliver: SliverPadding(
              padding: EdgeInsetsDirectional.only(
                top: compact ? PregoSpacing.x2l : PregoSpacing.md,
                bottom: PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
              ),
              sliver: SliverMainAxisGroup(
                slivers: [
                  PregoAnimatedSliverList<_InboxEntry>(
                    items: entries,
                    itemKey: (entry) => switch (entry) {
                      _ApprovalsHeadingEntry() => const ValueKey("approvals-heading"),
                      _ApprovalEntry(:final item) => ValueKey("approval-${item.id}"),
                      _ItemEntry(:final item) => ValueKey("${item.kind.name}-${item.id}"),
                      _OlderEntry() => const ValueKey("older"),
                    },
                    itemBuilder: (context, index, entry) => switch (entry) {
                      _ApprovalsHeadingEntry(:final count) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl),
                        child: _ApprovalsHeading(count: count),
                      ),
                      _ApprovalEntry(:final item, :final content) => Padding(
                        padding: EdgeInsets.symmetric(horizontal: rowInset),
                        child: _ApprovalFrame(
                          child: _inboxRow(item: item, content: content, inset: 0),
                        ),
                      ),
                      _ItemEntry(:final item, :final content) => PregoGroupedRowPosition(
                        isLast: index == entries.length - 1 || entries[index + 1] is! _ItemEntry,
                        child: _row(item: item, content: content, inset: rowInset),
                      ),
                      _OlderEntry(:final list, :final older) => _DoneOlder(list: list, older: older),
                    },
                    slidesWhenMoved: (_) => false,
                    slidesBehind: (_) => false,
                  ),
                  if (entries.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: hidden > 0
                          ? SesoriInboxNothingMatches(loaded: loaded, hidden: hidden)
                          : _EmptyText(
                              text: switch (loaded.filter) {
                                InboxFilter.open => loc.sesoriInboxEmpty,
                                InboxFilter.withSesori => loc.sesoriInboxWithSesoriEmpty,
                                InboxFilter.snoozed => loc.sesoriInboxSnoozedEmpty,
                                InboxFilter.done => loc.sesoriInboxDoneEmpty,
                              },
                            ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inboxRow({required InboxOpenItem item, required _RowContent content, required double inset}) => _InboxRow(
    inset: inset,
    item: item,
    content: content,
    mark: widget.loaded.filter == InboxFilter.open ? widget.loaded.markOf(item: item) : InboxItemMark.none,
    onTap: () => switch (item) {
      InboxOpenPage(:final page) => widget.onOpenPage(page: page),
      InboxOpenTodo(:final todo) => widget.onOpenTodo(todo: todo),
    },
  );

  Widget _row({required InboxOpenItem item, required _RowContent content, required double inset}) {
    final loaded = widget.loaded;
    final row = _inboxRow(item: item, content: content, inset: inset);
    return switch (loaded.filter) {
      InboxFilter.open || InboxFilter.snoozed => SesoriInboxItemMenu(
        item: item,
        tracksRead: loaded.tracksRead,
        child: row,
      ),
      InboxFilter.withSesori || InboxFilter.done => row,
    };
  }
}

/// The Inbox's four filters, the chosen one filled, each but Done with how
/// many items it lists. They scroll sideways where they don't fit. A [compact]
/// row ends in the button for the choices that narrow every list.
class const _Filters({required final InboxLoaded loaded, required final bool compact}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final filters = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsetsDirectional.only(
        start: compact ? PregoSpacing.lg : PregoSpacing.xl,
        end: compact ? PregoSpacing.xs : PregoSpacing.xl,
      ),
      child: Row(
        spacing: compact ? PregoSpacing.xs : PregoSpacing.sm,
        children: [
          for (final filter in InboxFilter.values)
            PregoFilterChip(
              key: Key("sesori-inbox-filter-${filter.name}"),
              text: switch (filter) {
                InboxFilter.open => loc.sesoriInboxFilterOpen,
                InboxFilter.withSesori => loc.sesoriInboxWithSesori,
                InboxFilter.snoozed => loc.sesoriInboxFilterSnoozed,
                InboxFilter.done => loc.sesoriInboxFilterDone,
              },
              count: switch (filter) {
                InboxFilter.open || InboxFilter.withSesori || InboxFilter.snoozed => loaded.countOf(filter: filter),
                InboxFilter.done => null,
              },
              isSelected: loaded.filter == filter,
              size: compact ? PregoFilterChipSize.small : PregoFilterChipSize.regular,
              onTap: () => context.read<InboxCubit>().showFilter(filter: filter),
            ),
        ],
      ),
    );
    if (!compact) return filters;
    return Row(
      children: [
        Expanded(child: filters),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: PregoSpacing.lg),
          child: SesoriInboxFilterButton(loaded: loaded, compact: true),
        ),
      ],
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

/// Ends Done while it continues: as it scrolls near, it loads the next slice
/// of [list], and shows a spinner, or Try again after it failed.
class const _DoneOlder({required final InboxDoneList list, required final InboxOlder older}) extends StatefulWidget {
  @override
  State<_DoneOlder> createState() => _DoneOlderState();
}

class _DoneOlderState() extends State<_DoneOlder> {
  @override
  void initState() {
    super.initState();
    _loadWhenReady();
  }

  @override
  void didUpdateWidget(_DoneOlder oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadWhenReady();
  }

  /// Loads after the frame: the list it changes is being built. One that
  /// failed waits for the user.
  void _loadWhenReady() {
    if (widget.older is! InboxOlderAvailable) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  void _load() => unawaited(context.read<InboxCubit>().showOlder(list: widget.list));

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(top: PregoSpacing.md),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
      child: Center(
        child: AnimatedSwitcher(
          duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
          child: switch (widget.older) {
            InboxOlderFailed() => PregoButtonsSolid(
              key: const Key("sesori-older-retry"),
              label: context.loc.sesoriShowOlderFailed,
              hierarchy: PregoButtonsSolidHierarchy.tertiary,
              size: PregoButtonsSolidSize.sm,
              onPressed: _load,
            ),
            InboxOlderNone() || InboxOlderAvailable() || InboxOlderLoading() => const SizedBox.square(
              key: Key("sesori-older-loading"),
              dimension: PregoIconSize.md,
              child: PregoActivityIndicator(color: null),
            ),
          },
        ),
      ),
    ),
  );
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

/// What a row says besides its title.
typedef _RowContent = ({
  /// When what the list goes by happened; null when [state] says it.
  int? time,

  /// How the item ended, or when it comes back; null for one that waits. With
  /// it the row is muted and has no priority bar.
  ({IconData? icon, String label})? state,
  String? summary,
  SesoriInboxPriority? priority,
  bool issueReport,

  /// The tag that says it is an approval, or null.
  ({IconData icon, String label})? approval,
  List<String> labels,
});

/// A waiting item says when it was filed, or came back from its last snooze.
_RowContent _openContent({required InboxOpenItem item, required AppLocalizations loc}) => (
  time: item.arrivedAt,
  state: null,
  summary: _itemSummary(item: item, loc: loc),
  priority: _shownPriority(item: item),
  issueReport: item.isIssueReport,
  approval: _approvalTag(item: item, loc: loc),
  labels: _itemTags(item: item, loc: loc),
);

/// The tag of an approval an agent waits for, or of Sesori's request to set
/// up an MCP server; null for any other item.
({IconData icon, String label})? _approvalTag({required InboxOpenItem item, required AppLocalizations loc}) =>
    switch (item) {
      InboxOpenTodo(todo: SesoriInboxTodo(kind: SesoriApprovalMcpServerSetup())) => (
        icon: TablerRegular.plug,
        label: loc.sesoriSetupTag,
      ),
      InboxOpenTodo(todo: SesoriInboxTodo(kind: SesoriInboxApproval())) => (
        icon: TablerRegular.shield_check,
        label: loc.sesoriApprovalTag,
      ),
      InboxOpenPage() || InboxOpenTodo() => null,
    };

/// A snoozed item says when it comes back instead of when it was filed.
_RowContent _snoozedContent({required InboxOpenItem item, required AppLocalizations loc}) => (
  time: null,
  state: (
    icon: TablerRegular.clock,
    label: sesoriInboxBackLabel(snoozedUntil: item.snoozedUntil ?? 0, now: DateTime.now(), loc: loc),
  ),
  summary: _itemSummary(item: item, loc: loc),
  priority: _shownPriority(item: item),
  issueReport: item.isIssueReport,
  approval: null,
  labels: _itemTags(item: item, loc: loc),
);

/// An item with Sesori says when it went there, and who it was for.
_RowContent _withSesoriContent({
  required InboxOpenItem item,
  required _Outcome outcome,
  required AppLocalizations loc,
}) => (
  time: item.handedOverAt,
  state: (icon: null, label: outcome.tag),
  summary: outcome.detail,
  priority: null,
  issueReport: false,
  approval: null,
  labels: switch (item) {
    InboxOpenPage(:final page) => _pageTags(page: page, loc: loc),
    InboxOpenTodo(:final todo) => [?_todoAgentTag(todo: todo, loc: loc)],
  },
);

/// A settled item says when and how it ended, and what Sesori did about it, or
/// else the answer, note or reason; null for a state this app doesn't know.
_RowContent? _doneContent({required InboxOpenItem item, required AppLocalizations loc}) {
  final (outcome, result) = switch (item) {
    InboxOpenPage(:final page) => (_pageOutcome(page: page, loc: loc), page.result),
    InboxOpenTodo(:final todo) => (_todoOutcome(todo: todo, loc: loc), todo.result),
  };
  if (outcome == null) return null;
  return (
    time: item.settledAt,
    state: (icon: null, label: outcome.tag),
    summary: _resultLine(result: result) ?? outcome.detail,
    priority: null,
    issueReport: false,
    approval: null,
    labels: const [],
  );
}

String? _itemSummary({required InboxOpenItem item, required AppLocalizations loc}) => switch (item) {
  InboxOpenPage(:final page) => _pageSummary(page: page.page, loc: loc),
  InboxOpenTodo(:final todo) =>
    _approvalCommand(todo: todo) ?? _setupSummary(todo: todo, loc: loc) ?? _todoSummary(todo: todo),
};

List<String> _itemTags({required InboxOpenItem item, required AppLocalizations loc}) => switch (item) {
  InboxOpenPage(:final page) => _pageTags(page: page, loc: loc),
  InboxOpenTodo(:final todo) => _todoTags(todo: todo, loc: loc),
};

/// The priority [item]'s row names; null for a normal one.
SesoriInboxPriority? _shownPriority({required InboxOpenItem item}) {
  final priority = item.priority;
  return switch (priority) {
    SesoriInboxPriority.urgent || SesoriInboxPriority.high || SesoriInboxPriority.whenever => priority,
    SesoriInboxPriority.normal || SesoriInboxPriority.unknown => null,
  };
}

/// How long a row takes to turn read or unread.
const _readFade = Duration(milliseconds: 200);

/// How far [read] is on the way to [unread]: 0 for a read row, 1 for an unread one.
Color _readColor({required Color read, required Color unread, required double emphasis}) =>
    Color.lerp(read, unread, emphasis) ?? unread;

/// An item in the list: a glyph for its kind, its title, a one-line summary
/// and its tags. An unread item has a red dot on its glyph, and its title and
/// summary are bold in the full text colour, over a lighter background from
/// edge to edge; a read one's are regular and grey. Its time and tags follow, a step quieter, and a read one's priority
/// is toned down. An item that changed since the user read it has an orange dot and an orange
/// Updated tag instead, and one back from a snooze a tag that says so. A waiting urgent or high item has a bar in its
/// priority's colour at its leading edge. Its time stands beside the title, or
/// before the tags at large text sizes. The row opens the item. It keeps its
/// height when it turns read, and fades.
class const _InboxRow({
  required final InboxOpenItem item,
  required final _RowContent content,
  required final InboxItemMark mark,

  /// How far the row stands from the list's edges, which its background reaches.
  required final double inset,
  required final VoidCallback onTap,
}) extends StatefulWidget {
  @override
  State<_InboxRow> createState() => _InboxRowState();
}

class _InboxRowState() extends State<_InboxRow> {
  /// The last mark that had a tag. A row that turned read keeps the tag's
  /// place, so it doesn't get shorter.
  late InboxItemMark _taggedMark = widget.mark;

  @override
  void didUpdateWidget(_InboxRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mark != InboxItemMark.none) _taggedMark = widget.mark;
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: widget.mark == InboxItemMark.none ? 0 : 1),
    duration: context.isReducedMotion ? Duration.zero : _readFade,
    builder: (context, emphasis, _) => _row(context: context, emphasis: emphasis),
  );

  /// The row [emphasis] of the way from read to unread.
  Widget _row({required BuildContext context, required double emphasis}) {
    final loc = context.loc;
    final prego = context.prego;
    final mark = widget.mark;
    final item = widget.item;
    final (:time, :state, :summary, :priority, :issueReport, :approval, :labels) = widget.content;
    final (:key, :icon, :title) = switch (item) {
      InboxOpenPage(:final page) => (
        key: Key("sesori-question-${page.page.id}"),
        icon: TablerRegular.help,
        title: page.page.title,
      ),
      InboxOpenTodo(:final todo) => (
        key: Key("sesori-todo-${todo.id}"),
        icon: switch (InboxTodoPlacement.of(kind: todo.kind)) {
          InboxTodoPlacement.bugReport => TablerRegular.bug,
          InboxTodoPlacement.approval => TablerRegular.shield_check,
          InboxTodoPlacement.usersWork => TablerRegular.checklist,
        },
        title: markdownLinePlainText(line: todo.title),
      ),
    };
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    final textStyle = TextStyle(
      fontWeight: FontWeight.lerp(FontWeight.w400, FontWeight.w700, emphasis),
      color: _readColor(read: prego.colors.textSecondary, unread: prego.colors.textPrimary, emphasis: emphasis),
    );
    final quietColor = _readColor(
      read: prego.colors.textTertiary,
      unread: prego.colors.textSecondary,
      emphasis: emphasis,
    );
    final timeText = time == null
        ? null
        : Text(
            context.formatTimeOrDate(time),
            key: Key("sesori-inbox-time-${item.id}"),
            style: prego.textTheme.textXs.regular.copyWith(color: quietColor),
          );
    final hasTags =
        state != null ||
        priority != null ||
        issueReport ||
        approval != null ||
        labels.isNotEmpty ||
        _taggedMark == InboxItemMark.changed ||
        _taggedMark == InboxItemMark.returned;
    Widget titleText({required int maxLines}) => Text(
      title,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: textStyle,
      semanticsLabel: switch (mark) {
        InboxItemMark.none => null,
        InboxItemMark.unread || InboxItemMark.returned => loc.sesoriInboxUnreadTitle(title),
        InboxItemMark.changed => loc.sesoriInboxUpdatedTitle(title),
      },
    );
    final row = PregoGroupedRow(
      key: key,
      selectableText: true,
      icon: icon,
      iconDot: switch (mark) {
        InboxItemMark.none => null,
        InboxItemMark.unread || InboxItemMark.returned => prego.colors.fgErrorPrimary,
        InboxItemMark.changed => _warningColors(context: context).shape,
      },
      title: large
          ? LayoutBuilder(
              builder: (context, constraints) => titleText(
                maxLines: _regularLines(context: context, title: title, width: constraints.maxWidth),
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: PregoSpacing.md,
              children: [
                Expanded(child: titleText(maxLines: 1)),
                ?timeText,
              ],
            ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (summary != null && summary.isNotEmpty)
            Text(summary, maxLines: 1, overflow: TextOverflow.ellipsis, style: textStyle),
          if (hasTags || (large && timeText != null))
            Padding(
              padding: const EdgeInsetsDirectional.only(top: PregoSpacing.xs),
              child: _Tags(
                time: large ? timeText : null,
                state: state,
                priority: priority,
                issueReport: issueReport,
                approval: approval,
                labels: labels,
                mark: mark,
                taggedMark: _taggedMark,
                emphasis: emphasis,
                quietColor: quietColor,
              ),
            ),
        ],
      ),
      onTap: widget.onTap,
    );
    final barColor = priority == null || state != null ? null : _priorityBarColor(context: context, priority: priority);
    final marked = barColor == null
        ? row
        : Stack(
            children: [
              row,
              PositionedDirectional(
                start: 0,
                top: PregoSpacing.md,
                bottom: PregoSpacing.md,
                width: 3,
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: Key("sesori-priority-bar-${item.id}"),
                    decoration: BoxDecoration(
                      color: barColor.withValues(alpha: _readBarOpacity + (1 - _readBarOpacity) * emphasis),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ],
          );
    final inset = Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.inset),
      child: marked,
    );
    // A pinned approval stands on a card of its own.
    if (approval != null) return inset;
    return Material(
      color: prego.colors.bgSurface2.withValues(alpha: emphasis),
      child: inset,
    );
  }

  /// How strong a read row's priority bar is.
  static const double _readBarOpacity = 0.4;

  /// How many lines [title] takes in regular weight, two at most. Bold is
  /// wider but gets no line more, so the row keeps its height.
  static int _regularLines({required BuildContext context, required String title, required double width}) {
    final painter = TextPainter(
      text: TextSpan(
        text: title,
        style: DefaultTextStyle.of(context).style.copyWith(fontWeight: FontWeight.w400),
      ),
      maxLines: 2,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    return lines < 2 ? 1 : 2;
  }
}

/// The [time] when it has no room beside the title, the item's [state] and
/// [priority], when there is one, the bug report chip for an [issueReport] or
/// the tag of an [approval], that it is back from a snooze, the other
/// [labels], then Updated in orange for one that changed since the user read
/// it. The tag of [taggedMark] keeps its place once [mark] has none.
class const _Tags({
  required final Widget? time,
  required final ({IconData? icon, String label})? state,
  required final SesoriInboxPriority? priority,
  required final bool issueReport,
  required final ({IconData icon, String label})? approval,
  required final List<String> labels,
  required final InboxItemMark mark,
  required final InboxItemMark taggedMark,

  /// How far the row is from read (0) to unread (1).
  required final double emphasis,
  required final Color quietColor,
}) extends StatelessWidget {
  Widget _whileMarked({required Widget child}) => ExcludeSemantics(
    excluding: mark != taggedMark,
    child: Opacity(opacity: mark == taggedMark ? 1 : emphasis, child: child),
  );

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: PregoSpacing.xs,
    runSpacing: PregoSpacing.xs,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      ?time,
      if (state case (:final icon, :final label))
        PregoTag(icon: icon, label: label, accent: null, foreground: quietColor),
      if (priority case final priority?) _PriorityTag(priority: priority, emphasis: emphasis, quietColor: quietColor),
      if (issueReport)
        PregoTag(
          key: const Key("sesori-issue-report-tag"),
          icon: TablerRegular.bug,
          label: context.loc.sesoriIssueReportTag,
          accent: context.prego.colors.textDonePrimary,
        ),
      if (approval case (:final icon, :final label))
        PregoTag(icon: icon, label: label, accent: null, foreground: quietColor),
      if (taggedMark == InboxItemMark.returned)
        _whileMarked(
          child: PregoTag(
            key: const Key("sesori-inbox-returned-tag"),
            icon: TablerRegular.clock,
            label: context.loc.sesoriInboxReturnedTag,
            accent: null,
            foreground: quietColor,
          ),
        ),
      for (final label in labels) PregoTag(label: label, accent: null, foreground: quietColor),
      if (taggedMark == InboxItemMark.changed)
        _whileMarked(
          child: PregoTag(
            label: context.loc.sesoriTodoUpdatedTag,
            accent: _warningColors(context: context).text,
          ),
        ),
    ],
  );
}

/// The orange of an urgent item, and of one that changed since the user read
/// it: [text] for words, [shape] for fills.
({Color text, Color shape}) _warningColors({required BuildContext context}) {
  final colors = context.prego.colors;
  return colors.brightness == Brightness.dark
      ? (text: colors.fgWarningPrimary, shape: colors.fgWarningPrimary)
      // Warning 600 misses AA as text on the light panel.
      : (text: colors.smallWarningText, shape: colors.pointerWarningFill);
}

/// The colour of an urgent or high item's bar: orange or blue, never red,
/// which stands for unread. The other priorities have none.
Color? _priorityBarColor({required BuildContext context, required SesoriInboxPriority priority}) {
  final colors = context.prego.colors;
  return switch (priority) {
    SesoriInboxPriority.urgent => _warningColors(context: context).shape,
    SesoriInboxPriority.high => colors.brightness == Brightness.dark ? colors.borderBrand : colors.fgBrandPrimary,
    SesoriInboxPriority.normal || SesoriInboxPriority.whenever || SesoriInboxPriority.unknown => null,
  };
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
/// when it has none), a notification's agent sent it, Sesori asks to set up an
/// MCP server, and any other To-do's
/// agent waits on it. Null when no agent is named.
String? _todoAgentTag({required SesoriInboxTodo todo, required AppLocalizations loc}) {
  final agent = todo.forAgent;
  return switch (todo.kind) {
    SesoriInboxIssueReport() =>
      agent == null ? loc.sesoriIssueReportFiledBySesori : loc.sesoriIssueReportFiledBy(agent.name),
    SesoriInboxTodoNotification() => agent == null ? null : loc.sesoriTodoFrom(agent.name),
    SesoriApprovalMcpServerSetup() => loc.sesoriTalkSesori,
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
  // An approval closes as the user answered it, a setup request in the words
  // of its buttons and with the note they left.
  (InboxTodoPlacement.approval, SesoriInboxTodoDone(:final note)) when todo.kind is SesoriApprovalMcpServerSetup => (
    tag: loc.sesoriSetupOutcomeAllowed,
    detail: _nonBlank(text: note),
  ),
  (InboxTodoPlacement.approval, SesoriInboxTodoCantDo(:final note)) when todo.kind is SesoriApprovalMcpServerSetup => (
    tag: loc.sesoriSetupOutcomeDeclined,
    detail: _nonBlank(text: note),
  ),
  // Another approval's note says when the answer to another request covered it.
  (InboxTodoPlacement.approval, SesoriInboxTodoDone(:final note)) => (
    tag: loc.sesoriApprovalOutcomeApproved,
    detail: _nonBlank(text: note),
  ),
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
/// [InboxCubit] and the [BridgeIdentityCubit] above [context].
Future<void> showSesoriTodo({
  required BuildContext context,
  required SesoriInboxTodo todo,
  required ExternalLinkOpener openExternalLink,
  required PageFilePreviewCubitFactory createFilePreviewCubit,

  /// As [SesoriTodoDetail.knownClosed].
  required bool knownClosed,
  required McpSignInCubitFactory createMcpSignInCubit,
  required McpServerSetupCubitFactory createMcpServerSetupCubit,
  required IssueReportEditorOpener openIssueReportEditor,
  required SesoriSenderOpener openSender,
}) {
  final cubit = context.read<InboxCubit>();
  final bridgeIdentity = context.read<BridgeIdentityCubit>();
  final detail = SesoriTodoDetail(
    todo: todo,
    openExternalLink: openExternalLink,
    createFilePreviewCubit: createFilePreviewCubit,
    knownClosed: knownClosed,
    createMcpSignInCubit: createMcpSignInCubit,
    createMcpServerSetupCubit: createMcpServerSetupCubit,
    openIssueReportEditor: openIssueReportEditor,
    openSender: openSender,
  );
  final scrolls = SesoriTodoDetail.scrollsItself(todo: todo);
  // A setup request to answer is as tall as its fields, and the sheet scrolls it.
  final isSetup = todo.kind is SesoriInboxApproval && !scrolls;
  return showPregoModal<void>(
    context: context,
    title: _todoTitle(todo: todo, loc: context.loc),
    bodySize: scrolls
        ? PregoBottomSheetBodySize.full
        : (isSetup ? PregoBottomSheetBodySize.natural : PregoBottomSheetBodySize.seventyPercent),
    routeSettings: InboxItemRouteSettings(itemId: todo.id),
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: cubit),
        BlocProvider.value(value: bridgeIdentity),
      ],
      // The surface colour, so the answers' fade matches it.
      child: scrolls
          ? Material(color: context.prego.colors.bgSecondary, child: detail)
          : (isSetup ? detail : SingleChildScrollView(child: detail)),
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
  required final PageFilePreviewCubitFactory createFilePreviewCubit,

  /// As [SesoriTodoDetail.knownClosed].
  required final bool knownClosed,
  required final McpSignInCubitFactory createMcpSignInCubit,
  required final McpServerSetupCubitFactory createMcpServerSetupCubit,
  required final IssueReportEditorOpener openIssueReportEditor,
  required final SesoriSenderOpener openSender,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final detail = SesoriTodoDetail(
      todo: todo,
      openExternalLink: openExternalLink,
      createFilePreviewCubit: createFilePreviewCubit,
      knownClosed: knownClosed,
      createMcpSignInCubit: createMcpSignInCubit,
      createMcpServerSetupCubit: createMcpServerSetupCubit,
      openIssueReportEditor: openIssueReportEditor,
      openSender: openSender,
    );
    return PregoGlassScaffold(
      title: _todoTitle(todo: todo, loc: context.loc),
      titleLeading: null,
      titleKeptSuffix: null,
      titleMode: PregoTopNavigationTitleMode.inline,
      slivers: [
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(0, PregoSpacing.lg, 0, MediaQuery.paddingOf(context).bottom),
          sliver: SesoriTodoDetail.scrollsItself(todo: todo)
              ? SliverFillRemaining(
                  child: Material(color: context.prego.colors.bgSurface1, child: detail),
                )
              : SliverToBoxAdapter(child: detail),
        ),
      ],
    );
  }
}

/// The title over [todo] in full.
String _todoTitle({required SesoriInboxTodo todo, required AppLocalizations loc}) => switch (todo.kind) {
  SesoriApprovalMcpServerSetup() => markdownLinePlainText(line: todo.title),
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
  required final PageFilePreviewCubitFactory createFilePreviewCubit,

  /// Whether the To-do is known to be closed, as when it opens from a card in
  /// Sesori's chat about its outcome: while the lists still hold it open, it
  /// says it is closed instead of offering its actions.
  required final bool knownClosed,

  /// Opens the MCP inventory where an MCP sign-in To-do's server signs in.
  required final McpSignInCubitFactory createMcpSignInCubit,

  /// Answers a request to set up an MCP server.
  required final McpServerSetupCubitFactory createMcpServerSetupCubit,

  /// Opens the issue report editor on an agent's report To-do's draft.
  required final IssueReportEditorOpener openIssueReportEditor,

  /// Opens the chat of the agent, or Sesori, that sent a notification To-do.
  required final SesoriSenderOpener openSender,
}) extends StatefulWidget {
  /// Whether [todo]'s detail scrolls by itself in the height it gets, as an
  /// approval does to keep its answers in place, rather than taking all the
  /// height it needs.
  static bool scrollsItself({required SesoriInboxTodo todo}) => switch (todo.kind) {
    final SesoriInboxApproval approval => _setupRequest(approval: approval) == null,
    SesoriInboxTodoOrdinary() ||
    SesoriInboxTodoMcpSignIn() ||
    SesoriInboxTodoNotification() ||
    SesoriInboxIssueReport() => false,
  };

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

  late final InboxCubit _inbox = context.read<InboxCubit>();
  late final VoiceFields? _voiceFields;

  /// The computer whose lists last held the To-do, however the app moves
  /// while it is open.
  late OnlyComputer _computer;

  /// The version of the To-do read here, by when it last changed; null before
  /// the first. Each is read once, so one marked unread elsewhere stays so.
  ({int? updatedAt})? _read;

  @override
  void initState() {
    super.initState();
    _computer = _inbox.computer;
    _inbox.dropClosedTodoNote(todoId: widget.todo.id);
    _note = TextEditingController(text: _inbox.todoNote(todoId: widget.todo.id));
    _inbox.attachTodoNote(todoId: widget.todo.id, insertAtCursor: _insertAtCursor);
    _voiceFields = VoiceFieldsScope.maybeRead(context)?..open(surface: _voiceSurface);
    _lifecycle = AppLifecycleListener(onResume: _markRead);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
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
    _inbox.detachTodoNote(todoId: widget.todo.id, insertAtCursor: _insertAtCursor);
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

  VoiceSurface get _voiceSurface => _inbox.todoVoiceSurface(todoId: widget.todo.id);

  String _insertAtCursor({required VoiceFieldKind kind, required String id, required String words}) {
    _note.value = insertSpokenWords(value: _note.value, words: words, maxLength: null);
    return _note.text;
  }

  @override
  Widget build(BuildContext context) => BlocListener<InboxCubit, InboxState>(
    listener: (_, _) => _syncNote(inbox: _inbox),
    child: _buildDetail(context: context),
  );

  Widget _buildDetail({required BuildContext context}) {
    final loc = context.loc;
    final prego = context.prego;
    final inbox = context.watch<InboxCubit>();
    final state = inbox.state;
    if (state is InboxLoaded && state.todoById(id: widget.todo.id) != null) _computer = inbox.computer;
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
      computer: _computer,
      openExternalLink: widget.openExternalLink,
      createFilePreviewCubit: widget.createFilePreviewCubit,
    );
    if (todo.kind case final SesoriInboxApproval approval) {
      if (_setupRequest(approval: approval) case final request?) {
        return BlocProvider(
          create: (_) => widget.createMcpServerSetupCubit(computer: _computer, todoId: todo.id),
          child: _SetupDetail(todo: todo, request: request, blocked: blocked, knownClosed: widget.knownClosed),
        );
      }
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
                  time: null,
                  state: null,
                  // A bug report waits apart from the priorities of the user's work.
                  priority: issueReport == null ? todo.priority : null,
                  issueReport: issueReport != null,
                  approval: null,
                  labels: _todoTags(todo: todo, loc: loc),
                  mark: InboxItemMark.none,
                  taggedMark: InboxItemMark.none,
                  emphasis: 1,
                  quietColor: context.prego.colors.textTertiary,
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
                    field: (surface: _voiceSurface, kind: VoiceFieldKind.note, id: todo.id),
                    enabled: sending == null,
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
                                  bridgeId: _computer.bridgeId,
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
    if (_voiceFields?.holdsBack(context: context, surface: _voiceSurface) ?? false) return null;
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

/// Urgent is filled on an unread row so it reads first; on a read one, and for
/// the others, the tag is outlined. Its bold label keeps its width.
class const _PriorityTag({
  required final SesoriInboxPriority priority,

  /// How far the row is from read (0) to unread (1).
  required final double emphasis,
  required final Color quietColor,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    return switch (priority) {
      SesoriInboxPriority.urgent => DecoratedBox(
        decoration: BoxDecoration(
          color: prego.colors.fgPrimary.withValues(alpha: emphasis),
          border: Border.all(
            color: _readColor(read: prego.colors.borderPrimary, unread: prego.colors.fgPrimary, emphasis: emphasis),
          ),
          borderRadius: BorderRadius.circular(PregoRadius.sm),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xs, vertical: PregoSpacing.xxs),
          child: Text(
            loc.sesoriPriorityUrgent,
            style: prego.textTheme.textXs.bold.copyWith(
              color: _readColor(read: prego.colors.textTertiary, unread: prego.colors.bgSurface3, emphasis: emphasis),
            ),
          ),
        ),
      ),
      SesoriInboxPriority.high => PregoTag(label: loc.sesoriPriorityHigh, accent: null, foreground: quietColor),
      SesoriInboxPriority.normal => PregoTag(label: loc.sesoriPriorityNormal, accent: null, foreground: quietColor),
      SesoriInboxPriority.whenever => PregoTag(label: loc.sesoriPriorityWhenever, accent: null, foreground: quietColor),
      SesoriInboxPriority.unknown => const SizedBox.shrink(),
    };
  }
}
