import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "question_page_question.dart";

/// How many answers the user sent in earlier rounds of a page that came back,
/// with a button that unfolds them: each question over what they answered.
class const QuestionPageSentAnswers({super.key, required final List<SesoriInboxSentPart> parts})
    extends StatefulWidget {
  @override
  State<QuestionPageSentAnswers> createState() => _QuestionPageSentAnswersState();
}

class _QuestionPageSentAnswersState() extends State<QuestionPageSentAnswers> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(TablerRegular.circle_check, size: PregoIconSize.md, color: prego.colors.fgSuccessPrimary),
            const SizedBox(width: PregoSpacing.md),
            Expanded(
              child: Text(
                loc.questionPageSentEarlier(widget.parts.length),
                key: const Key("question-page-sent-count"),
                style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
              ),
            ),
            PregoButtonsSolid(
              key: const Key("question-page-sent-toggle"),
              label: _isOpen ? loc.sesoriInboxHideSettled : loc.sesoriInboxShowSettled,
              hierarchy: PregoButtonsSolidHierarchy.tertiary,
              size: PregoButtonsSolidSize.sm,
              onPressed: () => setState(() => _isOpen = !_isOpen),
            ),
          ],
        ),
        QuestionPageFold(
          shown: _isOpen,
          child: PregoReadableSelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final SesoriInboxSentPart(:question, :answer) in widget.parts) ...[
                  const SizedBox(height: PregoSpacing.md),
                  Text(question.title, style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary)),
                  for (final line in [
                    ?_answered(context: context, question: question, answer: answer),
                    ?answer.note,
                  ])
                    Text(line, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary)),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String? _answered({
    required BuildContext context,
    required PageQuestion question,
    required PageAnswer answer,
  }) {
    final labels = switch (question.kind) {
      PageSingleChoice(:final options) || PageMultipleChoice(:final options) => {
        for (final option in options) option.id: option.label,
      },
      PageTextInput() || PageSecretInput() || PageQuestionKindUnknown() => const <String, String>{},
    };
    return switch (answer.value) {
      PageChoiceAnswer(:final optionId) => labels[optionId],
      PageChoicesAnswer(:final optionIds) => [for (final id in optionIds) ?labels[id]].join(", "),
      PageTextAnswer(:final text) => text,
      // The bridge keeps a secret's place only, never its value.
      PageSecretKeyAnswer() ||
      PageSecretLoginAnswer() ||
      PageSecretProvided() => context.loc.questionPageSecretProvided,
      PageAnswerUnknown() || null => null,
    };
  }
}
