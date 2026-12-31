import "package:sesori_shared/sesori_shared.dart";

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

/// What the user speaks about: openings of an item with an equal one show the
/// same round of it. Only a question page has more than one: [page] and what
/// came back with it.
typedef VoiceRound = ({PendingPage? page, String? whatChanged, int partsSent});

/// What some spoken texts are sent with, such as a question page: one opening of
/// [item], in one round. Its words go nowhere else, except to a later opening of
/// the same round.
final class VoiceSurface({
  /// The id of the page or To-do, which another opening of it shares.
  required final String item,

  /// Puts words spoken for a field in, also once its screen has closed, or says
  /// that nothing here takes them.
  required final bool Function({required VoiceFieldId field, required String words}) _take,

  /// The round as it is now, or null once it is over.
  required final VoiceRound? Function() _round,
}) {
  bool _isOpen = true;

  /// Whether words said here belong in [next], a later opening, as well.
  bool continuesIn({required VoiceSurface next}) {
    if (!_isOpen || next.item != item) return false;
    final round = _round();
    return round != null && round == next._round();
  }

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
