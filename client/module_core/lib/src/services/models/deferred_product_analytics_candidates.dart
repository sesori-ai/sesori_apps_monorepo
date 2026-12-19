import "../../foundation/models/product_analytics/product_analytics_event.dart";

final class const DeferredProductAnalyticsRetention({
  required final DeferredProductAnalyticsCandidates candidates,
  required final bool retained,
});

sealed class const DeferredProductAnalyticsDrain();

final class const DeferredProductAnalyticsDrainComplete() extends DeferredProductAnalyticsDrain;

final class const DeferredProductAnalyticsDrainNext({
  required final ProductAnalyticsEnvelope envelope,
  required final DeferredProductAnalyticsCandidates remainingCandidates,
}) extends DeferredProductAnalyticsDrain;

final class DeferredProductAnalyticsCandidates {
  final int generation;
  final _DeferredProductAnalyticsCandidate _activation;
  final _DeferredProductAnalyticsCandidate _projectAvailable;
  final _DeferredProductAnalyticsCandidate _sessionActivity;
  final _DeferredProductAnalyticsCandidate _founderCallShown;
  final _DeferredProductAnalyticsCandidate _inboxPageOpened;

  const new _({
    required this.generation,
    required _DeferredProductAnalyticsCandidate activation,
    required _DeferredProductAnalyticsCandidate projectAvailable,
    required _DeferredProductAnalyticsCandidate sessionActivity,
    required _DeferredProductAnalyticsCandidate founderCallShown,
    required _DeferredProductAnalyticsCandidate inboxPageOpened,
  }) : _activation = activation,
       _projectAvailable = projectAvailable,
       _sessionActivity = sessionActivity,
       _founderCallShown = founderCallShown,
       _inboxPageOpened = inboxPageOpened;

  const new empty({required this.generation})
    : _activation = const _DeferredProductAnalyticsCandidateEmpty(),
      _projectAvailable = const _DeferredProductAnalyticsCandidateEmpty(),
      _sessionActivity = const _DeferredProductAnalyticsCandidateEmpty(),
      _founderCallShown = const _DeferredProductAnalyticsCandidateEmpty(),
      _inboxPageOpened = const _DeferredProductAnalyticsCandidateEmpty();

  DeferredProductAnalyticsRetention retain({required ProductAnalyticsEnvelope envelope}) {
    if (envelope.event.isActivation) return _retainActivation(envelope: envelope);
    return _retainNonActivation(envelope: envelope);
  }

  DeferredProductAnalyticsRetention _retainNonActivation({
    required ProductAnalyticsEnvelope envelope,
  }) => switch (envelope.event) {
    ProjectInventoryLoadedEvent(inventoryState: AnalyticsInventoryState.nonEmpty) => _retainProject(
      envelope: envelope,
    ),
    SessionActivityViewedEvent(activityState: AnalyticsActivityState.nonEmpty) => _retainActivity(
      envelope: envelope,
    ),
    // The computer-connected sheet can open right after a fresh sign-in,
    // before the preference resolves; it is the A/B test's activation event.
    FounderCallShownEvent() => _retainFounderCallShown(envelope: envelope),
    // A page reports its first open only once: the bridge then holds it opened.
    // The first one opened before the preference resolves is kept.
    InboxQuestionPageOpenedEvent() => _retainInboxPageOpened(envelope: envelope),
    // Activation (one funnel step) was retained above; the rest are not held.
    SessionMessageSentEvent() ||
    SessionCreatedWithMessageEvent() ||
    SesoriFunnelStepEvent() ||
    AnalyticsSchemaReadyEvent() ||
    AnalyticsActivationReadyEvent() ||
    ProjectInventoryLoadedEvent(inventoryState: AnalyticsInventoryState.empty) ||
    SessionActivityViewedEvent(activityState: AnalyticsActivityState.empty) ||
    PromptFilesSentEvent() ||
    SessionCreationFailedEvent() ||
    VoiceTranscriptionCompletedEvent() ||
    SessionQuestionAnsweredEvent() ||
    SessionQuestionRejectedEvent() ||
    SessionPermissionAnsweredEvent() ||
    SessionAbortSucceededEvent() ||
    HarnessInstallFinishedEvent() ||
    TranscriptPromptsOpenedEvent() ||
    FeedbackPromptAnsweredEvent() ||
    PrivateFeedbackSentEvent() ||
    NeedHelpMenuOpenedEvent() ||
    SupportLinkOpenedEvent() ||
    WhyBridgeOpenedEvent() ||
    InstallCommandCopiedEvent() ||
    InstallCommandSharedEvent() ||
    RunCommandCopiedEvent() ||
    RunCommandSharedEvent() ||
    DesktopLinkCopiedEvent() ||
    DesktopLinkSharedEvent() ||
    DesktopLinkEmailedEvent() ||
    ProductScreenViewedEvent() ||
    ComputerSwitchedEvent() ||
    ComputerManagedEvent() ||
    SessionPinChangedEvent() ||
    FounderCallLinkOpenedEvent() ||
    FounderCallDeclinedEvent() ||
    SideQuestionAskedEvent() ||
    SessionMessageEditedEvent() ||
    QuestionPageFinishedEvent() ||
    InboxQuestionPageFinishedEvent() ||
    InboxTodoFinishedEvent() ||
    InboxTodoRefineRequestedEvent() ||
    DesktopRestartRequestedEvent() => DeferredProductAnalyticsRetention(candidates: this, retained: false),
  };

  DeferredProductAnalyticsDrain drainNext() {
    if (_activation case _DeferredProductAnalyticsCandidateRetained(:final envelope)) {
      return DeferredProductAnalyticsDrainNext(
        envelope: envelope,
        remainingCandidates: DeferredProductAnalyticsCandidates._(
          generation: generation,
          activation: const _DeferredProductAnalyticsCandidateEmpty(),
          projectAvailable: _projectAvailable,
          sessionActivity: _sessionActivity,
          founderCallShown: _founderCallShown,
          inboxPageOpened: _inboxPageOpened,
        ),
      );
    }
    if (_projectAvailable case _DeferredProductAnalyticsCandidateRetained(:final envelope)) {
      return DeferredProductAnalyticsDrainNext(
        envelope: envelope,
        remainingCandidates: DeferredProductAnalyticsCandidates._(
          generation: generation,
          activation: _activation,
          projectAvailable: const _DeferredProductAnalyticsCandidateEmpty(),
          sessionActivity: _sessionActivity,
          founderCallShown: _founderCallShown,
          inboxPageOpened: _inboxPageOpened,
        ),
      );
    }
    if (_sessionActivity case _DeferredProductAnalyticsCandidateRetained(:final envelope)) {
      return DeferredProductAnalyticsDrainNext(
        envelope: envelope,
        remainingCandidates: DeferredProductAnalyticsCandidates._(
          generation: generation,
          activation: _activation,
          projectAvailable: _projectAvailable,
          sessionActivity: const _DeferredProductAnalyticsCandidateEmpty(),
          founderCallShown: _founderCallShown,
          inboxPageOpened: _inboxPageOpened,
        ),
      );
    }
    if (_founderCallShown case _DeferredProductAnalyticsCandidateRetained(:final envelope)) {
      return DeferredProductAnalyticsDrainNext(
        envelope: envelope,
        remainingCandidates: DeferredProductAnalyticsCandidates._(
          generation: generation,
          activation: _activation,
          projectAvailable: _projectAvailable,
          sessionActivity: _sessionActivity,
          founderCallShown: const _DeferredProductAnalyticsCandidateEmpty(),
          inboxPageOpened: _inboxPageOpened,
        ),
      );
    }
    if (_inboxPageOpened case _DeferredProductAnalyticsCandidateRetained(:final envelope)) {
      return DeferredProductAnalyticsDrainNext(
        envelope: envelope,
        remainingCandidates: DeferredProductAnalyticsCandidates._(
          generation: generation,
          activation: _activation,
          projectAvailable: _projectAvailable,
          sessionActivity: _sessionActivity,
          founderCallShown: _founderCallShown,
          inboxPageOpened: const _DeferredProductAnalyticsCandidateEmpty(),
        ),
      );
    }
    return const DeferredProductAnalyticsDrainComplete();
  }

  DeferredProductAnalyticsRetention _retainActivation({required ProductAnalyticsEnvelope envelope}) {
    final retention = _activation.retain(envelope: envelope);
    return DeferredProductAnalyticsRetention(
      candidates: DeferredProductAnalyticsCandidates._(
        generation: generation,
        activation: retention.candidate,
        projectAvailable: _projectAvailable,
        sessionActivity: _sessionActivity,
        founderCallShown: _founderCallShown,
        inboxPageOpened: _inboxPageOpened,
      ),
      retained: retention.retained,
    );
  }

  DeferredProductAnalyticsRetention _retainProject({required ProductAnalyticsEnvelope envelope}) {
    final retention = _projectAvailable.retain(envelope: envelope);
    return DeferredProductAnalyticsRetention(
      candidates: DeferredProductAnalyticsCandidates._(
        generation: generation,
        activation: _activation,
        projectAvailable: retention.candidate,
        sessionActivity: _sessionActivity,
        founderCallShown: _founderCallShown,
        inboxPageOpened: _inboxPageOpened,
      ),
      retained: retention.retained,
    );
  }

  DeferredProductAnalyticsRetention _retainActivity({required ProductAnalyticsEnvelope envelope}) {
    final retention = _sessionActivity.retain(envelope: envelope);
    return DeferredProductAnalyticsRetention(
      candidates: DeferredProductAnalyticsCandidates._(
        generation: generation,
        activation: _activation,
        projectAvailable: _projectAvailable,
        sessionActivity: retention.candidate,
        founderCallShown: _founderCallShown,
        inboxPageOpened: _inboxPageOpened,
      ),
      retained: retention.retained,
    );
  }

  DeferredProductAnalyticsRetention _retainFounderCallShown({required ProductAnalyticsEnvelope envelope}) {
    final retention = _founderCallShown.retain(envelope: envelope);
    return DeferredProductAnalyticsRetention(
      candidates: DeferredProductAnalyticsCandidates._(
        generation: generation,
        activation: _activation,
        projectAvailable: _projectAvailable,
        sessionActivity: _sessionActivity,
        founderCallShown: retention.candidate,
        inboxPageOpened: _inboxPageOpened,
      ),
      retained: retention.retained,
    );
  }

  DeferredProductAnalyticsRetention _retainInboxPageOpened({required ProductAnalyticsEnvelope envelope}) {
    final retention = _inboxPageOpened.retain(envelope: envelope);
    return DeferredProductAnalyticsRetention(
      candidates: DeferredProductAnalyticsCandidates._(
        generation: generation,
        activation: _activation,
        projectAvailable: _projectAvailable,
        sessionActivity: _sessionActivity,
        founderCallShown: _founderCallShown,
        inboxPageOpened: retention.candidate,
      ),
      retained: retention.retained,
    );
  }
}

sealed class const _DeferredProductAnalyticsCandidate() {
  ({_DeferredProductAnalyticsCandidate candidate, bool retained}) retain({
    required ProductAnalyticsEnvelope envelope,
  });
}

final class const _DeferredProductAnalyticsCandidateEmpty() extends _DeferredProductAnalyticsCandidate {
  @override
  ({_DeferredProductAnalyticsCandidate candidate, bool retained}) retain({
    required ProductAnalyticsEnvelope envelope,
  }) => (
    candidate: _DeferredProductAnalyticsCandidateRetained(envelope: envelope),
    retained: true,
  );
}

final class const _DeferredProductAnalyticsCandidateRetained({required final ProductAnalyticsEnvelope envelope})
    extends _DeferredProductAnalyticsCandidate {
  @override
  ({_DeferredProductAnalyticsCandidate candidate, bool retained}) retain({
    required ProductAnalyticsEnvelope envelope,
  }) => (candidate: this, retained: false);
}
