import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "../../platform/external_link_opener.dart";
import "../../widgets/markdown_styles.dart";
import "../session_detail/question_page/question_page_question.dart";
import "../session_list/session_list_headings.dart";
import "sesori_status_view.dart";

/// A choice question with at most this many options is answered from its
/// card, as the Questions tab's Yes and No.
const _maxQuickOptions = 3;

/// The Questions tab: what agents wait on the user to answer, most urgent
/// first, then what the user answered lately.
class const SesoriQuestionsView({
  super.key,
  required final void Function({required SesoriInboxPage page}) onOpenPage,
  required final ExternalLinkOpener openExternalLink,

  /// Whether the tab names itself over its list; a host whose tab strip
  /// already names it and counts what waits leaves it out.
  required final bool showsHeading,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<InboxCubit>().state;
    return QuestionPageLinks(
      onTapLink: buildMarkdownLinkTapHandler(openExternalLink: openExternalLink),
      child: _InboxTab(
        title: showsHeading ? context.loc.sesoriTabQuestions : null,
        openCount: switch (state) {
          InboxLoaded(:final waitingPages) => waitingPages.length,
          InboxLoading() || InboxLoadFailed() => null,
        },
        state: state,
        loaded: (loaded) => _QuestionList(loaded: loaded, onOpenPage: onOpenPage),
      ),
    );
  }
}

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
      loaded: (loaded) => _TodoList(loaded: loaded, onOpenTodo: onOpenTodo),
    );
  }
}

/// A tab's heading with its open count, when it has a [title], over its list.
/// Loading, failing and the list cross-fade into each other.
class const _InboxTab({
  required final String? title,
  required final int? openCount,
  required final InboxState state,
  required final Widget Function(InboxLoaded loaded) loaded,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final title = this.title;
    final openCount = this.openCount;
    final duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          Padding(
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
          ),
          Divider(height: 1, thickness: 1, color: prego.colors.borderSecondary),
        ],
        Expanded(
          child: AnimatedSwitcher(
            duration: duration,
            child: switch (state) {
              InboxLoading() => const Center(key: ValueKey("loading"), child: PregoActivityIndicator(color: null)),
              InboxLoadFailed() => SesoriStatusView(
                key: const ValueKey("failed"),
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
              final InboxLoaded state => KeyedSubtree(key: const ValueKey("loaded"), child: loaded(state)),
            },
          ),
        ),
      ],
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

/// A scrolling list of keyed rows that open and close as they come and go,
/// with [empty] fading in once the last row has closed.
class const _InboxList<T>({
  required final List<T> entries,
  required final Key Function(T entry) entryKey,
  required final Widget Function(BuildContext context, int index, T entry) entryBuilder,
  required final String empty,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      // Every tab stays built; none may take the route's primary controller.
      primary: false,
      slivers: [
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

final class const _AnsweredHeadingEntry() extends _QuestionEntry;

/// A settled page and the line that says how it settled.
final class const _AnsweredEntry({required final SesoriInboxPage page, required final String outcome})
    extends _QuestionEntry;

class const _QuestionList({
  required final InboxLoaded loaded,
  required final void Function({required SesoriInboxPage page}) onOpenPage,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final InboxLoaded(:waitingPages, :answeredPages, :quickAnswers) = loaded;
    final entries = <_QuestionEntry>[
      for (final page in waitingPages) _WaitingEntry(page: page, send: quickAnswers[page.page.id]),
      if (waitingPages.isEmpty && answeredPages.isNotEmpty) const _NoneWaitingEntry(),
      if (answeredPages.isNotEmpty) const _AnsweredHeadingEntry(),
      for (final page in answeredPages)
        if (_outcome(page: page, loc: loc) case final outcome?) _AnsweredEntry(page: page, outcome: outcome),
    ];
    return _InboxList<_QuestionEntry>(
      entries: entries,
      empty: loc.sesoriQuestionsEmpty,
      // A page moving from waiting to answered is a new row there.
      entryKey: (entry) => switch (entry) {
        _WaitingEntry(:final page) => ValueKey("waiting-${page.page.id}"),
        _NoneWaitingEntry() => const ValueKey("none-waiting"),
        _AnsweredHeadingEntry() => const ValueKey("answered-heading"),
        _AnsweredEntry(:final page) => ValueKey("answered-${page.page.id}"),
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
        _AnsweredHeadingEntry() => SessionListHeading(
          heading: loc.sesoriQuestionsAnswered,
          isFirst: index == 0,
          action: null,
          accent: null,
        ),
        _AnsweredEntry(:final page, :final outcome) => PregoGroupedRowPosition(
          isLast: index == entries.length - 1,
          child: PregoGroupedRow(
            key: Key("sesori-answered-${page.page.id}"),
            title: Text(page.page.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              outcome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(TablerRegular.chevron_right),
            onTap: () => onOpenPage(page: page),
          ),
        ),
      },
    );
  }
}

/// How a settled page ended: what the user answered, that they rejected it
/// (with their note), or that Sesori withdrew it (with its reason).
String? _outcome({required SesoriInboxPage page, required AppLocalizations loc}) => switch (page.state) {
  SesoriInboxPageAnswered(:final answers) => _answerSummary(page: page.page, answers: answers, loc: loc),
  SesoriInboxPageRejected(:final note) => [loc.questionPageDismissed, ?note].join(" · "),
  SesoriInboxPageWithdrawn(:final reason) => loc.questionPageWithdrawn(reason),
  SesoriInboxPagePending() || SesoriInboxPageUnknown() => null,
};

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
            PageTextInput() || PageQuestionKindUnknown() => const <String, String>{},
          },
    };
    final summary = switch (value) {
      PageChoiceAnswer(:final optionId) => options[optionId],
      PageChoicesAnswer(:final optionIds) => [for (final id in optionIds) ?options[id]].join(", "),
      PageTextAnswer(:final text) => text,
      PageAnswerUnknown() || null => null,
    };
    if (summary != null && summary.isNotEmpty) return summary;
  }
  return loc.sesoriAnswerCount(answers.length);
}

// To-dos.

sealed class const _TodoEntry();

final class const _OpenTodoEntry({required final SesoriInboxTodo todo}) extends _TodoEntry;

/// Stands where the open To-dos were while closed ones show below.
final class const _NoneOpenEntry() extends _TodoEntry;

final class const _HistoryHeadingEntry() extends _TodoEntry;

final class const _ClosedTodoEntry({required final SesoriInboxTodo todo}) extends _TodoEntry;

class const _TodoList({
  required final InboxLoaded loaded,
  required final void Function({required SesoriInboxTodo todo}) onOpenTodo,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final InboxLoaded(:openTodos, :settledTodos) = loaded;
    final entries = <_TodoEntry>[
      for (final todo in openTodos) _OpenTodoEntry(todo: todo),
      if (openTodos.isEmpty && settledTodos.isNotEmpty) const _NoneOpenEntry(),
      if (settledTodos.isNotEmpty) const _HistoryHeadingEntry(),
      for (final todo in settledTodos) _ClosedTodoEntry(todo: todo),
    ];
    return _InboxList<_TodoEntry>(
      entries: entries,
      empty: loc.sesoriTodosEmpty,
      // A To-do closing is a new row under Closed.
      entryKey: (entry) => switch (entry) {
        _OpenTodoEntry(:final todo) => ValueKey("open-${todo.id}"),
        _NoneOpenEntry() => const ValueKey("none-open"),
        _HistoryHeadingEntry() => const ValueKey("history-heading"),
        _ClosedTodoEntry(:final todo) => ValueKey("closed-${todo.id}"),
      },
      entryBuilder: (context, index, entry) => switch (entry) {
        _OpenTodoEntry(:final todo) || _ClosedTodoEntry(:final todo) => PregoGroupedRowPosition(
          // Open and closed rows each make a card.
          isLast: index == entries.length - 1 || entries[index + 1].runtimeType != entry.runtimeType,
          child: _TodoRow(
            todo: todo,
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
        _HistoryHeadingEntry() => SessionListHeading(
          heading: loc.sesoriTodosHistory,
          isFirst: index == 0,
          action: null,
          accent: null,
        ),
      },
    );
  }
}

/// A To-do in a list: its title, a one-line summary and its tags, or for a
/// closed one who closed it. The row opens the To-do.
class const _TodoRow({required final SesoriInboxTodo todo, required final VoidCallback onTap}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final summary = _todoSummary(todo: todo);
    final outcome = _todoOutcome(todo: todo, loc: context.loc);
    return PregoGroupedRow(
      key: Key("sesori-todo-${todo.id}"),
      title: Text(markdownLinePlainText(line: todo.title), maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (summary.isNotEmpty) Text(summary, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (outcome != null)
            Text(
              outcome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              // The subtitle's size, set apart as who closed it.
              style: TextStyle(fontWeight: FontWeight.w500, color: prego.colors.textTertiary),
            )
          else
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

/// An open To-do's priority, who waits on it, and whether the user asked
/// about it or Sesori changed it.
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
        if (agent != null) PregoTag(label: loc.sesoriTodoFor(agent.name)),
        if (todo.question is SesoriInboxTodoQuestionAsked) PregoTag(label: loc.sesoriTodoAskedTag),
        if (todo.updatedAt != null) PregoTag(label: loc.sesoriTodoUpdatedTag),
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
String? _todoOutcome({required SesoriInboxTodo todo, required AppLocalizations loc}) => switch (todo.state) {
  SesoriInboxTodoDone(:final note) => switch (note?.trim()) {
    final note? when note.isNotEmpty => loc.sesoriTodoOutcomeDoneNote(note),
    _ => loc.sesoriTodoOutcomeDone,
  },
  SesoriInboxTodoCantDo(:final note) => loc.sesoriTodoOutcomeCantDo(note),
  SesoriInboxTodoWithdrawn(:final reason) => loc.sesoriTodoOutcomeWithdrawn(reason),
  SesoriInboxTodoOpen() || SesoriInboxTodoUnknown() => null,
};

/// Shows [todo] in a sheet on touch and a dialog under a pointer, with the
/// [InboxCubit] above [context].
Future<void> showSesoriTodo({
  required BuildContext context,
  required SesoriInboxTodo todo,
  required ExternalLinkOpener openExternalLink,
}) {
  final cubit = context.read<InboxCubit>();
  return showPregoModal<void>(
    context: context,
    title: context.loc.sesoriTodoTitle,
    bodySize: PregoBottomSheetBodySize.seventyPercent,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: SingleChildScrollView(
        child: SesoriTodoDetail(todo: todo, openExternalLink: openExternalLink),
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
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PregoGlassScaffold(
      title: context.loc.sesoriTodoTitle,
      titleKeptSuffix: null,
      titleMode: PregoTopNavigationTitleMode.inline,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(0, PregoSpacing.lg, 0, MediaQuery.paddingOf(context).bottom),
          sliver: SliverToBoxAdapter(
            child: SesoriTodoDetail(todo: todo, openExternalLink: openExternalLink),
          ),
        ),
      ],
    );
  }
}

/// One To-do in full: its tags, title, Markdown details with tappable
/// links, the user's question and Sesori's reply, then Done, Can't do and
/// Ask while it is open, or who closed it. It follows the [InboxCubit]'s
/// copy of [todo], and closes its own route once the user closed the To-do.
class const SesoriTodoDetail({
  super.key,
  required final SesoriInboxTodo todo,
  required final ExternalLinkOpener openExternalLink,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final state = context.watch<InboxCubit>().state;
    // Until the lists load, and once they no longer hold it (another profile
    // opened, or Sesori removed it), the To-do shows as it opened without
    // its actions' effect: the reason replaces or disables them.
    final (todo, send, blocked) = switch (state) {
      final InboxLoaded loaded => switch (loaded.todoById(id: this.todo.id)) {
        final todo? => (todo, loaded.todoOutcomes[todo.id], null),
        null => (this.todo, null, _Blocked.gone),
      },
      InboxLoading() => (this.todo, null, _Blocked.loading),
      InboxLoadFailed() => (this.todo, null, _Blocked.failed),
    };
    final outcome = _todoOutcome(todo: todo, loc: loc);
    final question = todo.question;
    final sending = switch (send) {
      InboxSending(:final choice) => choice,
      InboxSendFailed() || InboxSendChanged() || null => null,
    };
    final secondaryStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return QuestionPageLinks(
      onTapLink: (text, href, title) {
        final uri = Uri.tryParse(href ?? "");
        if (uri != null && isAllowedExternalLinkUri(uri: uri)) {
          return buildMarkdownLinkTapHandler(openExternalLink: openExternalLink)(text, href, title);
        }
        // A tap on a link the app won't open still answers.
        PregoPopupAlertPresenter.of(context).show(
          title: loc.sesoriLinkCantOpen,
          content: const PregoPopupAlertContent(),
          variant: PregoPopupAlertsNotificationsVariant.error,
        );
      },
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
                ],
              ),
            ),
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
                        loc.sesoriTodoAsked(asked),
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
                outcome,
                key: const Key("sesori-todo-outcome"),
                style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
              ),
            ] else if (blocked == _Blocked.gone) ...[
              const SizedBox(height: PregoSpacing.lg),
              Text(loc.sesoriTodoGone, key: const Key("sesori-todo-gone"), style: secondaryStyle),
            ] else if (todo.state is SesoriInboxTodoOpen) ...[
              const SizedBox(height: PregoSpacing.x2l),
              Wrap(
                spacing: PregoSpacing.md,
                runSpacing: PregoSpacing.md,
                children: [
                  PregoButtonsSolid(
                    key: Key("sesori-todo-done-${todo.id}"),
                    label: loc.sesoriTodoDone,
                    hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                    size: PregoButtonsSolidSize.md,
                    isLoading: sending == TodoOutcomeKind.done,
                    onPressed: sending != null || blocked != null ? null : () => unawaited(_markDone(context: context)),
                  ),
                  PregoButtonsSolid(
                    key: Key("sesori-todo-cant-${todo.id}"),
                    label: loc.sesoriTodoCantDo,
                    hierarchy: PregoButtonsSolidHierarchy.secondary,
                    size: PregoButtonsSolidSize.md,
                    isLoading: sending == TodoOutcomeKind.cantDo,
                    onPressed: sending != null || blocked != null ? null : () => unawaited(_cantDo(context: context)),
                  ),
                  PregoButtonsSolid(
                    key: Key("sesori-todo-ask-${todo.id}"),
                    label: loc.sesoriTodoAsk,
                    hierarchy: PregoButtonsSolidHierarchy.secondary,
                    size: PregoButtonsSolidSize.md,
                    onPressed: sending != null || blocked != null ? null : () => unawaited(_ask(context: context)),
                  ),
                ],
              ),
              AnimatedSize(
                duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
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
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Closes the route this To-do shows in, unless it already went: the user
  /// dismissed it, or another To-do replaced it, while the outcome was on its
  /// way.
  static void _closeRoute({required ModalRoute<Object?>? route}) {
    if (route != null && route.isActive) route.navigator?.removeRoute(route);
  }

  Future<void> _markDone({required BuildContext context}) async {
    final route = ModalRoute.of(context);
    final alerts = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    switch (await context.read<InboxCubit>().markDone(todoId: todo.id)) {
      case TodoOutcomeResult.sent:
        _closeRoute(route: route);
      case TodoOutcomeResult.alreadySettled:
        _showAlreadyClosed(alerts: alerts, loc: loc);
      // The To-do says so under its actions.
      case TodoOutcomeResult.failed:
        break;
    }
  }

  Future<void> _cantDo({required BuildContext context}) async {
    final route = ModalRoute.of(context);
    final cubit = context.read<InboxCubit>();
    final alerts = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    var sent = false;
    await showPregoModal<bool>(
      context: context,
      title: loc.sesoriTodoCantDoTitle,
      builder: (_) => _TextSheet(
        fieldKey: const Key("sesori-cant-do-note"),
        sendKey: const Key("sesori-cant-do-send"),
        label: loc.sesoriTodoCantDoLabel,
        hint: loc.sesoriTodoCantDoHint,
        required: loc.sesoriTodoCantDoNoteRequired,
        sendLabel: loc.sesoriTodoSheetSend,
        onSend: ({required text}) async => switch (await cubit.cantDo(todoId: todo.id, note: text)) {
          TodoOutcomeResult.sent => () {
            sent = true;
            return null;
          }(),
          // The note can't reach a closed To-do: the sheet closes onto how it
          // closed, and says why.
          TodoOutcomeResult.alreadySettled => () {
            _showAlreadyClosed(alerts: alerts, loc: loc);
            return null;
          }(),
          TodoOutcomeResult.failed => loc.sesoriInboxSendFailed,
        },
      ),
    );
    if (sent) _closeRoute(route: route);
  }

  static void _showAlreadyClosed({required PregoPopupAlertPresenter alerts, required AppLocalizations loc}) =>
      alerts.show(
        title: loc.sesoriTodoAlreadyClosed,
        content: const PregoPopupAlertContent(),
        variant: PregoPopupAlertsNotificationsVariant.info,
      );

  Future<void> _ask({required BuildContext context}) {
    final cubit = context.read<InboxCubit>();
    final loc = context.loc;
    final alerts = PregoPopupAlertPresenter.of(context);
    return showPregoModal<bool>(
      context: context,
      title: loc.sesoriTodoAskTitle,
      builder: (_) => _TextSheet(
        fieldKey: const Key("sesori-todo-ask-question"),
        sendKey: const Key("sesori-todo-ask-send"),
        label: loc.sesoriTodoAskLabel,
        hint: loc.sesoriTodoAskHint,
        required: loc.sesoriTodoAskRequired,
        sendLabel: loc.sesoriTodoSheetSend,
        onSend: ({required text}) async => switch (await cubit.askTodo(todoId: todo.id, question: text)) {
          TodoAskResult.asked => null,
          // Nothing is left to ask about: the sheet closes onto the To-do's
          // outcome, and says why.
          TodoAskResult.settled => () {
            _showAlreadyClosed(alerts: alerts, loc: loc);
            return null;
          }(),
          TodoAskResult.failed => loc.sesoriInboxSendFailed,
        },
      ),
    );
  }
}

/// Why a To-do's actions are out of reach.
enum _Blocked() {
  /// The To-do lists are loading.
  loading,

  /// The To-do lists failed to load.
  failed,

  /// The lists no longer hold the To-do.
  gone,
}

/// Asks for a line of text the agent needs, such as why the user can't do a
/// To-do or what they want to know; an empty one is pointed out rather than
/// sent. [onSend] answers why it did not go through, or null once the bridge
/// has it, which closes the sheet with true.
class const _TextSheet({
  required final Key fieldKey,
  required final Key sendKey,
  required final String label,
  required final String hint,
  required final String required,
  required final String sendLabel,
  required final Future<String?> Function({required String text}) onSend,
}) extends StatefulWidget {
  @override
  State<_TextSheet> createState() => _TextSheetState();
}

/// The longest Can't do note or question this app sends, in UTF-16 units
/// once trimmed, as Dart counts [String.length]. The bridge refuses a longer
/// question; it doesn't limit a Can't do note, so there this is the app's own
/// cap, kept the same so the sheet behaves alike.
const _maxTextLength = 4000;

class _TextSheetState() extends State<_TextSheet> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _sending = false;
  String? _failure;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _sending = true;
      _failure = null;
    });
    final failure = await widget.onSend(text: _controller.text.trim());
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _sending = false;
        _failure = failure;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final failure = _failure;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PregoInputField(
              key: widget.fieldKey,
              controller: _controller,
              label: widget.label,
              hintText: widget.hint,
              enabled: !_sending,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.send,
              validator: (value) => switch ((value ?? "").trim()) {
                "" => widget.required,
                // The bridge refuses longer, so retrying could never succeed.
                final text when text.length > _maxTextLength => loc.sesoriTodoTextTooLong,
                _ => null,
              },
              onSubmitted: (_) => unawaited(_send()),
            ),
            AnimatedSize(
              duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: failure != null
                  ? Padding(
                      padding: const EdgeInsets.only(top: PregoSpacing.md),
                      child: Text(
                        failure,
                        style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            const SizedBox(height: PregoSpacing.x2l),
            PregoSheetActions(
              secondary: PregoButtonsSolid(
                label: loc.sesoriTodoSheetCancel,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.lg,
                fullWidth: true,
                onPressed: _sending ? null : () => Navigator.of(context).pop(false),
              ),
              primary: PregoButtonsSolid(
                key: widget.sendKey,
                label: widget.sendLabel,
                hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                size: PregoButtonsSolidSize.lg,
                fullWidth: true,
                isLoading: _sending,
                onPressed: () => unawaited(_send()),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
    return Material(
      color: prego.colors.bgSurface3,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PregoRadius.x2l),
        side: urgent
            ? BorderSide(color: prego.colors.fgPrimary, width: 2)
            : BorderSide(color: prego.colors.borderSecondary),
      ),
      child: InkWell(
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
              AnimatedSize(
                duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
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
