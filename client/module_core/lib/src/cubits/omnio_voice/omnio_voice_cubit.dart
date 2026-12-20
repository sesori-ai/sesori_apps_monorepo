import "dart:async";
import "dart:convert";

import "package:bloc/bloc.dart";
import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/voice/omnio_protocol.dart";
import "../../capabilities/voice/omnio_repository.dart";
import "../../logging/logging.dart";
import "../../platform/omnio_transport.dart";
import "omnio_voice_state.dart";

/// What every tool call gets until the tools are built.
const String _toolNotAvailable = "This tool is not available yet.";

/// How long a stop waits for Omnio's `interaction_ended` before closing the
/// connection itself.
const Duration _defaultStopTimeout = Duration(seconds: 3);

/// One voice conversation with Soniox Omnio about the Orchestrator chat
/// [_sessionId]: it reads the recent chat, has the auth server create the
/// interaction, joins it over WebRTC and shows what Omnio says.
class OmnioVoiceCubit({
  required final OmnioRepository _repository,
  required final OmnioTransport _transport,
  required final FailureReporter _failureReporter,
  required final String _sessionId,
  @visibleForTesting final Duration _stopTimeout = _defaultStopTimeout,
}) extends Cubit<OmnioVoiceState> {
  /// Runs from the voice tap; every metric is measured on it.
  final Stopwatch _clock = Stopwatch();
  Duration? _primerFetch;
  Duration? _interactionCreated;
  Duration? _ready;

  OmnioConnection? _connection;
  StreamSubscription<String>? _messages;
  Timer? _stopTimer;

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
    await _connect();
  }

  Future<void> _connect() async {
    _clock
      ..reset()
      ..start();
    emit(const OmnioVoiceConnecting());

    List<OmnioPrimerMessage> primer;
    try {
      primer = await _repository.readPrimer(sessionId: _sessionId);
    } on Object catch (error, stackTrace) {
      logw("Omnio voice: reading the chat primer failed; starting without it", error, stackTrace);
      primer = const [];
    }
    _primerFetch = _clock.elapsed;
    if (isClosed) return;

    final OmnioInteractionResponse interaction;
    try {
      interaction = await _repository.createInteraction(primer: primer);
    } on Object catch (error, stackTrace) {
      loge("Omnio voice: creating the interaction failed", error, stackTrace);
      _finish(endReason: const OmnioVoiceCreateFailed());
      return;
    }
    _interactionCreated = _clock.elapsed;
    if (isClosed) return;

    final OmnioConnection connection;
    try {
      connection = await _transport.connect(
        webrtcUrl: Uri.parse(interaction.webrtcUrl),
        iceServers: interaction.iceServers,
        tempApiKey: interaction.tempApiKey,
      );
    } on Object catch (error, stackTrace) {
      loge("Omnio voice: connecting to interaction ${interaction.interactionId} failed", error, stackTrace);
      _finish(endReason: const OmnioVoiceConnectFailed());
      return;
    }
    if (isClosed) {
      unawaited(connection.close());
      return;
    }
    _connection = connection;
    _messages = connection.messages.listen(
      (text) => _onMessage(text: text),
      onError: (Object error, StackTrace stackTrace) {
        logw("Omnio voice: the data channel failed", error, stackTrace);
      },
      onDone: _onConnectionClosed,
    );
  }

  /// Asks Omnio to end the interaction. The session ends on Omnio's
  /// `interaction_ended`, or after a short wait without it.
  void stop() {
    final connection = _connection;
    if (state is! OmnioVoiceLive || connection == null || _stopTimer != null) return;
    _send(connection: connection, message: const OmnioClientMessage.stop());
    _stopTimer = Timer(_stopTimeout, () => _finish(endReason: const OmnioVoiceConnectionLost()));
  }

  void _onMessage({required String text}) {
    final OmnioServerMessage message;
    try {
      message = OmnioServerMessage.parse(text: text);
    } on FormatException catch (error, stackTrace) {
      _report(error: error, stackTrace: stackTrace, identifier: "omnio_message_malformed", detail: null);
      return;
    }
    switch (message) {
      case OmnioInteractionReady(:final interactionId):
        _ready = _clock.elapsed;
        logi("Omnio voice: interaction $interactionId ready");
        emit(const OmnioVoiceLive(caption: null));
      case OmnioInteractionEnded(:final reason, message: final detail):
        logi("Omnio voice: interaction ended ($reason${detail == null ? "" : ": $detail"})");
        _finish(endReason: OmnioVoiceInteractionEnded(reason: reason));
      case OmnioError(:final errorType, :final errorMessage):
        loge("Omnio voice: Omnio reported $errorType: $errorMessage");
        _error = message;
      case OmnioMessageRejected(:final reason, :final messageType, message: final detail):
        logw("Omnio voice: Omnio rejected a $messageType message ($reason): $detail");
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
        final connection = _connection;
        if (connection != null) {
          _send(
            connection: connection,
            message: OmnioClientMessage.toolError(callId: callId, error: _toolNotAvailable),
          );
        }
      case OmnioIceRestart(:final reason):
        // Phase 1 does not restart ICE; the interaction ends if the path breaks.
        logw("Omnio voice: Omnio asked for an ICE restart ($reason)");
      case OmnioUnknownMessage(:final $type):
        _report(
          error: FormatException("Unknown Omnio message type: ${$type}"),
          stackTrace: StackTrace.current,
          identifier: "omnio_message_unknown",
          detail: $type,
        );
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
          OmnioToolOutcome():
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

  void _send({required OmnioConnection connection, required OmnioClientMessage message}) {
    try {
      connection.send(message: jsonEncode(message.toJson()));
    } on Object catch (error, stackTrace) {
      logw("Omnio voice: sending ${message.runtimeType} failed", error, stackTrace);
    }
  }

  /// Ends the session once: closes the connection, logs the metrics and shows
  /// them.
  void _finish({required OmnioVoiceEndReason endReason}) {
    if (isClosed || state is OmnioVoiceEnded) return;
    unawaited(_release());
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
    _stopTimer?.cancel();
    final connection = _connection;
    _connection = null;
    await _messages?.cancel();
    _messages = null;
    await connection?.close();
  }

  void _report({
    required Object error,
    required StackTrace stackTrace,
    required String identifier,
    required String? detail,
  }) {
    loge("Omnio voice: unusable Omnio message", error, stackTrace);
    unawaited(
      _failureReporter
          .recordFailure(
            error: error,
            stackTrace: stackTrace,
            uniqueIdentifier: identifier,
            fatal: false,
            reason: "Unusable Omnio message",
            information: [?detail],
          )
          .catchError((Object error, StackTrace stackTrace) {
            logw("Failed to record an unusable Omnio message", error, stackTrace);
          }),
    );
  }

  /// Closing mid-conversation, as when the sheet closes, ends the interaction
  /// too.
  @override
  Future<void> close() async {
    final connection = _connection;
    if (connection != null) _send(connection: connection, message: const OmnioClientMessage.stop());
    await _release();
    await super.close();
  }
}
