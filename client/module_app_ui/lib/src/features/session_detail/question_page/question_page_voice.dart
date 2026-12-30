import "package:flutter/widgets.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../../widgets/voice_field_input.dart";
import "../../../widgets/voice_fields.dart";

/// Takes words that arrive once their page has closed: they go to the end of
/// the field's unsent text, for when the page opens again. A page that already
/// settled takes none.
VoiceWordsReceiver keepSpokenWords({required PendingPageCubit cubit}) => ({required field, required words}) {
  final state = cubit.state;
  if (state is! PageEditing) return false;
  final target = spokenWordsTarget(page: state.page, field: field);
  final draft = cubit.unsentDraft;
  final answer = draft.answers[target.id];
  final text = switch (target.kind) {
    VoiceFieldKind.answer => questionPageAnswerText(answer: answer),
    VoiceFieldKind.questionNote => answer?.note,
    VoiceFieldKind.note => draft.note,
    VoiceFieldKind.refineNote => cubit.refineNote,
    VoiceFieldKind.rejectNote => cubit.rejectNote,
  };
  setQuestionPageText(
    cubit: cubit,
    field: target,
    text: insertSpokenWords(
      value: TextEditingValue(text: text ?? ""),
      words: words,
      maxLength: null,
    ).text,
  );
  return true;
};

/// The text of [page] that takes words spoken for [field]: its own, or
/// "Anything else?" once an update took its question away.
VoiceFieldId spokenWordsTarget({required PendingPage page, required VoiceFieldId field}) {
  final questions = page.sections.expand((section) => section.questions);
  final onPage = switch (field.kind) {
    VoiceFieldKind.answer => questions.any((question) => question.id == field.id && question.kind is PageTextInput),
    VoiceFieldKind.questionNote => questions.any((question) => question.id == field.id),
    VoiceFieldKind.note || VoiceFieldKind.refineNote || VoiceFieldKind.rejectNote => true,
  };
  return onPage ? field : (surface: field.surface, kind: VoiceFieldKind.note, id: field.surface);
}

/// Tells the page what its [field] now holds.
void setQuestionPageText({required PendingPageCubit cubit, required VoiceFieldId field, required String text}) {
  switch (field.kind) {
    case VoiceFieldKind.answer:
      cubit.setText(questionId: field.id, text: text);
    case VoiceFieldKind.questionNote:
      cubit.setQuestionNote(questionId: field.id, note: text);
    case VoiceFieldKind.note:
      cubit.setNote(note: text);
    case VoiceFieldKind.refineNote:
      cubit.setRefineNote(note: text);
    case VoiceFieldKind.rejectNote:
      cubit.setRejectNote(note: text);
  }
}

/// The text typed as [answer], null when it is none.
String? questionPageAnswerText({required PageAnswer? answer}) => switch (answer?.value) {
  PageTextAnswer(:final text) => text,
  PageAnswerUnknown() ||
  PageChoiceAnswer() ||
  PageChoicesAnswer() ||
  PageSecretKeyAnswer() ||
  PageSecretLoginAnswer() ||
  PageSecretProvided() ||
  null => null,
};
