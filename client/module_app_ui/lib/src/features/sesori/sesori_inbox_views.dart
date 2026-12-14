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
import "../issue_report/issue_report_editor_view.dart";
import "../mcp/mcp_sign_in_sheet.dart";
import "../session_detail/question_page/question_page_question.dart";
import "../session_detail/question_page/question_page_screen.dart";
import "../session_detail/session_detail_presentation_scope.dart";
import "../session_list/session_list_headings.dart";
import "sesori_status_view.dart";

part "sesori_approval_views.dart";

/// A choice question with at most this many options is answered from its
/// card, as the Questions tab's Yes and No.
const _maxQuickOptions = 3;

/// The Questions tab: what agents wait on the user to answer, most urgent
/// first, then what the user answered lately.
class const SesoriQuestionsView({
  super.key,
  required final void Function({required SesoriInboxPage page}) onOpenPage,
  required final ExternalLinkOpener openExternalLink,
  required final FilePreviewCubitFactory createFilePreviewCubit,

  /// Whether the tab names itself over its list; a host whose tab strip
  /// already names it and counts what waits leaves it out.
  required final bool showsHeading,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<InboxCubit>().state;
    return QuestionPageLinks(
      onTapLink: _inboxLinkTapHandler(
        context: context,
        openExternalLink: openExternalLink,
        createFilePreviewCubit: createFilePreviewCubit,
      ),
      child: _InboxTab(
        title: showsHeading ? context.loc.sesoriTabQuestions : null,
        openCount: switch (state) {
          InboxLoaded(:final waitingPages) => waitingPages.length,
          InboxLoading() || InboxLoadFailed() => null,
        },
        state: state,
        loaded: ({required loaded, required heading}) =>
            _QuestionList(loaded: loaded, heading: heading, onOpenPage: onOpenPage),
      ),
    );
  }
}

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

/// The To-dos tab: work only the user can do, most urgent first, then what
/// was closed lately. Each row opens the To-do through [onOpenTodo].
class const SesoriTodosView({
  super.key,
  required final void Function({required SesoriInboxTodo todo}) onOpenTodo,

  /// As [SesoriQuestionsView.showsHeading].
  required final bool showsHeading,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<InboxCubit>().state;
    return _InboxTab(
      title: showsHeading ? context.loc.sesoriTodosTitle : null,
      openCount: switch (state) {
        InboxLoaded(:final openTodos) => openTodos.length,
        InboxLoading() || InboxLoadFailed() => null,
      },
      state: state,
      loaded: ({required loaded, required heading}) =>
          _TodoList(loaded: loaded, heading: heading, onOpenTodo: onOpenTodo),
    );
  }
}

/// A tab's heading with its open count, when it has a [title], over its list.
/// The list scrolls the heading away with it, behind whatever its host lays
/// over its top. Loading, failing and the list cross-fade into each other.
class const _InboxTab({
  required final String? title,
  required final int? openCount,
  required final InboxState state,
  required final Widget Function({required InboxLoaded loaded, required Widget? heading}) loaded,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final title = this.title;
    final openCount = this.openCount;
    final duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);
    final heading = title == null
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.lg, PregoSpacing.xl, PregoSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Text(title, style: prego.textTheme.textXl.bold.copyWith(color: prego.colors.textPrimary)),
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
          child: loaded(loaded: state, heading: heading),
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
class const _InboxList<T>({
  required final Widget? heading,
  required final List<T> entries,
  required final Key Function(T entry) entryKey,
  required final Widget Function(BuildContext context, int index, T entry) entryBuilder,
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
          padding: EdgeInsets.fromLTRB(
            PregoSpacing.xl,
            PregoSpacing.xl,
            PregoSpacing.xl,
            PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
          ),
          sliver: SliverMainAxisGroup(
            slivers: [
              PregoAnimatedSliverList<T>(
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

// Questions.

sealed class const _QuestionEntry();

final class const _WaitingEntry({required final SesoriInboxPage page, required final InboxSend<String>? send})
    extends _QuestionEntry;

/// Stands where the waiting questions were while answered ones show below.
final class const _NoneWaitingEntry() extends _QuestionEntry;

/// The Answered heading, which folds the settled pages under it.
final class const _AnsweredHeadingEntry({required final int count, required final bool expanded})
    extends _QuestionEntry;

/// A settled page and how it settled.
final class const _AnsweredEntry({required final SesoriInboxPage page, required final _Outcome outcome})
    extends _QuestionEntry;

final class const _OlderPagesEntry({required final InboxOlder older}) extends _QuestionEntry;

class const _QuestionList({
  required final InboxLoaded loaded,
  required final Widget? heading,
  required final void Function({required SesoriInboxPage page}) onOpenPage,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final InboxLoaded(:waitingPages, :answeredPages, :settledPageCount, :olderPages, :expandedSections, :quickAnswers) =
        loaded;
    // A page just answered here shows before the next load counts it.
    final settledCount = math.max(settledPageCount, answeredPages.length);
    final expanded = expandedSections.contains(InboxSettledSection.answeredPages);
    final entries = <_QuestionEntry>[
      for (final page in waitingPages) _WaitingEntry(page: page, send: quickAnswers[page.page.id]),
      if (waitingPages.isEmpty && settledCount > 0) const _NoneWaitingEntry(),
      if (settledCount > 0) _AnsweredHeadingEntry(count: settledCount, expanded: expanded),
      if (expanded) ...[
        for (final page in answeredPages)
          if (_pageOutcome(page: page, loc: loc) case final outcome?) _AnsweredEntry(page: page, outcome: outcome),
        if (olderPages is! InboxOlderNone) _OlderPagesEntry(older: olderPages),
      ],
    ];
    return _InboxList<_QuestionEntry>(
      heading: heading,
      entries: entries,
      empty: loc.sesoriQuestionsEmpty,
      // A page moving from waiting to answered is a new row there.
      entryKey: (entry) => switch (entry) {
        _WaitingEntry(:final page) => ValueKey("waiting-${page.page.id}"),
        _NoneWaitingEntry() => const ValueKey("none-waiting"),
        _AnsweredHeadingEntry() => const ValueKey("answered-heading"),
        _AnsweredEntry(:final page) => ValueKey("answered-${page.page.id}"),
        _OlderPagesEntry() => const ValueKey("older-pages"),
      },
      entryBuilder: (context, index, entry) => switch (entry) {
        _WaitingEntry(:final page, :final send) => Padding(
          padding: const EdgeInsets.only(bottom: PregoSpacing.lg),
          child: _QuestionCard(
            page: page,
            send: send,
            onOpen: () => onOpenPage(page: page),
          ),
        ),
        _NoneWaitingEntry() => Padding(
          padding: const EdgeInsets.symmetric(vertical: PregoSpacing.lg),
          child: Text(
            loc.sesoriQuestionsEmpty,
            textAlign: TextAlign.center,
            style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
          ),
        ),
        _AnsweredHeadingEntry(:final count, :final expanded) => _SettledHeading(
          heading: loc.sesoriQuestionsAnsweredHeading(count),
          section: InboxSettledSection.answeredPages,
          expanded: expanded,
          isFirst: index == 0,
        ),
        _AnsweredEntry(:final page, :final outcome) => PregoGroupedRowPosition(
          isLast: index == entries.length - 1 || entries[index + 1] is! _AnsweredEntry,
          child: _SettledRow(
            key: Key("sesori-answered-${page.page.id}"),
            title: page.page.title,
            outcome: outcome,
            onTap: () => onOpenPage(page: page),
          ),
        ),
        _OlderPagesEntry(:final older) => _ShowOlder(older: older, section: InboxSettledSection.answeredPages),
      },
    );
  }
}

/// How a settled item ended, as a tag that says who closed it and how, and
/// the detail that goes with it: the user's answer or note, or Sesori's
/// reason.
typedef _Outcome = ({String tag, String? detail});

/// How a settled page ended: what the user answered, that they rejected it
/// (with their note), or that Sesori withdrew it (with its reason).
_Outcome? _pageOutcome({required SesoriInboxPage page, required AppLocalizations loc}) => switch (page.state) {
  SesoriInboxPageAnswered(:final answers, :final note) => (
    tag: loc.sesoriQuestionsAnswered,
    detail: [_answerSummary(page: page.page, answers: answers, loc: loc), ?_nonBlank(text: note)].join(" · "),
  ),
  SesoriInboxPageRejected(:final note) => (tag: loc.questionPageRejected, detail: _nonBlank(text: note)),
  SesoriInboxPageWithdrawn(:final reason) => (tag: loc.questionPageWithdrawnTitle, detail: _nonBlank(text: reason)),
  SesoriInboxPagePending() || SesoriInboxPageUnknown() => null,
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
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final detail = outcome.detail;
    return PregoGroupedRow(
      selectableText: true,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: prego.colors.textSecondary),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: PregoSpacing.xxs),
        child: Row(
          children: [
            PregoTag(label: outcome.tag),
            if (detail != null) ...[
              const SizedBox(width: PregoSpacing.xs),
              Expanded(child: Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ],
        ),
      ),
      trailing: const Icon(TablerRegular.chevron_right),
      onTap: onTap,
    );
  }
}

/// Below a settled list that continues: Show older loads the next slice, with
/// a spinner while it comes and Try again after it failed.
class const _ShowOlder({required final InboxOlder older, required final InboxSettledSection section})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return Padding(
      padding: const EdgeInsets.only(top: PregoSpacing.md),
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

/// A waiting question: who asks and how urgently, its title, and either its
/// one-tap answers or Answer. The whole card opens the page.
class const _QuestionCard({
  required final SesoriInboxPage page,
  required final InboxSend<String>? send,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final questions = _questionsOf(page: page.page);
    final agent = page.forAgent;
    final meta = [
      if (agent != null) loc.sesoriQuestionFrom(agent.name),
      context.formatTimestamp(page.createdAt),
      if (questions.length > 1) loc.sesoriQuestionCount(questions.length),
      if (page.updatedAt != null) loc.sesoriQuestionUpdated,
    ].join(" · ");
    final sending = switch (send) {
      InboxSending(:final choice) => choice,
      InboxSendFailed() || InboxSendChanged() || null => null,
    };
    final isSending = sending != null;
    final quick = _quickQuestion(page: page.page);
    final List<Widget> actions = switch (quick) {
      (question: PageQuestion(:final id), :final options) => [
        for (final option in options)
          PregoButtonsSolid(
            key: Key("sesori-quick-${page.page.id}-${option.id}"),
            label: option.label,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.sm,
            isLoading: sending == option.id,
            onPressed: isSending
                ? null
                : () => unawaited(
                    context.read<InboxCubit>().quickAnswer(page: page, questionId: id, optionId: option.id),
                  ),
          ),
        PregoButtonsSolid(
          key: Key("sesori-reply-${page.page.id}"),
          label: loc.sesoriQuestionReply,
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.sm,
          onPressed: isSending ? null : onOpen,
        ),
      ],
      null => [
        PregoButtonsSolid(
          key: Key("sesori-answer-${page.page.id}"),
          label: loc.sesoriQuestionAnswer,
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.sm,
          onPressed: onOpen,
        ),
      ],
    };
    return _InboxCard(
      key: Key("sesori-question-${page.page.id}"),
      priority: page.priority,
      meta: meta,
      title: Text(page.page.title, style: _titleStyle(prego: context.prego)),
      // A one-tap answer is only as informed as the card, so the card shows
      // the question itself.
      details: switch (quick) {
        (:final question, options: _) => switch ([
          if (question.title != page.page.title) question.title,
          ?question.body,
        ]) {
          [] => null,
          final parts => parts.join("\n\n"),
        },
        null => null,
      },
      actions: actions,
      notice: switch (send) {
        InboxSendFailed() => loc.sesoriInboxSendFailed,
        InboxSendChanged() => loc.sesoriInboxQuestionChanged,
        InboxSending() || null => null,
      },
      onTap: isSending ? null : onOpen,
    );
  }
}

/// The page's one short single-choice question, when the card can show all of
/// the page there is to read and so offer one-tap answers.
({PageQuestion question, List<PageOption> options})? _quickQuestion({required PendingPage page}) => switch (page) {
  PendingPage(
    intro: null,
    sections: [PageSection(heading: null, body: null, images: [], questions: [final question])],
  ) =>
    switch (question) {
      PageQuestion(images: [], kind: PageSingleChoice(:final options))
          when options.isNotEmpty &&
              options.length <= _maxQuickOptions &&
              options.every((option) => option.description == null && option.image == null && !option.recommended) =>
        (question: question, options: options),
      _ => null,
    },
  _ => null,
};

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

// To-dos.

sealed class const _TodoEntry();

final class const _OpenTodoEntry({required final SesoriInboxTodo todo}) extends _TodoEntry;

/// The heading over the approvals pinned on top.
final class const _ApprovalsHeadingEntry({required final int count}) extends _TodoEntry;

final class const _ApprovalEntry({required final SesoriInboxTodo todo, required final SesoriInboxApproval approval})
    extends _TodoEntry;

/// The heading over the other open To-dos, under the approvals.
final class const _OpenHeadingEntry() extends _TodoEntry;

/// Stands where the open To-dos were while closed ones show below.
final class const _NoneOpenEntry() extends _TodoEntry;

/// The Closed heading, which folds the settled To-dos under it.
final class const _HistoryHeadingEntry({required final int count, required final bool expanded}) extends _TodoEntry;

final class const _ClosedTodoEntry({required final SesoriInboxTodo todo, required final _Outcome outcome})
    extends _TodoEntry;

final class const _OlderTodosEntry({required final InboxOlder older}) extends _TodoEntry;

class const _TodoList({
  required final InboxLoaded loaded,
  required final Widget? heading,
  required final void Function({required SesoriInboxTodo todo}) onOpenTodo,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final InboxLoaded(:openTodos, :settledTodos, :settledTodoCount, :olderTodos, :expandedSections) = loaded;
    // A To-do just closed here shows before the next load counts it.
    final settledCount = math.max(settledTodoCount, settledTodos.length);
    final expanded = expandedSections.contains(InboxSettledSection.closedTodos);
    // Approvals wait on top: an agent is blocked until the user answers.
    final approvals = [
      for (final todo in openTodos)
        if (todo.kind case final SesoriInboxApproval approval) _ApprovalEntry(todo: todo, approval: approval),
    ];
    final others = [
      for (final todo in openTodos)
        if (todo.kind is! SesoriInboxApproval) _OpenTodoEntry(todo: todo),
    ];
    final entries = <_TodoEntry>[
      if (approvals.isNotEmpty) ...[
        _ApprovalsHeadingEntry(count: approvals.length),
        ...approvals,
        if (others.isNotEmpty) const _OpenHeadingEntry(),
      ],
      ...others,
      if (openTodos.isEmpty && settledCount > 0) const _NoneOpenEntry(),
      if (settledCount > 0) _HistoryHeadingEntry(count: settledCount, expanded: expanded),
      if (expanded) ...[
        for (final todo in settledTodos)
          if (_todoOutcome(todo: todo, loc: loc) case final outcome?) _ClosedTodoEntry(todo: todo, outcome: outcome),
        if (olderTodos is! InboxOlderNone) _OlderTodosEntry(older: olderTodos),
      ],
    ];
    return _InboxList<_TodoEntry>(
      heading: heading,
      entries: entries,
      empty: loc.sesoriTodosEmpty,
      // A To-do closing is a new row under Closed.
      entryKey: (entry) => switch (entry) {
        _OpenTodoEntry(:final todo) => ValueKey("open-${todo.id}"),
        _ApprovalsHeadingEntry() => const ValueKey("approvals-heading"),
        _ApprovalEntry(:final todo) => ValueKey("approval-${todo.id}"),
        _OpenHeadingEntry() => const ValueKey("open-heading"),
        _NoneOpenEntry() => const ValueKey("none-open"),
        _HistoryHeadingEntry() => const ValueKey("history-heading"),
        _ClosedTodoEntry(:final todo) => ValueKey("closed-${todo.id}"),
        _OlderTodosEntry() => const ValueKey("older-todos"),
      },
      entryBuilder: (context, index, entry) => switch (entry) {
        _ApprovalsHeadingEntry(:final count) => _ApprovalsHeading(count: count),
        _ApprovalEntry(:final todo, :final approval) => Padding(
          padding: const EdgeInsets.only(bottom: PregoSpacing.lg),
          child: _ApprovalCard(
            todo: todo,
            approval: approval,
            send: loaded.todoOutcomes[todo.id],
            onOpen: () => onOpenTodo(todo: todo),
          ),
        ),
        _OpenHeadingEntry() => const _OpenTodosHeading(),
        _OpenTodoEntry(:final todo) => PregoGroupedRowPosition(
          isLast: index == entries.length - 1 || entries[index + 1] is! _OpenTodoEntry,
          child: _TodoRow(
            todo: todo,
            onTap: () => onOpenTodo(todo: todo),
          ),
        ),
        _ClosedTodoEntry(:final todo, :final outcome) => PregoGroupedRowPosition(
          isLast: index == entries.length - 1 || entries[index + 1] is! _ClosedTodoEntry,
          child: _SettledRow(
            key: Key("sesori-todo-${todo.id}"),
            title: markdownLinePlainText(line: todo.title),
            outcome: outcome,
            onTap: () => onOpenTodo(todo: todo),
          ),
        ),
        _NoneOpenEntry() => Padding(
          padding: const EdgeInsets.symmetric(vertical: PregoSpacing.lg),
          child: Text(
            loc.sesoriTodosEmpty,
            textAlign: TextAlign.center,
            style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
          ),
        ),
        _HistoryHeadingEntry(:final count, :final expanded) => _SettledHeading(
          heading: loc.sesoriTodosHistory(count),
          section: InboxSettledSection.closedTodos,
          expanded: expanded,
          isFirst: index == 0,
        ),
        _OlderTodosEntry(:final older) => _ShowOlder(older: older, section: InboxSettledSection.closedTodos),
      },
    );
  }
}

/// An open To-do in a list: its title, a one-line summary and its tags. The
/// row opens the To-do.
class const _TodoRow({required final SesoriInboxTodo todo, required final VoidCallback onTap}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = _todoSummary(todo: todo);
    return PregoGroupedRow(
      key: Key("sesori-todo-${todo.id}"),
      selectableText: true,
      title: Text(markdownLinePlainText(line: todo.title), maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (summary.isNotEmpty) Text(summary, maxLines: 1, overflow: TextOverflow.ellipsis),
          Padding(
            padding: const EdgeInsets.only(top: PregoSpacing.xs),
            child: _TodoTags(todo: todo),
          ),
        ],
      ),
      trailing: const Icon(TablerRegular.chevron_right),
      onTap: onTap,
    );
  }
}

/// An open To-do's priority, who waits on it, and whether it is back with
/// Sesori to refine or Sesori changed it.
class const _TodoTags({required final SesoriInboxTodo todo}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final agent = todo.forAgent;
    return Wrap(
      spacing: PregoSpacing.xs,
      runSpacing: PregoSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _PriorityTag(priority: todo.priority),
        // A notification's agent sent it; any other To-do's agent waits on it.
        if (agent != null)
          PregoTag(
            label: todo.kind is SesoriInboxTodoNotification
                ? loc.sesoriTodoFrom(agent.name)
                : loc.sesoriTodoFor(agent.name),
          ),
        // While it is back with Sesori, an earlier change is beside the point.
        if (todo.question is SesoriInboxTodoQuestionAsked)
          PregoTag(label: loc.sesoriTodoRefiningTag)
        else if (todo.updatedAt != null)
          PregoTag(label: loc.sesoriTodoUpdatedTag),
      ],
    );
  }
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

/// Who closed [todo] and how, or null while it is open.
_Outcome? _todoOutcome({required SesoriInboxTodo todo, required AppLocalizations loc}) => switch (todo.state) {
  // An approval closes as the user answered it.
  SesoriInboxTodoDone() when todo.kind is SesoriInboxApproval => (tag: loc.sesoriApprovalOutcomeApproved, detail: null),
  SesoriInboxTodoCantDo() when todo.kind is SesoriInboxApproval => (tag: loc.sesoriApprovalOutcomeDenied, detail: null),
  SesoriInboxTodoDone(:final note) => (tag: loc.sesoriTodoOutcomeDone, detail: _nonBlank(text: note)),
  // The wire's "can't do" is the user's rejection; its note may be empty.
  SesoriInboxTodoCantDo(:final note) => (tag: loc.sesoriTodoOutcomeRejected, detail: _nonBlank(text: note)),
  SesoriInboxTodoWithdrawn(:final reason) => (tag: loc.questionPageWithdrawnTitle, detail: _nonBlank(text: reason)),
  SesoriInboxTodoOpen() || SesoriInboxTodoUnknown() => null,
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

/// Shows the To-dos list in a sheet on touch and a dialog under a pointer,
/// with the [InboxCubit] above [context], for a host whose To-dos tab is out
/// of sight. A row opens its To-do through [onOpenTodo], with [closeList] to
/// close the list once the To-do leads elsewhere, such as to a chat.
Future<void> showSesoriTodos({
  required BuildContext context,
  required void Function({required SesoriInboxTodo todo, required VoidCallback closeList}) onOpenTodo,
}) {
  final cubit = context.read<InboxCubit>();
  return showPregoModal<void>(
    context: context,
    title: context.loc.sesoriTodosTitle,
    bodySize: PregoBottomSheetBodySize.seventyPercent,
    builder: (listContext) => BlocProvider.value(
      value: cubit,
      child: SesoriTodosView(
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

/// Shows the Questions list as [showSesoriTodos] does the To-dos. A row opens
/// its page through [onOpenPage].
Future<void> showSesoriQuestions({
  required BuildContext context,
  required void Function({required SesoriInboxPage page}) onOpenPage,
  required ExternalLinkOpener openExternalLink,
  required FilePreviewCubitFactory createFilePreviewCubit,
}) {
  final cubit = context.read<InboxCubit>();
  return showPregoModal<void>(
    context: context,
    title: context.loc.sesoriTabQuestions,
    bodySize: PregoBottomSheetBodySize.seventyPercent,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: SesoriQuestionsView(
        onOpenPage: onOpenPage,
        openExternalLink: openExternalLink,
        createFilePreviewCubit: createFilePreviewCubit,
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
      titleKeptSuffix: null,
      titleMode: PregoTopNavigationTitleMode.inline,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(0, PregoSpacing.lg, 0, MediaQuery.paddingOf(context).bottom),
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
String _todoTitle({required SesoriInboxTodo todo, required AppLocalizations loc}) =>
    todo.kind is SesoriInboxApproval ? loc.sesoriApprovalTag : loc.sesoriTodoTitle;

/// Closes [route], unless it already went: the user dismissed it, or another
/// To-do replaced it, while an outcome was on its way.
void _closeRoute({required ModalRoute<Object?>? route}) {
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
/// note (an agent's issue report offers Review and send, and Discard; a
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
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
      InboxSendFailed() || InboxSendChanged() || null => null,
    };
    final secondaryStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final issueReport = switch (todo.kind) {
      final SesoriInboxIssueReport report => report,
      _ => null,
    };
    final pendingSignIn = switch (todo.kind) {
      final SesoriInboxTodoMcpSignIn signIn when todo.state is SesoriInboxTodoOpen && !widget.knownClosed => signIn,
      _ => null,
    };
    return QuestionPageLinks(
      onTapLink: onTapLink,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, 0, PregoSpacing.xl, PregoSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A closed To-do says who closed it below instead.
            if (outcome == null) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _TodoTags(todo: todo),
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
                  ),
                  if (todo.details.trim().isNotEmpty) ...[
                    const SizedBox(height: PregoSpacing.md),
                    QuestionPageMarkdown(data: todo.details, textStyle: null),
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
                          final reply? when reply.isNotEmpty => QuestionPageMarkdown(data: reply, textStyle: null),
                          _ => Text(loc.sesoriTodoAnsweredNoReply, style: secondaryStyle),
                        },
                    ],
                  ),
                ),
              ),
            ],
            if (outcome != null) ...[
              const SizedBox(height: PregoSpacing.lg),
              Text(
                [outcome.tag, ?outcome.detail].join(" · "),
                key: const Key("sesori-todo-outcome"),
                style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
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
                      label: loc.sesoriTodoReviewAndSend,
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
                      label: loc.sesoriTodoDiscard,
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

  /// The note to send, or null when it is too long: the field says why.
  String? _checkedNote() => (_formKey.currentState?.validate() ?? false) ? _note.text.trim() : null;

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
        if (mounted) _note.clear();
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
  required final InboxSend<TodoOutcomeKind>? send,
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
          padding: const EdgeInsets.only(top: PregoSpacing.md),
          child: Text(
            loc.sesoriInboxSendFailed,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
          ),
        ),
        (_, _Blocked.loading) => Padding(
          padding: const EdgeInsets.only(top: PregoSpacing.md),
          child: Text(loc.sesoriTodoReloading, key: const Key("sesori-todo-loading"), style: secondaryStyle),
        ),
        // The list's Retry is behind the sheet: the To-do offers its own.
        (_, _Blocked.failed) => Padding(
          padding: const EdgeInsets.only(top: PregoSpacing.md),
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

// Shared card.

TextStyle _titleStyle({required PregoDesignSystem prego}) =>
    prego.textTheme.textMd.regular.copyWith(color: prego.colors.textPrimary);

/// One waiting item: its priority and [meta] line, [title], Markdown
/// [details], then [actions]. An urgent one stands out with a heavier edge.
class const _InboxCard({
  super.key,
  required final SesoriInboxPriority priority,
  required final String? meta,
  required final Widget title,
  required final String? details,
  required final List<Widget> actions,

  /// Why the last action did not go through, shown under the actions.
  required final String? notice,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final meta = this.meta;
    final details = this.details;
    final notice = this.notice;
    final urgent = priority == SesoriInboxPriority.urgent;
    final card = Material(
      color: prego.colors.bgSurface3,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PregoRadius.x2l),
        side: urgent
            ? BorderSide(color: prego.colors.fgPrimary, width: 2)
            : BorderSide(color: prego.colors.borderSecondary),
      ),
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(PregoSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _PriorityTag(priority: priority),
                  if (meta != null)
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: PregoSpacing.md),
                        child: Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: PregoSpacing.sm),
              title,
              if (details != null && details.trim().isNotEmpty) ...[
                const SizedBox(height: PregoSpacing.xs),
                QuestionPageMarkdown(data: details, textStyle: null),
              ],
              const SizedBox(height: PregoSpacing.lg),
              Wrap(spacing: PregoSpacing.md, runSpacing: PregoSpacing.md, children: actions),
              PregoAnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: notice != null
                    ? Padding(
                        padding: const EdgeInsets.only(top: PregoSpacing.md),
                        child: Text(
                          notice,
                          style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
    return PregoSelectableTapTarget(tappable: onTap != null, child: card);
  }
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
      SesoriInboxPriority.high => PregoTag(label: loc.sesoriPriorityHigh),
      SesoriInboxPriority.normal => PregoTag(label: loc.sesoriPriorityNormal),
      SesoriInboxPriority.whenever => PregoTag(label: loc.sesoriPriorityWhenever),
      SesoriInboxPriority.unknown => const SizedBox.shrink(),
    };
  }
}
