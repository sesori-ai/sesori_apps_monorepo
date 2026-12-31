import "../../foundation/models/voice/voice_input_state.dart";
import "voice_field_id.dart";

/// Why nothing takes some spoken words any more.
enum HomelessReason() {
  /// The page or To-do is no longer open.
  closed,

  /// The page is open, but no longer as the user saw it when they spoke.
  pageChanged,

  /// The To-do is open, but no longer as the user saw it when they spoke.
  todoChanged,

  /// The app has switched to another computer since.
  elsewhere,
}

/// Spoken [words] whose field is gone.
typedef HomelessWords = ({String words, HomelessReason reason});

/// The dictations of the app's text fields, each from its start until its words
/// are in or it is dropped.
class const VoiceFieldsState({
  required final Map<VoiceFieldId, VoiceInputState> dictations,

  /// Words whose field is gone, oldest first, until the user copies or closes them.
  required final List<HomelessWords> homelessWords,
}) {
  VoiceInputState of({required VoiceFieldId field}) => dictations[field] ?? const VoiceInputState.idle();
}
