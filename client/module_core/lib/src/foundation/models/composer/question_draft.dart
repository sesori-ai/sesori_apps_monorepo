import "package:sesori_shared/sesori_shared.dart";

/// The question that unsent picks belong to. Request ids start again with each
/// harness and bridge, so it holds the whole question: another one under the
/// same id never gets these picks.
typedef QuestionDraftKey = ({String? accountId, String? bridgeId, SesoriQuestionAsked question});

/// What the user picked and typed for one question of a request and has not
/// sent.
final class const QuestionDraft({
  required final Set<String> selectedLabels,
  required final String customText,
  required final bool customSelected,
  required final bool isDeclined,
});
