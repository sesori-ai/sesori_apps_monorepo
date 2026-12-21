import "dart:async";

import "package:bloc/bloc.dart";
import "package:meta/meta.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/voice/omnio_protocol.dart";
import "../../capabilities/voice/omnio_repository.dart";
import "../../capabilities/voice/omnio_session.dart";
import "../../logging/logging.dart";
import "../../platform/lifecycle_source.dart";
import "../../platform/omnio_transport.dart";
import "omnio_voice_state.dart";

/// What every tool call gets until the tools are built.
const String _toolNotAvailable = "This tool is not available yet.";

/// How long a stop waits for Omnio's `interaction_ended` before closing the
/// connection itself.
const Duration _defaultStopTimeout = Duration(seconds: 3);

/// How long an open connection waits for Omnio's `interaction_ready`.
const Duration _defaultReadyTimeout = Duration(seconds: 15);

/// How long the call survives `inactive`: enough for the microphone
/// permission prompt, not for an app left switched away from.
const Duration _defaultInactiveGrace = Duration(seconds: 30);

/// One voice conversation with Soniox Omnio about the Orchestrator chat
/// [_sessionId]: it reads the recent chat, has the auth server create the
/// interaction, joins it over WebRTC and shows what Omnio says.
class OmnioVoiceCubit({
  required final OmnioRepository _repository,
  required final LifecycleSource _lifecycleSource,
  required final String _sessionId,
  @visibleForTesting final Duration _stopTimeout = _defaultStopTimeout,
  @visibleForTesting final Duration _readyTimeout = _defaultReadyTimeout,
  @visibleForTesting final Duration _inactiveGrace = _defaultInactiveGrace,
}) extends Cubit<OmnioVoiceState> {
  /// Runs from the voice tap; every metric is measured on it.
  final Stopwatch _clock = Stopwatch();
  Duration? _primerFetch;
  Duration? _interactionCreated;
  Duration? _ready;

  /// The running connection attempt; cancelling it abandons the setup.
  OmnioConnectCancel? _attempt;
  OmnioSession? _session;
  StreamSubscription<OmnioServerMessage>? _messages;
  StreamSubscription<LifecycleState>? _lifecycle;
  Timer? _readyTimer;
  Timer? _inactiveTimer;
  Timer? _stopTimer;

  /// The previous session's release, which a new one waits for so the two
  /// never hold the audio session at once.
  Future<void> _releasing = Future<void>.value();

  /// The fatal error Omnio reported, which explains a connection that closes
  /// without `interaction_ended`.
  OmnioError? _error;

  /// The output the caption shows, and its text so far.
  int? _captionOutput;
  String _captionText = "";

  this : super(const OmnioVoiceIdle());

  /// Starts the session. The primer is best effort: without it Omnio still
  /// talks, just without the recent chat.
  Future<void> start() async {
    if (state is! OmnioVoiceIdle) return;
    _lifecycle = _lifecycleSource.lifecycleStateStream.listen(_onLifecycle);
    await _connect();
  }

  /// Starts a new session after one ended. It always creates a new
  /// interaction: Soniox's temporary key admits a single connection.
  Future<void> retry() async {
    if (state is! OmnioVoiceEnded) return;
    _primerFetch = null;
    _interactionCreated = null;
    _ready = null;
    _error = null;
    _captionOutput = null;
    _captionText = "";
    await _releasing;
    if (isClosed || state is! OmnioVoiceEnded) return;
    // The app may have left the screen while the last call closed.
    if (_lifecycleSource.lifecycleState != LifecycleState.resumed) return;
    await _connect();
  }

  Future<void> _connect() async {
    final attempt = OmnioConnectCancel();
    _attempt = attempt;
    _clock
      ..reset()
      ..start();
    emit(const OmnioVoiceConnecting());

    List<OmnioPrimerMessage> primer;
    try {
      primer = await _repository.readPrimer(sessionId: _sessionId);
    } on Object catch (error, stackTrace) {
      logw(
        "Omnio voice: reading the chat primer failed (${_describe(error)}); starting without it",
        _loggable(error),
        stackTrace,
      );
      primer = const [];
    }
    _primerFetch = _clock.elapsed;
    if (attempt.isCancelled) return;

    final OmnioInteractionResponse interaction;
    try {
      interaction = await _repository.createInteraction(primer: primer);
    } on Object catch (error, stackTrace) {
      if (attempt.isCancelled) return;
      loge("Omnio voice: creating the interaction failed (${_describe(error)})", _loggable(error), stackTrace);
      _finish(endReason: const OmnioVoiceCreateFailed());
      return;
    }
    _interactionCreated = _clock.elapsed;
    if (attempt.isCancelled) return;

    final OmnioSession session;
    try {
      session = await _repository.connect(interaction: interaction, cancel: attempt);
    } on Object catch (error, stackTrace) {
      if (attempt.isCancelled) return;
      loge(
        "Omnio voice: connecting to interaction ${interaction.interactionId} failed (${_describe(error)})",
        _loggable(error),
        stackTrace,
      );
      _finish(endReason: const OmnioVoiceConnectFailed());
      return;
    }
    if (attempt.isCancelled) {
      unawaited(session.close());
      return;
    }
    _session = session;
    _messages = session.messages.listen(
      (message) => _onMessage(message: message),
      onError: (Object error, StackTrace stackTrace) {
        logw("Omnio voice: the data channel failed", error, stackTrace);
      },
      onDone: _onConnectionClosed,
    );
    _readyTimer = Timer(_readyTimeout, () => _finish(endReason: const OmnioVoiceReadyTimeout()));
  }

  /// The microphone must not stay open unseen. A passing `inactive`, as under
  /// the microphone permission prompt, keeps the call for a grace period.
  void _onLifecycle(LifecycleState lifecycle) {
    switch (lifecycle) {
      case LifecycleState.hidden || LifecycleState.paused || LifecycleState.detached:
        _endInBackground();
      case LifecycleState.inactive:
        _inactiveTimer ??= Timer(_inactiveGrace, _endInBackground);
      case LifecycleState.resumed:
        _inactiveTimer?.cancel();
        _inactiveTimer = null;
    }
  }

  void _endInBackground() {
    if (state is! OmnioVoiceConnecting && state is! OmnioVoiceLive) return;
    _session?.send(message: const OmnioClientMessage.stop());
    _finish(endReason: const OmnioVoiceBackgrounded());
  }

  /// Asks Omnio to end the interaction. The session ends on Omnio's
  /// `interaction_ended`, or after a short wait without it.
  void stop() {
    final session = _session;
    if (state is! OmnioVoiceLive || session == null || _stopTimer != null) return;
    session.send(message: const OmnioClientMessage.stop());
    _stopTimer = Timer(_stopTimeout, () => _finish(endReason: const OmnioVoiceStopUnconfirmed()));
  }

  void _onMessage({required OmnioServerMessage message}) {
    switch (message) {
      case OmnioInteractionReady(:final interactionId):
        _ready = _clock.elapsed;
        _readyTimer?.cancel();
        _readyTimer = null;
        logi("Omnio voice: interaction $interactionId ready");
        emit(const OmnioVoiceLive(caption: null));
      // Omnio's free-text messages stay out of the logs: they can quote the
      // conversation.
      case OmnioInteractionEnded(:final reason):
        logi("Omnio voice: interaction ended (${reason.name})");
        _finish(endReason: OmnioVoiceInteractionEnded(reason: reason));
      case OmnioError(:final errorType):
        loge("Omnio voice: Omnio reported $errorType");
        _error = message;
      case OmnioMessageRejected(:final reason, :final messageType):
        logw("Omnio voice: Omnio rejected a $messageType message ($reason)");
      case OmnioUserTextRejected(:final reason) || OmnioEventRejected(:final reason):
        logw("Omnio voice: Omnio rejected ${message.runtimeType} ($reason)");
      case OmnioStateRejected(:final reason, :final name):
        logw("Omnio voice: Omnio rejected state $name ($reason)");
      case OmnioAgentOutputStart(:final outputIndex):
        _captionOutput = outputIndex;
        _captionText = "";
      case OmnioAgentOutputText(:final outputIndex, :final text) when outputIndex == _captionOutput:
        _captionText += text;
        _showCaption(caption: _captionText);
      case OmnioAgentOutputTextEnd(:final outputIndex, :final text) when outputIndex == _captionOutput:
        _captionText = text;
        _showCaption(caption: text);
      case OmnioAgentOutputHeard(:final outputIndex, :final text) when outputIndex == _captionOutput:
        _captionText = text;
        _showCaption(caption: text.isEmpty ? null : text);
      case OmnioToolCall(:final callId, :final name):
        logi("Omnio voice: answering tool call $name as not available");
        _session?.send(
          message: OmnioClientMessage.toolError(callId: callId, error: _toolNotAvailable),
        );
      case OmnioIceRestart(:final reason):
        // Phase 1 does not restart ICE; the interaction ends if the path breaks.
        logw("Omnio voice: Omnio asked for an ICE restart ($reason)");
      // Text of an output the caption no longer shows, a cancel whose heard
      // text follows, and what only a later step or a transcript view uses.
      case OmnioAgentOutputText() ||
          OmnioAgentOutputTextEnd() ||
          OmnioAgentOutputHeard() ||
          OmnioAgentOutputCancel() ||
          OmnioAgentOutputAudio() ||
          OmnioAgentOutputEnd() ||
          OmnioPlaybackPosition() ||
          OmnioUserHearing() ||
          OmnioUserInput() ||
          OmnioEventRecorded() ||
          OmnioToolStart() ||
          OmnioToolPending() ||
          OmnioToolCancel() ||
          OmnioToolOutcome() ||
          // The session reports and drops these.
          OmnioUnknownMessage():
        break;
    }
  }

  void _showCaption({required String? caption}) {
    if (state is OmnioVoiceLive) emit(OmnioVoiceLive(caption: caption));
  }

  void _onConnectionClosed() {
    final error = _error;
    _finish(
      endReason: error == null ? const OmnioVoiceConnectionLost() : OmnioVoiceServerError(errorType: error.errorType),
    );
  }

  /// Ends the session once: closes the connection, logs the metrics and shows
  /// them.
  void _finish({required OmnioVoiceEndReason endReason}) {
    if (isClosed || state is OmnioVoiceEnded) return;
    _releasing = _release();
    final metrics = OmnioVoiceMetrics(
      primerFetch: _primerFetch,
      interactionCreated: _interactionCreated,
      ready: _ready,
    );
    logi(
      "Omnio voice session ended: reason=${endReason.runtimeType}, "
      "primerFetchMs=${metrics.primerFetch?.inMilliseconds}, "
      "interactionCreatedMs=${metrics.interactionCreated?.inMilliseconds}, "
      "readyMs=${metrics.ready?.inMilliseconds}",
    );
    emit(OmnioVoiceEnded(metrics: metrics, endReason: endReason));
  }

  Future<void> _release() async {
    _attempt?.cancel();
    _attempt = null;
    _readyTimer?.cancel();
    _readyTimer = null;
    _inactiveTimer?.cancel();
    _inactiveTimer = null;
    _stopTimer?.cancel();
    _stopTimer = null;
    final session = _session;
    _session = null;
    await _messages?.cancel();
    _messages = null;
    await session?.close();
  }

  /// Closing mid-conversation, as when the sheet closes, ends the interaction
  /// too.
  @override
  Future<void> close() async {
    _session?.send(message: const OmnioClientMessage.stop());
    await _lifecycle?.cancel();
    await _release();
    await super.close();
  }
}

/// The error itself for the log, unless its text can carry a response body:
/// local failures such as a denied microphone keep their code and message.
Object? _loggable(Object error) => error is NonSuccessCodeError ? null : error;

/// A failure as its type and HTTP status only: the error's own text can carry
/// a provider's response body.
String _describe(Object error) => switch (error) {
  NonSuccessCodeError(:final errorCode) => "HTTP $errorCode",
  OmnioOfferRefused(:final statusCode) => "offer refused with HTTP $statusCode",
  _ => "${error.runtimeType}",
};
