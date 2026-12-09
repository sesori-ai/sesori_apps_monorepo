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

/// The To-dos tab: work only the user can do, most urgent first. Each is
/// settled from its card, as Done or as Can't do with a reason.
class const SesoriTodosView({
  super.key,
  required final ExternalLinkOpener openExternalLink,

  /// As [SesoriQuestionsView.showsHeading].
  required final bool showsHeading,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<InboxCubit>().state;
    return QuestionPageLinks(
      onTapLink: buildMarkdownLinkTapHandler(openExternalLink: openExternalLink),
      child: _InboxTab(
        title: showsHeading ? context.loc.sesoriTodosTitle : null,
        openCount: switch (state) {
          InboxLoaded(:final openTodos) => openTodos.length,
          InboxLoading() || InboxLoadFailed() => null,
        },
        state: state,
        loaded: (loaded) => _TodoList(loaded: loaded),
      ),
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
      selectsText: false,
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

class const _TodoList({required final InboxLoaded loaded}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final InboxLoaded(:openTodos, :todoOutcomes) = loaded;
    return _InboxList<SesoriInboxTodo>(
      entries: openTodos,
      empty: context.loc.sesoriTodosEmpty,
      entryKey: (todo) => ValueKey(todo.id),
      entryBuilder: (context, index, todo) => Padding(
        padding: const EdgeInsets.only(bottom: PregoSpacing.lg),
        child: _TodoCard(todo: todo, outcome: todoOutcomes[todo.id]),
      ),
    );
  }
}

class const _TodoCard({required final SesoriInboxTodo todo, required final InboxSend<TodoOutcomeKind>? outcome})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final agent = todo.forAgent;
    final outcome = this.outcome;
    final sending = switch (outcome) {
      InboxSending(:final choice) => choice,
      InboxSendFailed() || InboxSendChanged() || null => null,
    };
    return _InboxCard(
      key: Key("sesori-todo-${todo.id}"),
      priority: todo.priority,
      meta: agent == null ? null : loc.sesoriTodoFor(agent.name),
      title: QuestionPageMarkdown(
        data: todo.title,
        textStyle: _titleStyle(prego: context.prego),
      ),
      details: todo.details,
      // A To-do often holds text to reuse, such as a draft to send, so its
      // text can be selected and copied.
      selectsText: true,
      actions: [
        PregoButtonsSolid(
          key: Key("sesori-todo-done-${todo.id}"),
          label: loc.sesoriTodoDone,
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.sm,
          isLoading: sending == TodoOutcomeKind.done,
          onPressed: sending != null ? null : () => unawaited(context.read<InboxCubit>().markDone(todoId: todo.id)),
        ),
        PregoButtonsSolid(
          key: Key("sesori-todo-cant-${todo.id}"),
          label: loc.sesoriTodoCantDo,
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.sm,
          isLoading: sending == TodoOutcomeKind.cantDo,
          onPressed: sending != null ? null : () => unawaited(_cantDo(context: context)),
        ),
      ],
      // A To-do has no content Sesori changes, so only a failure has a notice.
      notice: outcome is InboxSendFailed ? loc.sesoriInboxSendFailed : null,
      onTap: null,
    );
  }

  Future<void> _cantDo({required BuildContext context}) {
    final cubit = context.read<InboxCubit>();
    return showPregoModal<void>(
      context: context,
      title: context.loc.sesoriTodoCantDoTitle,
      builder: (_) => _CantDoSheet(
        onSend: ({required note}) => cubit.cantDo(todoId: todo.id, note: note),
      ),
    );
  }
}

/// Asks why the user can't do a To-do; the agent needs the reason, so an
/// empty one is pointed out rather than sent. Closes once the bridge has it.
class const _CantDoSheet({required final Future<bool> Function({required String note}) onSend}) extends StatefulWidget {
  @override
  State<_CantDoSheet> createState() => _CantDoSheetState();
}

class _CantDoSheetState() extends State<_CantDoSheet> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _sending = false;
  bool _failed = false;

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
      _failed = false;
    });
    final sent = await widget.onSend(note: _controller.text.trim());
    if (!mounted) return;
    if (sent) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _sending = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PregoInputField(
              key: const Key("sesori-cant-do-note"),
              controller: _controller,
              label: loc.sesoriTodoCantDoLabel,
              hintText: loc.sesoriTodoCantDoHint,
              enabled: !_sending,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.send,
              validator: (value) => (value ?? "").trim().isEmpty ? loc.sesoriTodoCantDoNoteRequired : null,
              onSubmitted: (_) => unawaited(_send()),
            ),
            AnimatedSize(
              duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _failed
                  ? Padding(
                      padding: const EdgeInsets.only(top: PregoSpacing.md),
                      child: Text(
                        loc.sesoriInboxSendFailed,
                        style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            const SizedBox(height: PregoSpacing.x2l),
            PregoSheetActions(
              secondary: PregoButtonsSolid(
                label: loc.sesoriTodoCantDoCancel,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.lg,
                fullWidth: true,
                onPressed: _sending ? null : () => Navigator.of(context).pop(),
              ),
              primary: PregoButtonsSolid(
                key: const Key("sesori-cant-do-send"),
                label: loc.sesoriTodoCantDoSend,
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
/// When [selectsText], the title and details can be selected and copied; a
/// card that opens on a tap keeps the tap instead.
class const _InboxCard({
  super.key,
  required final SesoriInboxPriority priority,
  required final String? meta,
  required final Widget title,
  required final String? details,
  required final List<Widget> actions,
  required final bool selectsText,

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
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        if (details != null && details.trim().isNotEmpty) ...[
          const SizedBox(height: PregoSpacing.xs),
          QuestionPageMarkdown(data: details, textStyle: null),
        ],
      ],
    );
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
              if (selectsText) PregoReadableSelectionArea(child: text) else text,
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
    // A card that opens on a tap is a control: a page drag selects around it,
    // and its click cursor is not overridden by the text's I-beam.
    return selectsText ? card : SelectionContainer.disabled(child: card);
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
