import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../../foundation/account_ended.dart";
import "../../foundation/models/voice/voice_field_id.dart";
import "../../foundation/models/voice/voice_input_state.dart";
import "../../services/voice_dictation.dart";
import "../../services/voice_transcription_service.dart";
import "voice_fields_state.dart";

/// Keeps the dictations of the app's text fields above the screens that show
/// them, so closing one finishes the recording and keeps its words.
class VoiceFieldsCubit({
  required final VoiceTranscriptionService _service,
  required AuthSession authSession,
}) extends Cubit<VoiceFieldsState> {
  final Map<VoiceFieldId, VoiceDictation> _dictations = {};

  /// Waits for the next field that is spoken into.
  VoiceDictation? _idle;
  late final StreamSubscription<void> _accountEnds;

  this : super(const VoiceFieldsState(dictations: {})) {
    // What the user said goes with their account.
    _accountEnds = authSession.accountEnded.listen((_) => _dropAll());
  }

  /// Gets a recorder ready, for when the user speaks into a field on screen.
  void prepare() => _idle ??= _createDictation();

  VoiceDictation _createDictation() =>
      VoiceDictation(service: _service, session: _service.createSession(allowLive: true));

  Stream<double> amplitudeStream({required VoiceFieldId field}) =>
      _dictations[field]?.amplitudeStream ?? const Stream.empty();

  bool isWaiting({required VoiceFieldId field}) => _dictations[field]?.isWaiting ?? false;

  /// Gives [field] its own dictation, unless it has one, and records into it.
  Future<void> startRecording({required VoiceFieldId field}) async {
    final dictation = _dictations[field] ?? _begin(field: field);
    await dictation.startRecording();
    // Not before: this recording would wait for the next recorder to warm up.
    if (!isClosed) prepare();
  }

  Future<void> stopAndTranscribe({required VoiceFieldId field, required bool limitReached}) async =>
      await _dictations[field]?.stopAndTranscribe(limitReached: limitReached);

  Future<void> cancel({required VoiceFieldId field}) async => await _dictations[field]?.cancel();

  Future<void> retry({required VoiceFieldId field}) async => await _dictations[field]?.retry();

  Future<void> discard({required VoiceFieldId field}) async => await _dictations[field]?.discard();

  void acknowledgeOutcome({required VoiceFieldId field}) => _dictations[field]?.acknowledgeOutcome();

  /// Has what was said so far for [field] written out.
  void finish({required VoiceFieldId field}) {
    if (_dictations[field] case final dictation?) _finish(dictation: dictation);
  }

  void finishAll() {
    for (final dictation in _dictations.values.toList()) {
      _finish(dictation: dictation);
    }
  }

  static void _finish({required VoiceDictation dictation}) => unawaited(
    // Still starting, it has no words to keep.
    dictation.state is VoiceInputStarting ? dictation.cancel() : dictation.stopAndTranscribe(limitReached: false),
  );

  VoiceDictation _begin({required VoiceFieldId field}) {
    final dictation = _idle ?? _createDictation();
    _idle = null;
    _dictations[field] = dictation;
    dictation.states.listen((state) {
      // Dropped, and still closing.
      if (isClosed || _dictations[field] != dictation) return;
      if (state is VoiceInputIdle) {
        _dictations.remove(field);
        unawaited(dictation.close());
      }
      _emitDictations();
    });
    return dictation;
  }

  /// Ends every dictation without its words.
  void _dropAll() {
    final dropped = _dictations.values.toList();
    _dictations.clear();
    for (final dictation in dropped) {
      unawaited(dictation.close());
    }
    _emitDictations();
  }

  void _emitDictations() => emit(
    VoiceFieldsState(
      dictations: {for (final MapEntry(key: field, value: dictation) in _dictations.entries) field: dictation.state},
    ),
  );

  @override
  Future<void> close() async {
    await _accountEnds.cancel();
    final open = [..._dictations.values, ?_idle];
    _dictations.clear();
    await [for (final dictation in open) dictation.close()].wait;
    return await super.close();
  }
}
