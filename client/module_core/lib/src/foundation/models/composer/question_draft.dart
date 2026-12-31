/// What the user picked and typed for one question of a request and has not
/// sent.
final class const QuestionDraft({
  required final Set<String> selectedLabels,
  required final String customText,
  required final bool customSelected,
  required final bool isDeclined,
});
