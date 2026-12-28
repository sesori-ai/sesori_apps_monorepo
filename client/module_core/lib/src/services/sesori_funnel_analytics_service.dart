import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/models/product_analytics/attribution_event.dart";
import "../foundation/models/product_analytics/product_analytics_event.dart";
import "../logging/logging.dart";
import "../repositories/attribution_repository.dart";
import "../repositories/models/analytics_delivery_result.dart";
import "../repositories/sesori_funnel_store.dart";
import "../repositories/session_repository.dart";
import "models/sesori_computer_state.dart";
import "product_analytics_service.dart";
import "sesori_profile_service.dart";

/// Reports each of Sesori's funnel milestones once per installation, when
/// this app first sees the user reach it:
///
/// - the bridge accepts a message the user sent in Sesori's chat;
/// - Sesori's chat shows a finished reply to one of the latest messages this
///   installation sent there (the last [SesoriFunnelStore.sentChatPromptsPerProfile]
///   per profile), live or on load, so old history opened on a new phone or a
///   reinstall, and replies to another device's messages, don't count;
/// - Sesori loads on a computer where a profile has an agent, or one whose
///   agent completed a work item (Sesori loads at every connect).
///
/// A milestone seen while product analytics is not active, or whose event was
/// not taken, waits and is sent when it becomes active, with the time it was
/// seen. Only a taken event is stored as reported. Opted-out users never
/// become active, so nothing is retried for them.
///
/// Sesori's first reply is activation, so it also reports Singular's
/// `sesori_first_reply`. That is exempt from the analytics preference by owner
/// decision and is offered once the attribution sink is ready, at the first
/// sighting after that; the attribution repository keeps it to once per
/// installation. Without a ready sink, as on desktop, nothing is offered.
@lazySingleton
class SesoriFunnelAnalyticsService({
  required final AttributionRepository _attributionRepository,
  required final ProductAnalyticsService _analyticsService,
  required final SesoriProfileService _profileService,
  required final SessionRepository _sessionRepository,
  required final SesoriFunnelStore _store,
}) {
  /// Milestones reported, or being reported, in this run.
  final Set<SesoriFunnelMilestone> _reported = {};

  /// Milestones waiting for product analytics to become active, with when
  /// each was seen.
  final Map<SesoriFunnelMilestone, DateTime> _pending = {};

  /// Whether activation's attribution was taken, or is being offered.
  bool _activationAttributed = false;

  /// The prompt ids this installation sent in Sesori's chat: only a reply to
  /// one of them counts. Complete once [_sentPromptIdsLoaded].
  final Set<String> _sentPromptIds = {};
  bool _sentPromptIdsLoaded = false;

  /// The profile of each of the current computer's chat sessions, by session
  /// id, null until Sesori first loads.
  Map<String, String>? _chatProfiles;

  /// The latest idle transcript seen before the sent prompts and Sesori's
  /// state were both loaded, looked at again once they are.
  ({String sessionId, List<MessageWithParts> messages})? _earlyTranscript;

  StreamSubscription<SesoriComputerState>? _computerSubscription;
  StreamSubscription<AcceptedMessage>? _acceptedMessageSubscription;
  StreamSubscription<bool>? _analyticsActiveSubscription;

  void start() {
    if (_computerSubscription != null) return;
    unawaited(
      _store.sentChatPromptIds().then((promptIds) {
        _sentPromptIds.addAll(promptIds);
        _sentPromptIdsLoaded = true;
        _observeEarlyTranscript();
      }),
    );
    _computerSubscription = _profileService.computer.listen((computer) => _onComputer(computer: computer));
    _acceptedMessageSubscription = _sessionRepository.acceptedMessages.listen(
      (message) => _onMessageAccepted(message: message),
    );
    _analyticsActiveSubscription = _analyticsService.stateStream
        .map((state) => state.isActive)
        .distinct()
        .where((isActive) => isActive)
        .listen((_) => _retryPending());
  }

  /// Looks for Sesori's first reply in the transcript [messages] of the
  /// session [sessionId], which counts only when it is one of Sesori's chats.
  ///
  /// Only a transcript seen while the session [isIdle] counts: its turns are
  /// all finished then. Most harnesses never mark a message's completion, so
  /// the session's status is what tells a finished reply from one still being
  /// written.
  void observeTranscript({
    required String sessionId,
    required List<MessageWithParts> messages,
    required bool isIdle,
  }) {
    final replySeen =
        _reported.contains(SesoriFunnelMilestone.firstReplyReceived) ||
        _pending.containsKey(SesoriFunnelMilestone.firstReplyReceived);
    final attributionWanted = !_activationAttributed && _attributionRepository.isReady;
    if (!isIdle || (replySeen && !attributionWanted)) return;
    final chatProfiles = _chatProfiles;
    if (!_sentPromptIdsLoaded || chatProfiles == null) {
      _earlyTranscript = (sessionId: sessionId, messages: messages);
      return;
    }
    if (!chatProfiles.containsKey(sessionId)) return;
    if (!_hasReplyToSentPrompt(sentPromptIds: _sentPromptIds, messages: messages)) return;
    _report(milestone: SesoriFunnelMilestone.firstReplyReceived, seenAt: null);
    if (attributionWanted) _attributeActivation();
  }

  void _attributeActivation() {
    _activationAttributed = true;
    unawaited(
      _attributionRepository.logEvent(event: AttributionEvent.sesoriFirstReply).then((result) {
        // Declined without claiming: offer it again at the next sighting.
        _activationAttributed = result == AnalyticsDeliveryResult.acceptedBySdk;
      }),
    );
  }

  void _onComputer({required SesoriComputerState computer}) {
    if (computer is! SesoriComputerReady) return;
    final profiles = computer.sesori.profiles;
    _chatProfiles = {
      for (final profile in profiles)
        if (profile.orchestrator case SesoriOrchestratorSummary(:final sessionId))
          sessionId: "${computer.bridgeId}/${profile.id}",
    };
    if (profiles.any((profile) => profile.agentCount > 0)) {
      _report(milestone: SesoriFunnelMilestone.firstAgentCreated, seenAt: null);
    }
    if (profiles.any((profile) => profile.hasCompletedAgentWork)) {
      _report(milestone: SesoriFunnelMilestone.firstAgentWorkCompleted, seenAt: null);
    }
    _observeEarlyTranscript();
  }

  void _observeEarlyTranscript() {
    if (!_sentPromptIdsLoaded || _chatProfiles == null) return;
    if (_earlyTranscript case (:final sessionId, :final messages)) {
      _earlyTranscript = null;
      observeTranscript(sessionId: sessionId, messages: messages, isIdle: true);
    }
  }

  void _onMessageAccepted({required AcceptedMessage message}) {
    final AcceptedMessage(:sessionId, :promptId) = message;
    final profileKey = _chatProfiles?[sessionId];
    if (profileKey == null) return;
    _sentPromptIds.add(promptId);
    unawaited(_store.addSentChatPromptId(profileKey: profileKey, promptId: promptId));
    _report(milestone: SesoriFunnelMilestone.firstMessageSent, seenAt: null);
  }

  void _retryPending() {
    final pending = Map.of(_pending);
    _pending.clear();
    pending.forEach((milestone, seenAt) => _report(milestone: milestone, seenAt: seenAt));
  }

  void _report({required SesoriFunnelMilestone milestone, required DateTime? seenAt}) {
    if (_pending.containsKey(milestone) || !_reported.add(milestone)) return;
    final occurredAtUtc = seenAt ?? DateTime.now().toUtc();
    unawaited(
      _reportUnlessStored(milestone: milestone, occurredAtUtc: occurredAtUtc).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        _reported.remove(milestone);
        logw("Failed to report a Sesori funnel milestone", error, stackTrace);
      }),
    );
  }

  Future<void> _reportUnlessStored({required SesoriFunnelMilestone milestone, required DateTime occurredAtUtc}) async {
    if (await _store.isReported(milestone: milestone)) return;
    // Sent only while analytics is active, so the event is never left in the
    // preference's in-memory deferral, which a restart would lose after the
    // milestone was stored.
    if (!_analyticsService.state.isActive) return _wait(milestone: milestone, seenAt: occurredAtUtc);
    final result = await _analyticsService.logEvent(
      event: ProductAnalyticsEvent.sesoriFunnelStep(milestone: milestone),
      occurredAtUtc: occurredAtUtc,
    );
    switch (result) {
      case AnalyticsDeliveryResult.acceptedBySdk:
        await _store.markReported(milestone: milestone);
      case AnalyticsDeliveryResult.failed:
        _wait(milestone: milestone, seenAt: occurredAtUtc);
      case AnalyticsDeliveryResult.deferredUntilPreference:
        // Analytics went inactive meanwhile; the deferral sends it later this
        // run. Not stored, so a restart before then sends it again.
        break;
    }
  }

  void _wait({required SesoriFunnelMilestone milestone, required DateTime seenAt}) {
    _reported.remove(milestone);
    _pending[milestone] = seenAt;
  }

  /// Whether the finished turns [messages] hold a message of Sesori's with
  /// text that answers a prompt in [sentPromptIds], one this installation sent. Replies
  /// to other prompts, such as old history or another device's, don't count,
  /// nor do replies to Sesori's own notices, such as its opening brief.
  static bool _hasReplyToSentPrompt({
    required Set<String> sentPromptIds,
    required List<MessageWithParts> messages,
  }) {
    for (final (index, message) in messages.indexed) {
      if (message.info case MessageUser(:final promptId?)
          when sentPromptIds.contains(promptId) && message.hasRenderableUserContent) {
        if (_isAnswered(turn: messages.skip(index + 1))) return true;
      }
    }
    return false;
  }

  /// Whether the messages after a prompt, [turn], hold an answer of Sesori's
  /// before the turn ends at the next user message, an error or any assistant
  /// message not from the agent, such as one of Sesori's notices. A step that
  /// only calls tools is no answer.
  static bool _isAnswered({required Iterable<MessageWithParts> turn}) {
    for (final MessageWithParts(:info, :parts) in turn) {
      switch (info) {
        case MessageAssistant(sender: MessageSender.agent):
          if (parts.any(_isAnswerText)) return true;
        case MessageUser() || MessageAssistant() || MessageError():
          return false;
      }
    }
    return false;
  }

  static bool _isAnswerText(MessagePart part) => part is MessagePartText && part.text.trim().isNotEmpty;

  @disposeMethod
  Future<void> dispose() async {
    await _computerSubscription?.cancel();
    _computerSubscription = null;
    await _acceptedMessageSubscription?.cancel();
    _acceptedMessageSubscription = null;
    await _analyticsActiveSubscription?.cancel();
    _analyticsActiveSubscription = null;
  }
}
