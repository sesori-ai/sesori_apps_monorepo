import "package:flutter/widgets.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../../widgets/voice_field_input.dart";
import "../../../widgets/voice_fields.dart";

/// Takes words that arrive once their page has closed: they go to the end of
/// the field's unsent text, for when the page opens again. A page that already
/// settled takes none.
VoiceWordsReceiver keepSpokenWords({required PendingPageCubit cubit}) => ({required field, required words}) {
  if (cubit.state is! PageEditing) return false;
  final draft = cubit.unsentDraft;
  final answer = draft.answers[field.id];
  final text = switch (field.kind) {
    VoiceFieldKind.answer => questionPageAnswerText(answer: answer),
    VoiceFieldKind.questionNote => answer?.note,
    VoiceFieldKind.note => draft.note,
    VoiceFieldKind.refineNote => cubit.refineNote,
    VoiceFieldKind.rejectNote => cubit.rejectNote,
  };
  setQuestionPageText(
    cubit: cubit,
    field: field,
    text: insertSpokenWords(
      value: TextEditingValue(text: text ?? ""),
      words: words,
      maxLength: null,
    ).text,
  );
  return true;
};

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
