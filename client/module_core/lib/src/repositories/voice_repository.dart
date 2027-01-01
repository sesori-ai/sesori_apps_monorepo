import "dart:async";
import "dart:typed_data";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../api/on_device_speech_api.dart";
import "../capabilities/voice/realtime_voice_client.dart";
import "../capabilities/voice/realtime_voice_protocol.dart";
import "../capabilities/voice/voice_api.dart";
import "../foundation/models/voice/advanced_model.dart";
import "../foundation/models/voice/voice_dictation_outcome.dart";
import "../foundation/models/voice/voice_live.dart";
import "../foundation/models/voice/voice_realtime.dart";
import "../foundation/models/voice/voice_transcription_error.dart";
import "../foundation/platform/on_device_speech_source.dart";
import "../logging/logging.dart";

/// How long the device's engine gets to start before a dictation goes to the server.
const Duration _onDeviceStartTimeout = Duration(seconds: 5);

/// How long the device's recognizer may stay silent once it has the last audio. It
/// works locally, so this only ever fires for an engine that stopped answering.
const Duration _recognizerFinishTimeout = Duration(seconds: 15);

/// The same for the advanced model, shorter because the recognizer then takes over.
const Duration _advancedModelFinishTimeout = Duration(seconds: 5);

@lazySingleton
class VoiceRepository({
  required final VoiceApi _api,
  required final RealtimeVoiceClient _realtimeClient,
  required final OnDeviceSpeechApi _onDeviceSpeechApi,
}) {
  Future<VoiceTranscriptionOutcome> transcribe({
    required String audioFilePath,
    required String mimeType,
  }) async {
    final response = await _api.transcribe(
      audioFilePath: audioFilePath,
      mimeType: mimeType,
    );
    return switch (response) {
      VoiceTranscriptionApiSuccess(:final transcript) => VoiceTranscriptionOutcome.success(
        transcript: transcript,
      ),
      VoiceTranscriptionApiFailure(:final error, :final retryable) => _mapError(
        error: error,
        retryable: retryable,
      ),
    };
  }

  /// Opens a live dictation socket. Returns once the upgrade succeeded; audio may
  /// follow only after [VoiceRealtimeReady].
  ///
  /// Throws a [VoiceTranscriptionError] holding the original as its `innerError`.
  /// A disabled server rejects the upgrade with 404, so it is a [ServerVoiceError].
  Future<VoiceRealtimeConnection> openRealtime({
    required VoiceRealtimeSampleRate sampleRate,
  }) async {
    try {
      final session = await _realtimeClient.open(sampleRate: sampleRate);
      return _ServerVoiceConnection(session: session);
    } on RealtimeVoiceException catch (error, stackTrace) {
      Error.throwWithStackTrace(_mapRealtimeException(exception: error), stackTrace);
    }
  }

  /// Whether this device can transcribe right now. Never throws: any doubt means
  /// the dictation stays on the server.
  Future<bool> prepareOnDevice() async {
    try {
      return await _onDeviceSpeechApi.prepare();
    } catch (error, stackTrace) {
      logw("Could not check on-device speech; staying on the server", error, stackTrace);
      return false;
    }
  }

  /// Never throws: a model that can't be prepared leaves dictation on the recognizer.
  Future<void> prepareAdvancedModel() async {
    try {
      await _onDeviceSpeechApi.prepareAdvancedModel();
    } catch (error, stackTrace) {
      logw("Could not prepare the advanced speech model", error, stackTrace);
    }
  }

  /// Opens a dictation on the device's own engine. It is ready as soon as this
  /// returns. With [useAdvancedModel] the recognizer still takes over whenever the
  /// model can't start or stops, and [onAdvancedModelUse] hears each time which of the
  /// two wrote the words on screen. Throws a [VoiceTranscriptionError] holding the original as
  /// its `innerError`.
  Future<VoiceRealtimeConnection> openOnDevice({
    required bool useAdvancedModel,
    required void Function({required AdvancedModelUse use})? onAdvancedModelUse,
    required VoiceRealtimeSampleRate sampleRate,
    required List<String> preferredWords,
  }) async {
    Future<VoiceRealtimeConnection> openRecognizer() => _openEngine(
      engine: OnDeviceSpeechEngine.recognizer,
      finishTimeout: _recognizerFinishTimeout,
      sampleRate: sampleRate,
      preferredWords: preferredWords,
    );

    if (!useAdvancedModel) return await openRecognizer();
    try {
      final model = await _openEngine(
        engine: OnDeviceSpeechEngine.advancedModel,
        finishTimeout: _advancedModelFinishTimeout,
        sampleRate: sampleRate,
        preferredWords: preferredWords,
      );
      onAdvancedModelUse?.call(use: AdvancedModelUse.used);
      return _AdvancedModelVoiceConnection(
        model: model,
        openRecognizer: openRecognizer,
        onRecognizerWords: () => onAdvancedModelUse?.call(use: AdvancedModelUse.failed),
      );
    } on VoiceTranscriptionError catch (error, stackTrace) {
      final cause = _causeOf(error: error);
      logw("The advanced speech model did not start; using the recognizer", cause, stackTrace);
      onAdvancedModelUse?.call(use: cause is AdvancedModelNotReady ? cause.use : AdvancedModelUse.failed);
      return await openRecognizer();
    }
  }

  Future<VoiceRealtimeConnection> _openEngine({
    required OnDeviceSpeechEngine engine,
    required Duration finishTimeout,
    required VoiceRealtimeSampleRate sampleRate,
    required List<String> preferredWords,
  }) async {
    final opening = _onDeviceSpeechApi.open(engine: engine, sampleRate: sampleRate, preferredWords: preferredWords);
    try {
      return _OnDeviceVoiceConnection(
        session: await opening.timeout(_onDeviceStartTimeout),
        finishTimeout: finishTimeout,
      );
    } catch (error, stackTrace) {
      // A late start would otherwise leave an engine running that nobody can stop.
      if (error is TimeoutException) unawaited(_cancelLateOnDeviceStart(opening: opening));
      Error.throwWithStackTrace(VoiceTranscriptionError.recordingFailed(innerError: error), stackTrace);
    }
  }

  Future<void> _cancelLateOnDeviceStart({required Future<OnDeviceSpeechSession> opening}) async {
    try {
      final session = await opening;
      await session.cancel();
    } catch (error, stackTrace) {
      logw("A late on-device speech start failed", error, stackTrace);
    }
  }

  VoiceTranscriptionOutcome _mapError({
    required ApiError error,
    required bool? retryable,
  }) => switch (error) {
    NotAuthenticatedError() => const VoiceTranscriptionOutcome.notAuthenticated(),
    NonSuccessCodeError(:final errorCode) when retryable ?? false => VoiceTranscriptionOutcome.retryableServerFailure(
      statusCode: errorCode,
    ),
    // COMPATIBILITY 2026-08-28 (v1.8.2): Older auth servers can omit retryability.
    // Retire when every supported auth server returns a boolean for every transcribe failure.
    NonSuccessCodeError(:final errorCode) => VoiceTranscriptionOutcome.terminalServerFailure(statusCode: errorCode),
    DartHttpClientError() => const VoiceTranscriptionOutcome.networkFailure(),
    GenericError() => const VoiceTranscriptionOutcome.unexpectedFailure(),
    JsonParsingError() || EmptyResponseError() => const VoiceTranscriptionOutcome.emptyTranscript(),
  };
}

/// A live dictation's engine, in domain terms. [events] closes after a terminal
/// event or [cancel].
abstract interface class VoiceRealtimeConnection() {
  Stream<VoiceRealtimeEvent> get events;

  /// Returns whether the frame went out; once the session has ended it doesn't.
  /// Call only after [VoiceRealtimeReady] and before [finish].
  bool sendAudio({required Uint8List frame});

  /// Call only after [VoiceRealtimeReady].
  void finish();

  Future<void> cancel();
}

final class _ServerVoiceConnection({required final RealtimeVoiceSession _session}) implements VoiceRealtimeConnection {
  @override
  Stream<VoiceRealtimeEvent> get events => _session.events.map(_mapRealtimeEvent);

  /// Throws [StateError] before [VoiceRealtimeReady] or after [finish], and
  /// [ArgumentError] for a frame the protocol does not allow.
  @override
  bool sendAudio({required Uint8List frame}) => _session.sendAudio(frame: frame);

  /// Throws [StateError] before [VoiceRealtimeReady].
  @override
  void finish() => _session.finish();

  @override
  Future<void> cancel() => _session.cancel();
}

/// A dictation on the device's engine. It owns the engine's session, and [events]
/// always ends with exactly one terminal event unless [cancel] came first.
final class _OnDeviceVoiceConnection({
  required final OnDeviceSpeechSession _session,
  required final Duration _finishTimeout,
}) implements VoiceRealtimeConnection {
  static final RegExp _startsWithUnspacedScript = RegExp(
    r"^[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]",
    unicode: true,
  );
  static final RegExp _startsWithPunctuation = RegExp(r"^[,.;:!?…](\s|$)");

  final StreamController<VoiceRealtimeEvent> _events = StreamController<VoiceRealtimeEvent>();
  late final StreamSubscription<OnDeviceSpeechEvent> _subscription;
  Timer? _finishTimer;
  bool _hasConfirmedWords = false;
  bool _ended = false;

  this {
    _events.add(const VoiceRealtimeReady());
    _subscription = _session.events.listen(
      _onEvent,
      onError: (Object error, StackTrace stackTrace) => _fail(cause: error),
      onDone: () => _fail(cause: StateError("On-device speech closed without an ending")),
    );
  }

  @override
  Stream<VoiceRealtimeEvent> get events => _events.stream;

  @override
  bool sendAudio({required Uint8List frame}) {
    if (_ended) return false;
    _session.sendAudio(frame: frame);
    return true;
  }

  @override
  void finish() {
    if (_ended) return;
    _session.finish();
    _restartFinishTimer();
  }

  void _restartFinishTimer() {
    _finishTimer?.cancel();
    _finishTimer = Timer(_finishTimeout, () {
      _fail(cause: TimeoutException("On-device speech did not finish", _finishTimeout));
    });
  }

  @override
  Future<void> cancel() async {
    if (_ended) return;
    await _endWith(event: null);
    await _session.cancel();
  }

  // ignore: no_slop_linter/prefer_required_named_parameters, stream callback signature is positional
  void _onEvent(OnDeviceSpeechEvent event) {
    if (_ended) return;
    switch (event) {
      case OnDeviceSpeechWords(:final confirmedDelta, :final provisional):
        // An engine that still delivers words is working, however much audio it has left.
        if (_finishTimer != null) _restartFinishTimer();
        final spacedDelta = _spaced(words: confirmedDelta);
        if (spacedDelta.isNotEmpty) _hasConfirmedWords = true;
        _events.add(
          VoiceRealtimeWords(
            confirmedDelta: spacedDelta,
            provisional: _spaced(words: provisional),
          ),
        );
      case OnDeviceSpeechCompleted():
        unawaited(
          _endWith(
            event: const VoiceRealtimeCompleted(outcome: VoiceDictationOutcome.finished, dailySecondsRemaining: null),
          ),
        );
      case OnDeviceSpeechFailed(:final cause):
        _fail(cause: cause);
    }
  }

  /// The run joins words as they come, and engines report them bare. Chinese and
  /// Japanese don't put spaces between words, and punctuation follows its word.
  String _spaced({required String words}) {
    final trimmed = words.trim();
    final needsSpace =
        trimmed.isNotEmpty &&
        _hasConfirmedWords &&
        !_startsWithUnspacedScript.hasMatch(trimmed) &&
        !_startsWithPunctuation.hasMatch(trimmed);
    return needsSpace ? " $trimmed" : trimmed;
  }

  void _fail({required Object cause}) {
    if (_ended) return;
    unawaited(_session.cancel());
    unawaited(
      _endWith(
        event: VoiceRealtimeFailed(error: VoiceTranscriptionError.recordingFailed(innerError: cause)),
      ),
    );
  }

  Future<void> _endWith({required VoiceRealtimeEvent? event}) async {
    _ended = true;
    _finishTimer?.cancel();
    if (event != null) _events.add(event);
    // Closing waits for a listener, and a connection cancelled unused never has one.
    unawaited(_events.close());
    await _subscription.cancel();
  }
}

/// A dictation on the advanced model, which can stop at any time. The audio stays in
/// memory until the dictation ends, so the recognizer can then hear all of it again
/// and carry on. The longest dictation, 15 minutes, takes 29 MB.
///
/// Every word stays provisional until the end, because a replay writes them anew.
final class _AdvancedModelVoiceConnection({
  required VoiceRealtimeConnection model,
  required final Future<VoiceRealtimeConnection> Function() _openRecognizer,

  /// The recognizer's words took the place of the model's.
  required final void Function() _onRecognizerWords,
}) implements VoiceRealtimeConnection {
  final StreamController<VoiceRealtimeEvent> _events = StreamController<VoiceRealtimeEvent>();
  final List<Uint8List> _recording = [];

  /// Null while the recognizer opens.
  VoiceRealtimeConnection? _engine;
  LiveWords _words = LiveWords.none;
  String _shown = "";
  bool _replaying = false;
  bool _finishing = false;
  bool _ended = false;

  this {
    _engine = model;
    model.events.listen(_onEvent);
  }

  @override
  Stream<VoiceRealtimeEvent> get events => _events.stream;

  @override
  bool sendAudio({required Uint8List frame}) {
    if (_ended) return false;
    final engine = _engine;
    if (!_replaying || engine == null) _recording.add(frame);
    engine?.sendAudio(frame: frame);
    return true;
  }

  @override
  void finish() {
    _finishing = true;
    _engine?.finish();
  }

  @override
  Future<void> cancel() async {
    if (_ended) return;
    _end(event: null);
    await _engine?.cancel();
  }

  // ignore: no_slop_linter/prefer_required_named_parameters, stream callback signature is positional
  void _onEvent(VoiceRealtimeEvent event) {
    if (_ended) return;
    switch (event) {
      case VoiceRealtimeReady():
        if (!_replaying) _events.add(event);
      case VoiceRealtimeWords(:final confirmedDelta, :final provisional):
        _words = LiveWords(confirmed: _words.confirmed + confirmedDelta, provisional: provisional);
        _show();
      case VoiceRealtimeCompleted():
        _onCompleted(event: event);
      case VoiceRealtimeFailed(:final error):
        if (_replaying) {
          _end(event: event);
        } else {
          unawaited(_replay(cause: _causeOf(error: error)));
        }
    }
  }

  /// A replay starts over, so the words on screen stay until it has caught up.
  void _show() {
    final text = _words.text;
    if (_replaying) {
      if (text.length < _shown.length) return;
      if (text.trim().isNotEmpty) _onRecognizerWords();
    }
    _shown = text;
    _events.add(VoiceRealtimeWords(confirmedDelta: "", provisional: text));
  }

  /// An ending counts only once the engine has all the audio, with no fewer words than
  /// are on screen.
  void _onCompleted({required VoiceRealtimeCompleted event}) {
    final text = _words.text;
    if (_finishing && text.trim().isNotEmpty && text.length >= _shown.length) {
      _events.add(VoiceRealtimeWords(confirmedDelta: text, provisional: ""));
      _end(event: event);
      return;
    }
    final cause = StateError("On-device speech ended early or with too few words");
    if (!_replaying) {
      unawaited(_replay(cause: cause));
    } else if (_shown.trim().isEmpty) {
      _end(event: event);
    } else {
      // Lands the words on screen with the cut-off notice.
      _end(
        event: VoiceRealtimeFailed(error: VoiceTranscriptionError.recordingFailed(innerError: cause)),
      );
    }
  }

  Future<void> _replay({required Object cause}) async {
    _replaying = true;
    _engine = null;
    _words = LiveWords.none;
    logw("The advanced speech model stopped; replaying ${_recording.length} frames to the recognizer", cause);

    final VoiceRealtimeConnection recognizer;
    try {
      recognizer = await _openRecognizer();
    } on VoiceTranscriptionError catch (error) {
      if (!_ended) _end(event: VoiceRealtimeFailed(error: error));
      return;
    }
    if (_ended) {
      unawaited(recognizer.cancel());
      return;
    }
    _engine = recognizer;
    recognizer.events.listen(_onEvent);
    for (final frame in _recording) {
      recognizer.sendAudio(frame: frame);
    }
    _recording.clear();
    if (_finishing) recognizer.finish();
  }

  void _end({required VoiceRealtimeEvent? event}) {
    _ended = true;
    _recording.clear();
    if (event != null) _events.add(event);
    unawaited(_events.close());
  }
}

/// The engine's own reason, which the error's text leaves out.
// ignore: no_slop_linter/prefer_specific_type, causes can be any object
Object _causeOf({required VoiceTranscriptionError error}) => error is RecordingFailedError ? error.innerError : error;

VoiceRealtimeEvent _mapRealtimeEvent(RealtimeVoiceEvent event) => switch (event) {
  RealtimeVoiceReadyEvent() => const VoiceRealtimeReady(),
  RealtimeVoiceTranscriptEvent(:final confirmedDelta, :final provisional) => VoiceRealtimeWords(
    confirmedDelta: confirmedDelta,
    provisional: provisional,
  ),
  RealtimeVoiceCompleteEvent(:final reason, :final dailySecondsRemaining) => VoiceRealtimeCompleted(
    outcome: switch (reason) {
      RealtimeVoiceCompleteReason.finished => VoiceDictationOutcome.finished,
      RealtimeVoiceCompleteReason.sessionLimit ||
      RealtimeVoiceCompleteReason.quotaLimit => VoiceDictationOutcome.limitReached,
    },
    dailySecondsRemaining: dailySecondsRemaining,
  ),
  RealtimeVoiceErrorEvent(:final code) => VoiceRealtimeFailed(
    // The server closes with this code, so it stands in for an HTTP status.
    error: code.retryable
        ? VoiceTranscriptionError.retryableServerError(statusCode: code.closeCode, innerError: event)
        : VoiceTranscriptionError.serverError(statusCode: code.closeCode, innerError: event),
  ),
  RealtimeVoiceConnectionFailedEvent(:final exception) => VoiceRealtimeFailed(
    error: _mapRealtimeException(exception: exception),
  ),
};

VoiceTranscriptionError _mapRealtimeException({required RealtimeVoiceException exception}) => switch (exception) {
  RealtimeVoiceNotAuthenticatedException() ||
  RealtimeVoiceUpgradeRejectedException(statusCode: 401) => VoiceTranscriptionError.notAuthenticated(
    innerError: exception,
  ),
  RealtimeVoiceUpgradeRejectedException(:final statusCode) when statusCode == 429 || statusCode >= 500 =>
    VoiceTranscriptionError.retryableServerError(statusCode: statusCode, innerError: exception),
  RealtimeVoiceUpgradeRejectedException(:final statusCode) => VoiceTranscriptionError.serverError(
    statusCode: statusCode,
    innerError: exception,
  ),
  RealtimeVoiceConnectionException() => VoiceTranscriptionError.networkError(innerError: exception),
  RealtimeVoiceProtocolException() => VoiceTranscriptionError.serverError(
    statusCode: realtimeVoiceProtocolViolationCode,
    innerError: exception,
  ),
};

sealed class const VoiceTranscriptionOutcome() {
  const factory success({required String transcript}) = VoiceTranscriptionSuccess;

  const factory notAuthenticated() = VoiceTranscriptionNotAuthenticated;

  const factory retryableServerFailure({required int statusCode}) = VoiceTranscriptionRetryableServerFailure;

  const factory terminalServerFailure({required int statusCode}) = VoiceTranscriptionTerminalServerFailure;

  const factory networkFailure() = VoiceTranscriptionNetworkFailure;

  const factory unexpectedFailure() = VoiceTranscriptionUnexpectedFailure;

  const factory emptyTranscript() = VoiceTranscriptionEmptyTranscript;
}

final class const VoiceTranscriptionSuccess({required final String transcript}) extends VoiceTranscriptionOutcome;

final class const VoiceTranscriptionNotAuthenticated() extends VoiceTranscriptionOutcome;

final class const VoiceTranscriptionRetryableServerFailure({required final int statusCode})
    extends VoiceTranscriptionOutcome;

final class const VoiceTranscriptionTerminalServerFailure({required final int statusCode})
    extends VoiceTranscriptionOutcome;

final class const VoiceTranscriptionNetworkFailure() extends VoiceTranscriptionOutcome;

final class const VoiceTranscriptionUnexpectedFailure() extends VoiceTranscriptionOutcome;

final class const VoiceTranscriptionEmptyTranscript() extends VoiceTranscriptionOutcome;
