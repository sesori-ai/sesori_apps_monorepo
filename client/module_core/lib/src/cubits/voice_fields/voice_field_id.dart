import "voice_round.dart";

/// The texts of a question page that can be spoken.
enum VoiceFieldKind() {
  /// The answer to a question.
  answer,

  /// The note under a question.
  questionNote,

  /// The text about all of a page, as "Anything else?" is.
  note,
  refineNote,
  rejectNote,
}

/// What some spoken texts are sent with, such as a question page: one opening of
/// [item], in one round. Its words go nowhere else, except to a later opening of
/// the same round.
final class VoiceSurface({
  /// The id of the page or To-do, which another opening of it shares.
  required final String item,

  /// Puts words spoken for a field in, also once its screen has closed, or says
  /// that nothing here takes them.
  required final bool Function({required VoiceFieldId field, required String words}) _take,

  /// What it shows now, or null once its round is over.
  required final VoiceRound? Function() _round,
}) {
  bool _isOpen = true;

  /// What it shows now, or null once it takes no words.
  VoiceRound? get round => _isOpen ? _round() : null;

  /// What [item] shows now, also once this opening takes no words, or null when
  /// it is no longer open.
  VoiceRound? get itemRound => _round();

  /// From here on it takes no words.
  void close() => _isOpen = false;

  bool take({required VoiceFieldId field, required String words}) => _isOpen && _take(field: field, words: words);
}

/// Puts words spoken for the text [id] of its [kind] in at the cursor of its box
/// on screen and says what the box holds then, or null where no box shows it.
typedef SpokenWordsInserter = String? Function({
  required VoiceFieldKind kind,
  required String id,
  required String words,
});

/// [text] with spoken [words] at its end, for a text no box shows.
String appendSpokenWords({required String? text, required String words}) {
  if (text == null || text.isEmpty) return words;
  return RegExp(r"\s$").hasMatch(text) ? "$text$words" : "$text $words";
}

/// A text the user can speak into: [id] names it among those of its [kind].
typedef VoiceFieldId = ({VoiceSurface surface, VoiceFieldKind kind, String id});
