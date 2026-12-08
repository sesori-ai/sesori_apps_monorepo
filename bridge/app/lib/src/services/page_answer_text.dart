import "package:sesori_shared/sesori_shared.dart";

/// How [pageAnswerLines] writes each answer, said once before them.
const String pageAnswerFormat =
    "Each line below is one question: its id and title, then the chosen option ids and labels or the text "
    "answer. Text answers, notes and “Anything else” are the user's own words.";

/// One line per question of [page] with its answer from [answers], then the
/// closing [note] when there is one, so the agent needs nothing else to act
/// on them.
List<String> pageAnswerLines({required PendingPage page, required List<PageAnswer> answers, required String? note}) {
  final byQuestion = {for (final answer in answers) answer.questionId: answer};
  return [
    for (final section in page.sections)
      for (final question in section.questions) _answerLine(question: question, answer: byQuestion[question.id]),
    if (note != null) "Anything else: ${noticeUserText(text: note)}",
  ];
}

/// The user's free text on one line, quoted, so a line break in it can't
/// pass for a line of the notice or break its frame.
String noticeUserText({required String text}) => "“${text.trim().replaceAll(RegExp(r"\s*\n\s*"), " / ")}”";

/// An agent's own text on one line, quoted.
String noticePlainText({required String text}) => "“${text.replaceAll(RegExp(r"\s+"), " ").trim()}”";

/// [text] quoted on one line with Markdown syntax escaped, for a summary,
/// which renders as Markdown.
String noticeMarkdownQuoted({required String text}) {
  final inline = text
      .replaceAll(RegExp(r"\s+"), " ")
      .trim()
      .replaceAllMapped(RegExp(r"[\\`*_\[\]<>~|#!]"), (match) => "\\${match[0]}");
  return "“$inline”";
}

/// `- id “Title”: answer; note: …`, on one line.
String _answerLine({required PageQuestion question, required PageAnswer? answer}) {
  final value = switch ((question.kind, answer?.value)) {
    (_, null) => "no answer",
    (PageSingleChoice(:final options), PageChoiceAnswer(:final optionId)) => _option(
      options: options,
      optionId: optionId,
    ),
    (PageMultipleChoice(:final options), PageChoicesAnswer(:final optionIds)) => [
      for (final optionId in optionIds) _option(options: options, optionId: optionId),
    ].join(", "),
    (_, PageTextAnswer(:final text)) => noticeUserText(text: text),
    // Submit validation lets no other pairing through.
    (_, PageChoiceAnswer() || PageChoicesAnswer() || PageAnswerUnknown()) => "no answer",
  };
  final note = answer?.note;
  return "- ${question.id} ${noticePlainText(text: question.title)}: $value"
      "${note == null ? "" : "; note: ${noticeUserText(text: note)}"}";
}

String _option({required List<PageOption> options, required String optionId}) {
  final label = options.where((option) => option.id == optionId).firstOrNull?.label;
  return label == null ? optionId : "$optionId ${noticePlainText(text: label)}";
}
