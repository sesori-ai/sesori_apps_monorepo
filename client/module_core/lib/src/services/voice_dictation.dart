import "dart:async";

import "package:injectable/injectable.dart";

import "../foundation/models/voice/advanced_model.dart";
import "../foundation/models/voice/voice_dictation_outcome.dart";
import "../foundation/models/voice/voice_input_state.dart";
import "../foundation/models/voice/voice_live.dart";
import "../foundation/models/voice/voice_transcription_error.dart";
import "../logging/logging.dart";
import "voice_transcription_service.dart";

/// Takes one text's dictation through its states, one recording after another.
@injectable
class VoiceDictation({
  required final VoiceTranscriptionService _service,
  required final VoiceTranscriptionSession _session,
}) {
  /// A new one, which whoever asked for it closes.
  @factoryMethod
  new create({required VoiceTranscriptionService service}) : this(service: service, session: service.createSession());

  late final StreamSubscription<void> _maxDurationSubscription;
  late final StreamSubscription<VoiceLiveEvent> _liveEventSubscription;

  /// Synchronous, so a cubit that follows it is never behind.
  final StreamController<VoiceInputState> _states = StreamController<VoiceInputState>.broadcast(sync: true);
  VoiceInputState _state = const VoiceInputState.idle();

  this {
    _maxDurationSubscription = _service.maxDurationReachedStream(session: _session).listen((_) {
      unawaited(stopAndTranscribe(limitReached: true));
    });
    _liveEventSubscription = _service.liveEventStream(session: _session).listen(_onLiveEvent);
    unawaited(_service.prewarm(session: _session));
  }

  VoiceInputState get state => _state;

  /// Each state it enters from now on.
  Stream<VoiceInputState> get states => _states.stream;

  Stream<double> get amplitudeStream => _service.amplitudeStream(session: _session);

  bool get isWaiting => _service.isWaiting(session: _session);

  AdvancedModelUse? get advancedModelUse => _service.advancedModelUse(session: _session);

  Future<void> startRecording() async {
    if (state is! VoiceInputIdle) return;
    _emit(next: const VoiceInputState.starting());

    try {
      await _service.start(session: _session);
      if (_states.isClosed || state is! VoiceInputStarting) return;
      _emit(
        next: _service.isLive(session: _session)
            ? const VoiceInputState.liveRecording(words: LiveWords.none)
            : const VoiceInputState.recording(),
      );
    } on TranscriptionCancelledError {
      // Whoever cancelled it set the state, which can be a newer start's by now.
    } on VoiceTranscriptionError catch (error, stackTrace) {
      if (error is! MicrophonePermissionDeniedError) {
        loge("Failed to start recording", error, stackTrace);
      }
      if (_states.isClosed || state is! VoiceInputStarting) return;
      _emit(next: VoiceInputState.startFailed(error: error));
    } catch (error, stackTrace) {
      loge("Failed to start recording", error, stackTrace);
      if (_states.isClosed || state is! VoiceInputStarting) return;
      _emit(
        next: VoiceInputState.startFailed(error: VoiceTranscriptionError.recordingFailed(innerError: error)),
      );
    }
  }

  Future<void> stopAndTranscribe({required bool limitReached}) async {
    final current = state;
    if (current is VoiceInputRecording) {
      _emit(next: VoiceInputState.transcribing(limitReached: limitReached));
    } else if (current case VoiceInputLiveRecording(:final words)) {
      _emit(next: VoiceInputState.liveFinishing(words: words));
    } else {
      return;
    }

    try {
      final result = await _service.stopAndTranscribe(session: _session);
      if (_states.isClosed || !_isFinishing) return;
      _emit(
        next: VoiceInputState.completed(
          transcript: result.transcript,
          outcome: limitReached && result.outcome == VoiceDictationOutcome.finished
              ? VoiceDictationOutcome.limitReached
              : result.outcome,
          mode: result.mode,
        ),
      );
    } on TranscriptionCancelledError {
      if (_states.isClosed || !_isFinishing) return;
      _emit(next: const VoiceInputState.idle());
    } on VoiceTranscriptionError catch (error, stackTrace) {
      _logTranscriptionFailure(error: error, stackTrace: stackTrace);
      if (_states.isClosed || !_isFinishing) return;
      // Live keeps no recording, so there is nothing to retry (D20).
      if (state is VoiceInputLiveFinishing) {
        _emit(next: VoiceInputState.transcriptionFailed(error: error));
      } else {
        _emitTranscriptionFailure(error: error);
      }
    } catch (error, stackTrace) {
      loge("Transcription failed", error, stackTrace);
      if (_states.isClosed || !_isFinishing) return;
      _emit(
        next: VoiceInputState.transcriptionFailed(
          error: VoiceTranscriptionError.recordingFailed(innerError: error),
        ),
      );
    }
  }

  Future<void> retry() async {
    final pending = state;
    if (pending is! VoiceInputRetryPending) return;

    _emit(next: VoiceInputState.retrying(previousError: pending.error));
    try {
      final transcript = await _service.retry(session: _session);
      if (_states.isClosed || state is! VoiceInputRetrying) return;
      _emit(
        next: VoiceInputState.completed(
          transcript: transcript,
          outcome: VoiceDictationOutcome.finished,
          mode: VoiceDictationMode.afterRecording,
        ),
      );
    } on TranscriptionCancelledError {
      if (_states.isClosed || state is! VoiceInputRetrying) return;
      _emit(next: VoiceInputState.retryPending(error: pending.error));
    } on VoiceTranscriptionError catch (error, stackTrace) {
      _logTranscriptionFailure(error: error, stackTrace: stackTrace);
      if (_states.isClosed || state is! VoiceInputRetrying) return;
      _emitTranscriptionFailure(error: error);
    } catch (error, stackTrace) {
      loge("Transcription retry failed", error, stackTrace);
      if (_states.isClosed || state is! VoiceInputRetrying) return;
      _emit(
        next: VoiceInputState.transcriptionFailed(
          error: VoiceTranscriptionError.recordingFailed(innerError: error),
        ),
      );
    }
  }

  Future<void> cancel() async {
    final current = state;
    if (current is VoiceInputIdle ||
        current is VoiceInputRetryPending ||
        current is VoiceInputCancelling ||
        current is VoiceInputRetryCancelling ||
        current is VoiceInputDiscarding) {
      return;
    }

    final retryError = switch (current) {
      VoiceInputRetrying(:final previousError) => previousError,
      VoiceInputStarting() ||
      VoiceInputRecording() ||
      VoiceInputLiveRecording() ||
      VoiceInputTranscribing() ||
      VoiceInputLiveFinishing() ||
      VoiceInputCompleted() ||
      VoiceInputStartFailed() ||
      VoiceInputTranscriptionFailed() => null,
      VoiceInputIdle() ||
      VoiceInputRetryPending() ||
      VoiceInputRetryCancelling() ||
      VoiceInputDiscarding() ||
      VoiceInputCancelling() => null,
    };
    _emit(
      next: retryError == null
          ? const VoiceInputState.cancelling()
          : VoiceInputState.retryCancelling(previousError: retryError),
    );
    try {
      await _service.cancel(session: _session);
    } catch (error, stackTrace) {
      loge("Failed to cancel the voice interaction", error, stackTrace);
    }
    if (_states.isClosed) return;
    if (state is VoiceInputCancelling) {
      _emit(next: const VoiceInputState.idle());
    } else if (state is VoiceInputRetryCancelling && retryError != null) {
      _emit(next: VoiceInputState.retryPending(error: retryError));
    }
  }

  Future<void> discard() async {
    if (state is VoiceInputRetrying) await cancel();
    if (state is! VoiceInputRetryPending) return;

    _emit(next: const VoiceInputState.discarding());
    try {
      await _service.discard(session: _session);
    } catch (error, stackTrace) {
      loge("Failed to discard the saved voice recording", error, stackTrace);
    }
    if (!_states.isClosed && state is VoiceInputDiscarding) _emit(next: const VoiceInputState.idle());
  }

  void acknowledgeOutcome() {
    if (state is VoiceInputCompleted || state is VoiceInputStartFailed || state is VoiceInputTranscriptionFailed) {
      _emit(next: const VoiceInputState.idle());
    }
  }

  bool get _isFinishing => state is VoiceInputTranscribing || state is VoiceInputLiveFinishing;

  // ignore: no_slop_linter/prefer_required_named_parameters, stream callback signature is positional
  void _onLiveEvent(VoiceLiveEvent event) {
    final current = state;
    switch (event) {
      case VoiceLiveWordsChanged(:final words):
        if (current is VoiceInputLiveRecording) {
          _emit(next: VoiceInputState.liveRecording(words: words));
        } else if (current is VoiceInputLiveFinishing) {
          _emit(next: VoiceInputState.liveFinishing(words: words));
        }
      case VoiceLiveFellBack():
        if (current is VoiceInputLiveRecording) {
          _emit(next: const VoiceInputState.recording());
        } else if (current is VoiceInputLiveFinishing) {
          _emit(next: const VoiceInputState.transcribing(limitReached: false));
        }
      // With the words hidden, a dictation on the device reads as a plain recording.
      case VoiceLiveEnded(:final transcript, :final outcome, :final mode):
        if (current is VoiceInputLiveRecording || current is VoiceInputRecording) {
          _emit(
            next: VoiceInputState.completed(transcript: transcript, outcome: outcome, mode: mode),
          );
        }
      case VoiceLiveFailed(:final error):
        if (current is VoiceInputLiveRecording ||
            current is VoiceInputLiveFinishing ||
            current is VoiceInputRecording) {
          _logTranscriptionFailure(error: error, stackTrace: StackTrace.current);
          _emit(next: VoiceInputState.transcriptionFailed(error: error));
        }
      case VoiceTakenOver():
        // Still starting, it has no words to keep.
        unawaited(current is VoiceInputStarting ? cancel() : stopAndTranscribe(limitReached: false));
    }
  }

  void _emitTranscriptionFailure({required VoiceTranscriptionError error}) {
    if (error is NetworkVoiceError || error is RetryableServerVoiceError) {
      _emit(next: VoiceInputState.retryPending(error: error));
    } else {
      _emit(next: VoiceInputState.transcriptionFailed(error: error));
    }
  }

  static void _logTranscriptionFailure({
    required VoiceTranscriptionError error,
    required StackTrace stackTrace,
  }) {
    if (error is! NotAuthenticatedVoiceError && error is! NetworkVoiceError) {
      loge("Transcription failed", error, stackTrace);
    }
  }

  void _emit({required VoiceInputState next}) {
    if (next == _state) return;
    _state = next;
    _states.add(next);
  }

  Future<void> close() async {
    _service.invalidate(session: _session);
    await _maxDurationSubscription.cancel();
    await _liveEventSubscription.cancel();
    await _service.close(session: _session);
    await _states.close();
  }
}
