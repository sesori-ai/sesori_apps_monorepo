import "dart:async";
import "dart:convert";

import "package:bloc/bloc.dart";
import "package:meta/meta.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/request_computer.dart";
import "../../capabilities/voice/omnio_protocol.dart";
import "../../capabilities/voice/omnio_repository.dart";
import "../../capabilities/voice/omnio_session.dart";
import "../../logging/logging.dart";
import "../../platform/lifecycle_source.dart";
import "../../platform/omnio_transport.dart";
import "../../repositories/voice_summary_repository.dart";
import "../../services/omnio_orchestrator_service.dart";
import "omnio_voice_state.dart";

/// The state entry the summary goes in (plan D18); the instructions name it.
const String _summaryStateName = "conversation_summary";

/// The summary's cap in UTF-8 bytes, under Omnio's 4,000-byte state limit.
const int _maxSummaryBytes = 3500;

/// The relayed reply's cap in UTF-8 bytes, under Omnio's 4,000-byte event limit.
const int _maxReplyBytes = 3800;

/// How long `get_conversation_summary` waits for the summary (plan Flow 5).
const Duration _defaultSummaryToolTimeout = Duration(seconds: 8);

/// Tool answers and events, as the auth server's instructions expect them.
const String _summaryNotReady = "Summary not ready; rely on the recent messages you already have.";
const String _askSent = "Sent to the Orchestrator; its reply will follow as a system event.";
const String _askFailed = "The message to the Orchestrator could not be sent.";
const String _askNoAnswer = "The Orchestrator finished without an answer.";
const String _conversationEnding = "The conversation is ending.";
const String _replyPrefix = "Orchestrator replied: ";
const String _unknownTool = "Unknown tool.";
const String _invalidArguments = "The tool arguments were not valid.";

/// How long a stop waits for Omnio's `interaction_ended` before closing the
/// connection itself.
const Duration _defaultStopTimeout = Duration(seconds: 3);

/// How long an open connection waits for Omnio's `interaction_ready`.
const Duration _defaultReadyTimeout = Duration(seconds: 15);

/// How long the call survives `inactive`: enough for the microphone
/// permission prompt, not for an app left switched away from.
const Duration _defaultInactiveGrace = Duration(seconds: 30);

/// One voice conversation with Soniox Omnio about the Orchestrator chat
/// [_sessionId]: it reads the recent chat and starts its summary, has the auth
/// server create the interaction, joins it over WebRTC, shows what Omnio says,
/// answers Omnio's tools and measures the session.
class OmnioVoiceCubit({
  required final OmnioRepository _repository,
  required final VoiceSummaryRepository _summaryRepository,
  required final OmnioOrchestratorService _orchestratorService,
  required final LifecycleSource _lifecycleSource,
  required final OnlyComputer _computer,
  required final String _sessionId,
  @visibleForTesting final Duration _stopTimeout = _defaultStopTimeout,
  @visibleForTesting final Duration _readyTimeout = _defaultReadyTimeout,
  @visibleForTesting final Duration _inactiveGrace = _defaultInactiveGrace,
  @visibleForTesting final Duration _summaryToolTimeout = _defaultSummaryToolTimeout,
}) extends Cubit<OmnioVoiceState> {
  /// Runs from the voice tap; every metric is measured on it.
  final Stopwatch _clock = Stopwatch();
  Duration? _primerFetch;
  Duration? _interactionCreated;
  Duration? _ready;
  Duration? _firstAgentOutput;
  Duration? _firstAudio;
  Duration? _summaryGeneration;
  Duration? _summaryInContext;
  bool _summaryRejected = false;
  bool? _firstSentenceBeforeSummary;
  int _summaryToolCalls = 0;
  int _summaryToolTimeouts = 0;
  int _askOrchestratorCalls = 0;
  int _interruptions = 0;

  /// This session's summary, started on the voice tap (plan D16), its capped
  /// text once ready, and whether it went to Omnio.
  Future<VoiceSummaryResponse>? _summary;
  String? _summaryText;
  bool _summarySent = false;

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
    await _releasing;
    if (isClosed || state is! OmnioVoiceEnded) return;
    // The app may have left the screen while the last call closed.
    if (_lifecycleSource.lifecycleState != LifecycleState.resumed) return;
    await _connect();
  }

  Future<void> _connect() async {
    final attempt = OmnioConnectCancel();
    _attempt = attempt;
    _resetSession();
    _clock
      ..reset()
      ..start();
    emit(const OmnioVoiceConnecting());
    final summary = _summaryRepository.summarize(computer: _computer, sessionId: _sessionId);
    _summary = summary;
    unawaited(summary.then((response) => _onSummary(attempt: attempt, response: response)));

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
    } on OmnioConnectCancelled {
      return;
    } on OmnioConnectException catch (error, stackTrace) {
      if (attempt.isCancelled) return;
      loge("Omnio voice: connecting to interaction ${interaction.interactionId} failed", error, stackTrace);
      _finish(endReason: OmnioVoiceConnectFailed(failure: error.failure));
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

  void _resetSession() {
    _primerFetch = null;
    _interactionCreated = null;
    _ready = null;
    _firstAgentOutput = null;
    _firstAudio = null;
    _summaryGeneration = null;
    _summaryInContext = null;
    _summaryRejected = false;
    _firstSentenceBeforeSummary = null;
    _summaryToolCalls = 0;
    _summaryToolTimeouts = 0;
    _askOrchestratorCalls = 0;
    _interruptions = 0;
    _summary = null;
    _summaryText = null;
    _summarySent = false;
    _error = null;
    _captionOutput = null;
    _captionText = "";
  }

  void _onSummary({required OmnioConnectCancel attempt, required VoiceSummaryResponse response}) {
    if (attempt != _attempt) return;
    switch (response) {
      case VoiceSummaryReady(:final summary, :final generationMs):
        _summaryGeneration = Duration(milliseconds: generationMs);
        _summaryText = _capUtf8(text: summary, maxBytes: _maxSummaryBytes);
        _pushSummary();
      case VoiceSummaryUnavailable():
        logi("Omnio voice: no summary for this session");
    }
  }

  /// Sends the summary as state once, when both it and a live session that
  /// is not stopping exist (plan D18).
  void _pushSummary() {
    final session = _session;
    final text = _summaryText;
    if (_summarySent || text == null || session == null || state is! OmnioVoiceLive || _stopTimer != null) return;
    _summarySent = true;
    _summaryInContext = _clock.elapsed;
    session.send(
      message: OmnioClientMessage.state(name: _summaryStateName, content: text),
    );
  }

  void _onToolCall({required String callId, required String name, required String arguments}) {
    switch (OmnioToolName.parse(name: name)) {
      case OmnioToolName.getConversationSummary:
        unawaited(_answerSummaryTool(callId: callId));
      case OmnioToolName.askOrchestrator:
        _askOrchestrator(callId: callId, arguments: arguments);
      case OmnioToolName.unknown:
        logw("Omnio voice: Omnio called unknown tool $name");
        _session?.send(
          message: OmnioClientMessage.toolError(callId: callId, error: _unknownTool),
        );
    }
  }

  /// Answers with the summary, or the plan's fallback when it fails or takes
  /// longer than [_summaryToolTimeout].
  Future<void> _answerSummaryTool({required String callId}) async {
    final attempt = _attempt;
    final summary = _summary;
    if (attempt == null || summary == null) return;
    _summaryToolCalls++;
    String result;
    try {
      result = switch (await summary.timeout(_summaryToolTimeout)) {
        VoiceSummaryReady(:final summary) => _capUtf8(text: summary, maxBytes: _maxSummaryBytes),
        VoiceSummaryUnavailable() => _summaryNotReady,
      };
    } on TimeoutException {
      // A deadline from an earlier call must not count against this one.
      if (attempt != _attempt) return;
      _summaryToolTimeouts++;
      result = _summaryNotReady;
    }
    if (attempt != _attempt || _stopTimer != null) return;
    _session?.send(
      message: OmnioClientMessage.toolResult(callId: callId, result: result),
    );
  }

  /// Answers at once and relays the Orchestrator's reply later as a system
  /// event (plan D17).
  void _askOrchestrator({required String callId, required String arguments}) {
    final OmnioAskOrchestratorArguments parsed;
    try {
      parsed = OmnioAskOrchestratorArguments.parse(text: arguments);
    } on FormatException catch (error, stackTrace) {
      logw("Omnio voice: ask_orchestrator arguments were not valid", error, stackTrace);
      _session?.send(
        message: OmnioClientMessage.toolError(callId: callId, error: _invalidArguments),
      );
      return;
    }
    // The session's attempt token: ending the session cancels the ask's wait.
    // After Stop, a real prompt to the Orchestrator would be work the user
    // no longer wants.
    final attempt = _attempt;
    if (attempt == null || attempt.isCancelled || _stopTimer != null) {
      _session?.send(
        message: OmnioClientMessage.toolError(callId: callId, error: _conversationEnding),
      );
      return;
    }
    _askOrchestratorCalls++;
    _session?.send(
      message: OmnioClientMessage.toolResult(callId: callId, result: _askSent),
    );
    unawaited(_relayReply(attempt: attempt, message: parsed.message));
  }

  Future<void> _relayReply({required OmnioConnectCancel attempt, required String message}) async {
    String content;
    try {
      final reply = await _orchestratorService.ask(sessionId: _sessionId, message: message, cancel: attempt);
      content = switch (reply) {
        null => _askNoAnswer,
        final reply => _capUtf8(text: "$_replyPrefix$reply", maxBytes: _maxReplyBytes),
      };
    } on Object catch (error, stackTrace) {
      logw("Omnio voice: sending to the Orchestrator failed (${_describe(error)})", _loggable(error), stackTrace);
      content = _askFailed;
    }
    if (attempt != _attempt || state is! OmnioVoiceLive || _stopTimer != null) return;
    _session?.send(
      message: OmnioClientMessage.event(source: OmnioEventSource.system, content: content),
    );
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
        _pushSummary();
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
        logw("Omnio voice: Omnio rejected ${message.runtimeType.toString()} ($reason)");
      case OmnioStateRejected(:final reason, :final name):
        logw("Omnio voice: Omnio rejected state $name ($reason)");
        if (name == _summaryStateName) _summaryRejected = true;
      case OmnioAgentOutputStart(:final outputIndex):
        _firstAgentOutput ??= _clock.elapsed;
        _firstSentenceBeforeSummary ??= !_summarySent;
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
      case OmnioToolCall(:final callId, :final name, :final arguments):
        _onToolCall(callId: callId, name: name, arguments: arguments);
      case OmnioPlaybackPosition(:final playedS) when playedS > 0:
        _firstAudio ??= _clock.elapsed;
      case OmnioAgentOutputCancel(cause: OmnioOutputCancelCause.user):
        _interruptions++;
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
      firstAgentOutput: _firstAgentOutput,
      firstAudio: _firstAudio,
      summaryGeneration: _summaryGeneration,
      summaryInContext: _summaryInContext,
      summaryRejected: _summaryRejected,
      firstSentenceBeforeSummary: _firstSentenceBeforeSummary,
      summaryToolCalls: _summaryToolCalls,
      summaryToolTimeouts: _summaryToolTimeouts,
      askOrchestratorCalls: _askOrchestratorCalls,
      interruptions: _interruptions,
    );
    logi(
      "Omnio voice session ended: endReason=${endReason.runtimeType.toString()}, "
      "primerFetchMs=${metrics.primerFetch?.inMilliseconds}, "
      "interactionCreatedMs=${metrics.interactionCreated?.inMilliseconds}, "
      "readyMs=${metrics.ready?.inMilliseconds}, "
      "firstAgentOutputMs=${metrics.firstAgentOutput?.inMilliseconds}, "
      "firstAudioMs=${metrics.firstAudio?.inMilliseconds}, "
      "summaryGenerationMs=${metrics.summaryGeneration?.inMilliseconds}, "
      "summaryInContextMs=${metrics.summaryInContext?.inMilliseconds}, "
      "summaryRejected=${metrics.summaryRejected}, "
      "firstSentenceBeforeSummary=${metrics.firstSentenceBeforeSummary}, "
      "summaryToolCalls=${metrics.summaryToolCalls}, "
      "summaryToolTimedOut=${metrics.summaryToolTimeouts}, "
      "askOrchestratorCalls=${metrics.askOrchestratorCalls}, "
      "interruptions=${metrics.interruptions}",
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
    // Started before the first await, so nothing from this session follows
    // the stop.
    final releasing = _release();
    await _lifecycle?.cancel();
    await releasing;
    await super.close();
  }
}

/// The error itself for the log, unless its text can carry a response body:
/// local failures such as a denied microphone keep their code and message.
// ignore: no_slop_linter/prefer_specific_type, hands back the thrown error, which can be any object
Object? _loggable(Object error) => error is NonSuccessCodeError ? null : error;

/// A failure as its type and HTTP status only: the error's own text can carry
/// a provider's response body.
String _describe(Object error) => switch (error) {
  NonSuccessCodeError(:final errorCode) => "HTTP $errorCode",
  _ => error.runtimeType.toString(),
};

/// [text] cut to at most [maxBytes] in UTF-8, on a character boundary.
String _capUtf8({required String text, required int maxBytes}) {
  final bytes = utf8.encode(text);
  if (bytes.length <= maxBytes) return text;
  var end = maxBytes;
  // Step back over continuation bytes (10xxxxxx) to a character's start.
  while (end > 0 && bytes[end] & 0xC0 == 0x80) {
    end--;
  }
  return utf8.decode(bytes.sublist(0, end));
}
