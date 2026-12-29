/// The texts of a question page that can be spoken.
enum VoiceFieldKind() {
  /// The answer to the question [VoiceFieldId.id].
  answer,

  /// The note under the question [VoiceFieldId.id].
  questionNote,

  /// The text about all of [VoiceFieldId.surface], as "Anything else?" is.
  note,
  refineNote,
  rejectNote,
}

/// A text the user can speak into. [surface] names what it is sent with, such
/// as a question page's id, and [id] the field among those of its [kind].
typedef VoiceFieldId = ({String surface, VoiceFieldKind kind, String id});
