import "../../foundation/models/voice/voice_input_state.dart";
import "voice_field_id.dart";

/// Spoken [words] whose field is gone; [isElsewhere] when the app has switched
/// to another computer since the user said them.
typedef HomelessWords = ({String words, bool isElsewhere});

/// The dictations of the app's text fields, each from its start until its words
/// are in or it is dropped.
class const VoiceFieldsState({
  required final Map<VoiceFieldId, VoiceInputState> dictations,

  /// Words whose field is gone, oldest first, until the user copies or closes them.
  required final List<HomelessWords> homelessWords,
}) {
  VoiceInputState of({required VoiceFieldId field}) => dictations[field] ?? const VoiceInputState.idle();
}
