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
/// [item], in one round. Its words go nowhere else, so opening it again, or a
/// new round of it, needs a new one.
final class VoiceSurface({
  /// The id of the page or To-do, which another opening of it shares.
  required final String item,

  /// Puts words spoken for a field in, also once its screen has closed, or says
  /// that nothing here takes them.
  required final bool Function({required VoiceFieldId field, required String words}) _take,
}) {
  bool _isOpen = true;

  /// From here on it takes no words.
  void close() => _isOpen = false;

  bool take({required VoiceFieldId field, required String words}) => _isOpen && _take(field: field, words: words);
}

/// A text the user can speak into: [id] names it among those of its [kind].
typedef VoiceFieldId = ({VoiceSurface surface, VoiceFieldKind kind, String id});
