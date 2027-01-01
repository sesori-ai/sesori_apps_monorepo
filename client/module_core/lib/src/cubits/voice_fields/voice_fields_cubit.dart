import "dart:async";

import "package:bloc/bloc.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../foundation/models/voice/voice_input_state.dart";
import "../../services/voice_dictation.dart";
import "../../services/voice_transcription_service.dart";
import "voice_field_id.dart";
import "voice_fields_state.dart";
import "voice_round.dart";

/// Keeps the dictations of the app's text fields above the screens that show
/// them, so closing one finishes the recording and keeps its words.
class VoiceFieldsCubit({
  required final VoiceTranscriptionService _service,
  required final ConnectionService _connectionService,
  required AuthSession authSession,
}) extends Cubit<VoiceFieldsState> {
  final Map<VoiceFieldId, VoiceDictation> _dictations = {};
  final List<HomelessWords> _homelessWords = [];

  /// What the user saw as each dictation started. The item can change since.
  final Expando<VoiceRound> _rounds = Expando();

  /// The computer each opening was spoken into on.
  final Expando<String> _computers = Expando();

  /// Waits for the next field that is spoken into.
  VoiceDictation? _idle;
  late final StreamSubscription<void> _accountEnds;

  this : super(const VoiceFieldsState(dictations: {}, homelessWords: [])) {
    // What the user said goes with their account, and nothing records or is
    // written out behind the sign-in screen, whoever ended the session.
    _accountEnds = MergeStream<void>([
      authSession.accountEnded,
      authSession.authStateStream.where((state) => state is AuthUnauthenticated),
    ]).listen((_) => _dropAll());
  }

  /// Gets a recorder ready, for when the user speaks into a field on screen.
  void prepare() => _idle ??= VoiceDictation.create(service: _service);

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
    if (_dictations[field] case final dictation?) {
      // Still starting, it has no words to keep.
      unawaited(
        dictation.state is VoiceInputStarting ? dictation.cancel() : dictation.stopAndTranscribe(limitReached: false),
      );
    }
  }

  VoiceDictation _begin({required VoiceFieldId field}) {
    _computers[field.surface] = _connectionService.currentStatus.targetBridgeId;
    final dictation = _idle ?? VoiceDictation.create(service: _service);
    _idle = null;
    _rounds[dictation] = field.surface.round;
    _dictations[field] = dictation;
    dictation.states.listen((state) {
      final field = _dictations.entries.where((entry) => entry.value == dictation).firstOrNull?.key;
      // Dropped, and still closing.
      if (isClosed || field == null) return;
      if (state is VoiceInputIdle) {
        _dictations.remove(field);
        unawaited(dictation.close());
      }
      _emitAll();
    });
    return dictation;
  }

  /// [surface] opened. An earlier opening of the same item takes no more words:
  /// it would write into a draft that this one has already read. What was said
  /// there goes on in the same field here, if this one shows what the user saw
  /// as they started to speak.
  void open({required VoiceSurface surface}) {
    final earlier = _dictations.entries
        .where((entry) => entry.key.surface != surface && entry.key.surface.item == surface.item)
        .toList();
    if (earlier.isEmpty) return;
    for (final MapEntry(key: field, value: dictation) in earlier) {
      if (!_hasRecorded(state: dictation.state) || field.surface.round == null) continue;
      final round = _rounds[dictation];
      if (round == null || round != surface.round) continue;
      _dictations.remove(field);
      _dictations[(surface: surface, kind: field.kind, id: field.id)] = dictation;
      _computers[surface] = _computers[field.surface];
    }
    for (final MapEntry(key: field) in earlier) {
      field.surface.close();
    }
    _emitAll();
  }

  /// Whether the recording is over, so its field on screen no longer runs it.
  static bool _hasRecorded({required VoiceInputState state}) => switch (state) {
    VoiceInputTranscribing() ||
    VoiceInputLiveFinishing() ||
    VoiceInputRetrying() ||
    VoiceInputRetryPending() ||
    VoiceInputCompleted() => true,
    VoiceInputIdle() ||
    VoiceInputStarting() ||
    VoiceInputRecording() ||
    VoiceInputLiveRecording() ||
    VoiceInputCancelling() ||
    VoiceInputRetryCancelling() ||
    VoiceInputDiscarding() ||
    VoiceInputStartFailed() ||
    VoiceInputTranscriptionFailed() => false,
  };

  /// Completes once nothing said for [surface] is still on its way or saved.
  Future<void> wordsIn({required VoiceSurface surface}) async {
    bool isDone(VoiceFieldsState state) => state.dictations.keys.every((field) => field.surface != surface);
    if (!isDone(state)) await stream.firstWhere(isDone, orElse: () => state);
  }

  /// Puts [words] into [field], or keeps them for the user to copy once it is gone.
  void deliver({required VoiceFieldId field, required String words}) {
    if (field.surface.take(field: field, words: words)) return;
    final spokenOn = _computers[field.surface];
    final selected = _connectionService.currentStatus.targetBridgeId;
    final isElsewhere = spokenOn != null && selected != null && selected != spokenOn;
    _homelessWords.add((
      words: words,
      reason: isElsewhere
          ? HomelessReason.elsewhere
          : switch (field.surface.itemRound) {
              null => HomelessReason.closed,
              VoicePageRound() => HomelessReason.pageChanged,
              VoiceTodoRound() => HomelessReason.todoChanged,
            },
    ));
    _emitAll();
  }

  /// The user copied or closed [words].
  void dropHomelessWords({required HomelessWords words}) {
    _homelessWords.remove(words);
    _emitAll();
  }

  /// Ends every dictation without its words, and forgets those kept.
  void _dropAll() {
    final dropped = _dictations.values.toList();
    _dictations.clear();
    _homelessWords.clear();
    for (final dictation in dropped) {
      unawaited(dictation.close());
    }
    _emitAll();
  }

  void _emitAll() => emit(
    VoiceFieldsState(
      dictations: {for (final MapEntry(key: field, value: dictation) in _dictations.entries) field: dictation.state},
      homelessWords: [..._homelessWords],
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
