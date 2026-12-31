import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "../foundation/models/composer/composer_draft.dart";
import "../foundation/models/composer/prompt_send_failure.dart";
import "../foundation/models/composer/queued_session_submission.dart";
import "../foundation/models/product_analytics/product_analytics_event.dart";
import "../foundation/models/product_analytics/prompt_files_sent_event_builder.dart";
import "../foundation/models/session_launch/launch_follow_up.dart";
import "../foundation/models/session_launch/session_launch.dart";
import "../foundation/models/session_launch/session_launch_composer.dart";
import "../foundation/models/session_launch/session_launch_handoff.dart";
import "../foundation/models/session_launch/session_launch_outcome.dart";
import "../logging/logging.dart";
import "../repositories/models/analytics_delivery_result.dart";
import "../repositories/session_launch_repository.dart";
import "../repositories/session_repository.dart";
import "feedback_prompt_service.dart";
import "product_analytics_service.dart";

/// Delivers the messages sent after a launched session's first one, for the
/// app's lifetime, whether or not any screen is open.
@lazySingleton
class SessionLaunchService({
  required final SessionRepository _sessionRepository,
  required final SessionLaunchRepository _launchRepository,
  required final FeedbackPromptService _feedbackPromptService,
  required final ProductAnalyticsService _productAnalyticsService,
  required final AuthSession _authSession,
}) {
  late final StreamSubscription<AuthState> _authStates;
  final StreamController<void> _discarded = StreamController<void>.broadcast();

  this {
    // Launches belong to the account that started them: signing out drops
    // them, so no launching row or failure alert reaches the login screen or
    // the next account.
    _authStates = _authSession.authStateStream.listen((state) {
      if (state is! AuthUnauthenticated) return;
      _launchRepository.clearAll();
      _discarded.add(null);
    });
  }

  /// Fires when signing out dropped every launch, so whatever was about to be
  /// said about them goes too.
  Stream<void> get discarded => _discarded.stream;

  Stream<SessionLaunchOutcome> get outcomes => _launchRepository.outcomes;

  ValueStream<List<SessionLaunch>> get launches => _launchRepository.launches;

  void releaseHandoff({required String launchId}) => _launchRepository.releaseHandoff(launchId: launchId);

  SessionLaunchHandoff? takeHandoff({required String sessionId}) => _launchRepository.takeHandoff(sessionId: sessionId);

  Stream<List<LaunchFollowUp>> watchForSession({required String sessionId}) =>
      _launchRepository.watchForSession(sessionId: sessionId);

  Stream<List<LaunchFollowUp>> watchFollowUps({required String launchId}) =>
      _launchRepository.watchFollowUps(launchId: launchId);

  bool handOverComposer({required String launchId, required SessionLaunchComposer composer}) =>
      _launchRepository.handOverComposer(launchId: launchId, composer: composer);

  /// Queues a message sent after the first one. It is sent once the session
  /// exists and every follow-up before it was accepted, in press order.
  void addFollowUp({required String launchId, required QueuedSessionSubmission submission}) {
    _launchRepository.addFollowUp(launchId: launchId, submission: submission);
    unawaited(_deliverFollowUps(launchId: launchId));
  }

  /// Sends a failed follow-up again under its original promptId.
  void retryFollowUp({required String promptId}) {
    final launchId = _launchRepository.retryFollowUp(promptId: promptId);
    if (launchId != null) unawaited(_deliverFollowUps(launchId: launchId));
  }

  /// Drops an unsent follow-up so the ones behind it can send.
  void cancelFollowUp({required String promptId}) {
    final launchId = _launchRepository.cancelFollowUp(promptId: promptId);
    if (launchId != null) unawaited(_deliverFollowUps(launchId: launchId));
  }

  /// Forgets a follow-up the bridge already delivered or settled, whatever its
  /// send reported or will report, so the ones behind it can send.
  void settleFollowUp({required String promptId}) {
    final launchId = _launchRepository.settleFollowUp(promptId: promptId);
    if (launchId != null) unawaited(_deliverFollowUps(launchId: launchId));
  }

  /// Keeps [sessionId]'s launch follow-ups from starting to send while a stop
  /// of that session is decided.
  void holdFollowUps({required String sessionId}) => _launchRepository.holdFollowUps(sessionId: sessionId);

  /// Sends [sessionId]'s held follow-ups after all, as a refused stop left
  /// the turn running.
  void resumeFollowUps({required String sessionId}) {
    final launchId = _launchRepository.resumeFollowUps(sessionId: sessionId);
    if (launchId != null) unawaited(_deliverFollowUps(launchId: launchId));
  }

  /// Takes back every follow-up of [sessionId]'s launch that is neither
  /// accepted nor still sending, oldest first, so a stop can return them to the
  /// composer and none sends after it. One still sending is left to finish:
  /// its promptId is in `sendingPromptIds`, and its outcome arrives through
  /// [watchForSession] as for any other follow-up.
  ({List<QueuedSessionSubmission> withdrawn, Set<String> sendingPromptIds}) withdrawFollowUps({
    required String sessionId,
  }) => _launchRepository.withdrawFollowUps(sessionId: sessionId);

  /// Sends the launch's follow-ups one at a time until none is queued. The
  /// repository marks each one sending before it goes, so a second call while
  /// one is in flight finds nothing to begin; a failure stops delivery until
  /// the user retries or cancels it, or the bridge settles it anyway. A
  /// follow-up settled while in flight is gone, so its outcome records nothing.
  Future<void> _deliverFollowUps({required String launchId}) async {
    while (true) {
      final next = _launchRepository.beginFollowUp(launchId: launchId);
      if (next == null) return;
      final (:sessionId, :pluginId, :bridgeId, :submission) = next;
      final context = "follow-up ${submission.promptId} of launch $launchId to session $sessionId";
      PromptSendFailure failure;
      try {
        final result = await _sessionRepository.sendMessage(
          computer: OnlyComputer(bridgeId: bridgeId),
          sessionId: sessionId,
          promptId: submission.promptId,
          text: submission.outgoingText,
          attachments: submission.attachments,
          agent: submission.agent,
          model: switch (submission.agentModel) {
            null => null,
            final agentModel => PromptModel(providerID: agentModel.providerID, modelID: agentModel.modelID),
          },
          variant: switch (submission.agentModel?.variant) {
            null => null,
            final variant => SessionVariant(id: variant),
          },
          fastMode: submission.fastMode,
          command: submission.command,
          commandSource: submission.commandSource,
        );
        switch (result) {
          case SuccessResponse():
            _launchRepository.followUpAccepted(launchId: launchId, promptId: submission.promptId);
            _reportProductEvent(
              event: ProductAnalyticsEvent.sessionMessageSent(
                submission: switch (submission) {
                  QueuedTextSubmission(:final inputMode) => _analyticsTextSubmission(inputMode: inputMode),
                  QueuedCommandSubmission() => const AnalyticsSubmission.command(),
                },
                harness: AnalyticsHarness.fromPluginId(pluginId: pluginId),
              ),
            );
            if (promptFilesSentEvent(attachments: submission.attachments) case final filesSent?) {
              _reportProductEvent(event: filesSent);
            }
            continue;
          case ErrorResponse(:final error):
            logw("Failed to send $context", error);
            failure = SessionRepository.sendFailureFor(error: error);
        }
      } on Object catch (error, stackTrace) {
        logw("Failed to send $context", error, stackTrace);
        failure = const PromptSendFailure.uncertain(mayHaveArrived: false);
      }
      if (!_launchRepository.followUpFailed(launchId: launchId, promptId: submission.promptId, failure: failure)) {
        continue;
      }
      unawaited(_feedbackPromptService.recordFailure(sessionId: sessionId));
      return;
    }
  }

  static AnalyticsSubmission _analyticsTextSubmission({required ComposerInputMode inputMode}) =>
      AnalyticsSubmission.text(
        inputMode: switch (inputMode) {
          ComposerInputMode.typed => AnalyticsInputMode.typed,
          ComposerInputMode.voiceAssisted => AnalyticsInputMode.voiceAssisted,
        },
      );

  void _reportProductEvent({required ProductAnalyticsEvent event}) {
    unawaited(
      _productAnalyticsService
          .logEvent(event: event, occurredAtUtc: DateTime.now().toUtc())
          .then<void>((result) {
            if (result == AnalyticsDeliveryResult.failed && _productAnalyticsService.state.isActive) {
              logw("Failed to deliver new-session outcome analytics event");
            }
          })
          .catchError((Object error, StackTrace stackTrace) {
            logw("Failed to report new-session outcome analytics event", error, stackTrace);
          }),
    );
  }

  @disposeMethod
  Future<void> dispose() async {
    await _authStates.cancel();
    await _discarded.close();
  }
}
