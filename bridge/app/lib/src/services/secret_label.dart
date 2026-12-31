import "package:sesori_shared/sesori_shared.dart";

/// Why a secret's name or note was refused.
enum SecretLabelProblem() {
  emptyName,
  nameTooLong,

  /// The name holds control, bidi or zero-width characters, a tab or a
  /// newline, which could mislead the user who approves runs by it.
  hiddenCharactersInName,
  noteTooLong,
  hiddenCharactersInNote,

  /// Another secret of the profile has the name, and the user tells secrets
  /// apart by it when approving runs.
  nameTaken,
}

class const SecretLabelRefusedException({required final SecretLabelProblem problem}) implements Exception;

/// The most characters of a note an agent writes: one short sentence. The user
/// may write up to [UpdateSecretRequest.maxNoteLength].
const int maxAgentSecretNoteLength = 200;

/// Controls but tab and newline, bidi controls and zero-width characters.
final RegExp _hiddenCharacters = RegExp(
  "[\u0000-\u0008\u000B-\u001F\u007F-\u009F\u200B-\u200F\u202A-\u202E\u2060-\u2064\u2066-\u2069\uFEFF]",
);

/// Whether [text] holds a character that could hide part of it from the user
/// reading it on an approval card.
bool hasHiddenCharacters({required String text}) => _hiddenCharacters.hasMatch(text);

/// What is wrong with a secret's [name] or [note] of at most [maxNoteLength]
/// characters, each null when it isn't given; null when both are fine.
SecretLabelProblem? secretLabelProblem({required String? name, required String? note, required int maxNoteLength}) {
  if (name != null) {
    if (name.trim().isEmpty) return SecretLabelProblem.emptyName;
    if (name.length > UpdateSecretRequest.maxTitleLength) return SecretLabelProblem.nameTooLong;
    if (UpdateSecretRequest.hiddenCharacters.hasMatch(name) || name.contains(RegExp("[\t\n]"))) {
      return SecretLabelProblem.hiddenCharactersInName;
    }
  }
  if (note == null) return null;
  if (note.length > maxNoteLength) return SecretLabelProblem.noteTooLong;
  if (UpdateSecretRequest.hiddenCharacters.hasMatch(note)) return SecretLabelProblem.hiddenCharactersInNote;
  return null;
}
