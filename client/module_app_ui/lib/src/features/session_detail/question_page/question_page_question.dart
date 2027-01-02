import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../widgets/markdown_styles.dart";
import "../../../widgets/voice_fields.dart";
import "../../../widgets/voice_text_field.dart";
import "../file_preview/file_reference_code_syntax.dart";
import "../widgets/request_option_tile.dart";
import "question_page_image.dart";
import "question_page_secret_field.dart";

/// Images in a page's text box are this tall at most.
const questionPageImageMaxHeight = 420.0;
const _optionImageMaxHeight = 160.0;
const _issueDuration = Duration(milliseconds: 200);

/// The page's intro and its section and question bodies: muted, and smaller
/// than a question's title on every scale, so the questions lead.
TextStyle questionPageBodyStyle({required PregoDesignSystem prego}) =>
    prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);

/// What Submit found wrong with one question.
enum QuestionPageIssue() {
  /// A required question has no answer.
  needsAnswer,

  /// The bridge needs an option picked, and the question has only a note.
  needsPick,

  /// The bridge refused the answer it was given.
  refused,
}

/// How links in a page's Markdown open: through the session for an agent's
/// page, or only to the web for a page Sesori filed. The page's route
/// provides it.
class const QuestionPageLinks({super.key, required final MarkdownTapLinkCallback onTapLink, required super.child})
    extends InheritedWidget {
  static MarkdownTapLinkCallback of(BuildContext context) {
    final links = context.getInheritedWidgetOfExactType<QuestionPageLinks>();
    return (links ?? (throw StateError("QuestionPageLinks was not found in the widget tree"))).onTapLink;
  }

  @override
  bool updateShouldNotify(QuestionPageLinks oldWidget) => false;
}

/// Agent-written Markdown in the chat's styles. Images in it render nothing,
/// so the page never loads from the network; the agent shows images through
/// the page's own image fields. Links open only when tapped. A single newline
/// breaks the line, as the writer meant, rather than joining the lines. It is
/// set in [textStyle], or the chat's text when null.
class const QuestionPageMarkdown({
  super.key,
  required final String data,
  required final TextStyle? textStyle,

  /// Laid over the chat's link style when given.
  required final TextStyle? linkStyle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // ignore: no_slop_linter/prefer_required_named_parameters, callback signature is defined by MarkdownBody.onTapLink
    void onTapLink(String text, String? href, String title) => QuestionPageLinks.of(context)(text, href, title);
    final styleSheet = _styleSheet(prego: context.prego, textStyle: textStyle, linkStyle: linkStyle);
    return MarkdownBody(
      data: data,
      selectable: false,
      softLineBreak: true,
      onTapLink: onTapLink,
      imageBuilder: (_, _, _) => const SizedBox.shrink(),
      styleSheet: styleSheet,
      bulletBuilder: buildMarkdownBulletBuilder(styleSheet: styleSheet),
      blockSyntaxes: sessionMarkdownBlockSyntaxes,
      inlineSyntaxes: sessionMarkdownInlineSyntaxes,
      builders: buildSessionMarkdownBuilders(
        highlightEnabled: true,
        copyTooltip: context.loc.sessionDetailCopy,
        onTapLink: onTapLink,
        imageBuilder: null,
      ),
    );
  }
}

/// The chat's style sheet, with its text, inline spans, headings and blocks
/// set in [textStyle] when given, so one run of text keeps one size. Inline
/// code keeps the chat's ratio to its text.
MarkdownStyleSheet _styleSheet({
  required PregoDesignSystem prego,
  required TextStyle? textStyle,
  required TextStyle? linkStyle,
}) {
  final chat = buildChatMessageMarkdownStyleSheet(prego: prego);
  if (textStyle == null) return chat.copyWith(a: chat.a?.merge(linkStyle));
  final bold = textStyle.copyWith(fontWeight: chat.strong?.fontWeight);
  final codeSize = switch ((textStyle.fontSize, chat.p?.fontSize)) {
    (final size?, final chatSize?) => size * prego.textTheme.inlineCodeSize / chatSize,
    _ => textStyle.fontSize,
  };
  return chat.copyWith(
    p: textStyle,
    listBullet: textStyle,
    blockquote: textStyle,
    checkbox: textStyle,
    tableHead: bold,
    tableBody: textStyle,
    h1: bold,
    h2: bold,
    h3: bold,
    h4: bold,
    h5: bold,
    h6: bold,
    code: chat.code?.copyWith(fontSize: codeSize),
    a: textStyle.copyWith(color: chat.a?.color).merge(linkStyle),
    em: textStyle.copyWith(fontStyle: FontStyle.italic),
    strong: bold,
    del: textStyle.copyWith(decoration: TextDecoration.lineThrough),
  );
}

/// A free-text box styled like the question sheet's own answer box. Read-only
/// on a read-only page, where it keeps its text and a drag still selects it.
class const QuestionPageTextField({
  super.key,
  required final TextEditingController controller,
  required final String hint,
  required final bool enabled,
  required final bool isFlagged,
  required final int minLines,
  required final ValueChanged<String> onChanged,

  /// Which text of the page it is, for the words spoken into it.
  required final VoiceFieldId voiceField,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final hasVoice = VoiceFieldsScope.maybeOf(context) != null;
    // With a microphone, one line is as tall as its touch target.
    final verticalPadding = hasVoice ? 13.0 : 10.0;
    final endRoom = hasVoice ? 12 + voiceFieldEndRoom : 12.0;
    final style = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textPrimary);
    Widget box({required double bottomRoom}) => TextField(
      controller: controller,
      readOnly: !enabled,
      minLines: 1,
      maxLines: 8,
      style: style,
      textAlignVertical: TextAlignVertical.top,
      decoration: InputDecoration(
        hintText: hint,
        border: InputBorder.none,
        isDense: true,
        visualDensity: VisualDensity.standard,
        contentPadding: EdgeInsetsDirectional.fromSTEB(
          12,
          verticalPadding,
          endRoom,
          math.max(verticalPadding, bottomRoom),
        ),
        suffixIcon: PregoInputFieldMinHeight(
          endRoom: endRoom,
          height: minLines * MediaQuery.textScalerOf(context).lineHeightOf(style: style) + 2 * verticalPadding,
        ),
        suffixIconConstraints: const BoxConstraints(),
      ),
      onChanged: onChanged,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: prego.colors.bgSecondary,
        borderRadius: BorderRadius.circular(PregoRadius.lg),
        border: Border.all(color: isFlagged ? prego.colors.borderError : prego.colors.borderSecondary),
      ),
      child: hasVoice
          ? VoiceTextField(
              field: voiceField,
              enabled: enabled,
              box: box,
            )
          : box(bottomRoom: 0),
    );
  }
}

/// One question: its number and title, its section's context when it is the
/// section's only question, its text and images, then the control its kind
/// needs, and for a choice question a note.
class const QuestionPageQuestion({
  super.key,
  required final VoiceSurface voiceSurface,
  required final PageQuestion question,

  /// Its place on the page, such as "2" or "1.2".
  required final String number,
  required final PageAnswer? answer,

  /// Whether it is new or changed since the user last saw the page.
  required final bool isUpdated,
  required final bool enabled,
  required final QuestionPageIssue? issue,

  /// The text question's answer box.
  required final TextEditingController answerController,

  /// The choice question's note.
  required final TextEditingController noteController,

  /// Whether the choice question shows its note row. A read-only page hides
  /// an empty note; a submitting page keeps it so nothing below moves.
  required final bool showsNote,

  /// The section's heading, body and images, shown under the title when this
  /// is the section's only question; null when the section shows them above.
  required final Widget? sectionContext,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final cubit = context.read<PendingPageCubit>();
    final body = question.body;
    final titleStyle = prego.textTheme.textMd.bold;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The number, title and body are selectable together, so a selection
        // across questions copies each one whole; the Required tag and the
        // reason stay out, as the options below do, which are tap targets.
        PregoReadableSelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The number hangs before the title, so a long title wraps under
              // itself rather than under its number.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    number,
                    key: Key("question-page-number-${question.id}"),
                    style: titleStyle.copyWith(color: prego.colors.textBrandSecondary),
                  ),
                  const SizedBox(width: PregoSpacing.sm),
                  Expanded(
                    child: Wrap(
                      spacing: PregoSpacing.md,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          question.title,
                          key: Key("question-page-question-title-${question.id}"),
                          style: titleStyle.copyWith(color: prego.colors.textPrimary),
                        ),
                        if (isUpdated)
                          SelectionContainer.disabled(
                            child: PregoTag(
                              key: Key("question-page-updated-${question.id}"),
                              label: loc.sesoriTodoUpdatedTag,
                              accent: prego.colors.smallWarningText,
                            ),
                          ),
                        if (question.isRequired)
                          SelectionContainer.disabled(
                            child: Text(
                              loc.questionPageRequired,
                              style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textTertiary),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              // The reason grows in below the title, so the question it explains
              // stays where Submit scrolled it.
              PregoAnimatedSize(
                duration: _issueDuration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: switch (issue) {
                  final issue? => Padding(
                    padding: const EdgeInsetsDirectional.only(top: PregoSpacing.xs),
                    child: Semantics(
                      liveRegion: true,
                      child: SelectionContainer.disabled(
                        child: Text(
                          switch (issue) {
                            QuestionPageIssue.needsAnswer => loc.questionPageNeedsAnswer,
                            QuestionPageIssue.needsPick => loc.questionPageNeedsPick,
                            QuestionPageIssue.refused => loc.questionPageAnswerRefused,
                          },
                          key: Key("question-page-issue-${question.id}"),
                          style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textErrorPrimary),
                        ),
                      ),
                    ),
                  ),
                  null => const SizedBox(width: double.infinity),
                },
              ),
              if (sectionContext case final sectionContext?) ...[
                const SizedBox(height: PregoSpacing.md),
                sectionContext,
              ],
              if (body != null) ...[
                const SizedBox(height: PregoSpacing.sm),
                QuestionPageMarkdown(
                  key: Key("question-page-body-${question.id}"),
                  data: body,
                  textStyle: questionPageBodyStyle(prego: prego),
                  linkStyle: null,
                ),
              ],
            ],
          ),
        ),
        for (final image in question.images) ...[
          const SizedBox(height: PregoSpacing.md),
          QuestionPageImage(image: image, maxHeight: questionPageImageMaxHeight),
        ],
        const SizedBox(height: PregoSpacing.lg),
        switch (question.kind) {
          PageSingleChoice(:final options) => _Options(
            options: options,
            isMultiple: false,
            selected: switch (answer?.value) {
              PageChoiceAnswer(:final optionId) => {optionId},
              null ||
              PageAnswerUnknown() ||
              PageChoicesAnswer() ||
              PageTextAnswer() ||
              PageSecretKeyAnswer() ||
              PageSecretLoginAnswer() ||
              PageSecretProvided() => const {},
            },
            enabled: enabled,
            // Tapping the picked option clears it, so an optional question can
            // go back to unanswered.
            onTap: ({required optionId, required isSelected}) =>
                cubit.setChoice(questionId: question.id, optionId: isSelected ? null : optionId),
          ),
          PageMultipleChoice(:final options) => _Options(
            options: options,
            isMultiple: true,
            selected: switch (answer?.value) {
              PageChoicesAnswer(:final optionIds) => optionIds.toSet(),
              null ||
              PageAnswerUnknown() ||
              PageChoiceAnswer() ||
              PageTextAnswer() ||
              PageSecretKeyAnswer() ||
              PageSecretLoginAnswer() ||
              PageSecretProvided() => const {},
            },
            enabled: enabled,
            onTap: ({required optionId, required isSelected}) {
              final picked = switch (answer?.value) {
                PageChoicesAnswer(:final optionIds) => optionIds,
                null ||
                PageAnswerUnknown() ||
                PageChoiceAnswer() ||
                PageTextAnswer() ||
                PageSecretKeyAnswer() ||
                PageSecretLoginAnswer() ||
                PageSecretProvided() => const <String>[],
              };
              // Kept in the options' order, whatever order they were tapped in.
              final next = {...picked, optionId};
              if (isSelected) next.remove(optionId);
              cubit.setChoices(
                questionId: question.id,
                optionIds: [
                  for (final option in options)
                    if (next.contains(option.id)) option.id,
                ],
              );
            },
          ),
          PageTextInput() => QuestionPageTextField(
            key: Key("question-page-answer-${question.id}"),
            controller: answerController,
            hint: enabled ? loc.questionPageAnswerHint : loc.questionPageNoAnswer,
            enabled: enabled,
            isFlagged: issue != null,
            minLines: 3,
            onChanged: (text) => cubit.setText(questionId: question.id, text: text),
            voiceField: (surface: voiceSurface, kind: VoiceFieldKind.answer, id: question.id),
          ),
          PageSecretInput(:final form, :final retention) when form != PageSecretForm.unknown => QuestionPageSecretField(
            question: question,
            form: form,
            retention: retention,
            answer: answer,
            enabled: enabled,
            isFlagged: issue != null,
          ),
          PageSecretInput() || PageQuestionKindUnknown() => Text(
            loc.questionPageUnsupportedQuestion,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
          ),
        },
        // The row folds away when the page settles while open.
        if (question.kind case PageSingleChoice() || PageMultipleChoice())
          QuestionPageFold(
            shown: showsNote,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(top: PregoSpacing.xs),
              child: QuestionPageTextField(
                key: Key("question-page-note-${question.id}"),
                controller: noteController,
                hint: loc.questionPageNoteHint,
                enabled: enabled,
                isFlagged: false,
                minLines: 1,
                onChanged: (note) => cubit.setQuestionNote(questionId: question.id, note: note),
                voiceField: (surface: voiceSurface, kind: VoiceFieldKind.questionNote, id: question.id),
              ),
            ),
          ),
      ],
    );
  }
}

/// Shows [child] while [shown]. It fades as it folds away and as it unfolds,
/// so its content never vanishes in one frame; reduced motion swaps it at once.
class const QuestionPageFold({super.key, required final bool shown, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: context.isReducedMotion ? Duration.zero : _issueDuration,
    // Eased at both ends both ways, so a fold starts gently enough for its
    // fade to show; a steep curve run backwards spends half of it in a frame.
    switchInCurve: Curves.easeInOutCubic,
    switchOutCurve: Curves.easeInOutCubic,
    layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
    transitionBuilder: (child, animation) => SizeTransition(
      sizeFactor: animation,
      alignment: Alignment.topCenter,
      child: FadeTransition(opacity: animation, child: child),
    ),
    child: shown
        ? KeyedSubtree(key: const ValueKey(true), child: child)
        : const SizedBox(key: ValueKey(false), width: double.infinity),
  );
}

class const _Options({
  required final List<PageOption> options,
  required final bool isMultiple,
  required final Set<String> selected,
  required final bool enabled,
  required final void Function({required String optionId, required bool isSelected}) onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final option in options)
          RequestOptionTile(
            key: Key("question-page-option-${option.id}"),
            label: option.label,
            // A link in it opens on its own tap; any other tap picks the option.
            description: switch (option.description) {
              final description? => QuestionPageMarkdown(
                data: description,
                textStyle: requestOptionDescriptionStyle(
                  prego: prego,
                  isSelected: selected.contains(option.id),
                ),
                linkStyle: requestOptionLinkStyle(prego: prego, isSelected: selected.contains(option.id)),
              ),
              null => null,
            },
            isMultiple: isMultiple,
            isSelected: selected.contains(option.id),
            onTap: enabled ? () => onTap(optionId: option.id, isSelected: selected.contains(option.id)) : null,
            badge: option.recommended
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      color: prego.colors.bgBrandSecondary,
                      borderRadius: BorderRadius.circular(PregoRadius.full),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.sm, vertical: 1),
                      child: Text(
                        context.loc.questionPageRecommended,
                        style: prego.textTheme.textXs.medium.copyWith(
                          color: switch (prego.colors.brightness) {
                            Brightness.light => prego.colors.textBrandSecondary,
                            Brightness.dark => prego.colors.textPrimary,
                          },
                        ),
                      ),
                    ),
                  )
                : null,
            footer: switch (option.image) {
              final image? => QuestionPageImage(image: image, maxHeight: _optionImageMaxHeight),
              null => null,
            },
          ),
      ],
    );
  }
}
