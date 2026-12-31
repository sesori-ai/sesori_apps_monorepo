import "dart:async";

import "package:sesori_bridge/src/models/session_stop_source.dart";
import "package:sesori_bridge/src/repositories/models/session_abort_result.dart";
import "package:sesori_bridge/src/repositories/models/session_operation.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/services/session_abort_service.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_waiting_prompts.dart";
import "../../helpers/session_continuation_test_support.dart";

void main() {
  group("SessionAbortService", () {
    late _FakeSessionRepository sessionRepository;
    late SessionAbortService service;
    late SessionOperationDispatcher dispatcher;
    late RecordingSessionContinuations continuations;

    setUp(() {
      sessionRepository = _FakeSessionRepository();
      dispatcher = SessionOperationDispatcher(sessionRepository: sessionRepository);
      service = SessionAbortService(
        waitingPrompts: createTestWaitingPromptService(sessions: sessionRepository),
        continuations: continuations = RecordingSessionContinuations(),
        mutations: const UnusedContinuationMutations(),
        views: const PassThroughSessionViews(),
        sessionRepository: sessionRepository,
        dispatcher: dispatcher,
      );
    });

    tearDown(() async {
      await dispatcher.dispose();
      await service.dispose();
    });

    test("failed durable cancellation blocks Stop; a projection failure does not", () async {
      var stopped = false;
      sessionRepository.onAbort = ({required String sessionId}) async {
        expect(continuations.cancellations, [sessionId]);
        stopped = true;
      };
      continuations.cancellationError = StateError("fixture persistence failure");
      await expectLater(
        service.abortSession(
          sessionId: "session-1",
          subAgents: SessionAbortSubAgentPolicy.stop,
          useAtomicStop: false,
          source: SessionStopSource.clientRequest,
        ),
        throwsStateError,
      );
      expect(stopped, isFalse);
      continuations
        ..cancellationError = null
        ..changed = true;
      await service.abortSession(
        sessionId: "session-1",
        subAgents: SessionAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        source: SessionStopSource.clientRequest,
      );
      expect(stopped, isTrue);
    });

    test("keeps sub-agents resumable only for an account change", () async {
      for (final source in SessionStopSource.values) {
        await service.abortSession(
          sessionId: "session-1",
          subAgents: SessionAbortSubAgentPolicy.stop,
          useAtomicStop: true,
          source: source,
        );
      }
      expect(sessionRepository.resumable, [
        for (final source in SessionStopSource.values) source == SessionStopSource.agentAccountSwitch,
      ]);
    });

    test("announces the stop before the repository abort finishes", () async {
      final startedSessionIds = <String>[];
      final abortStarted = Completer<void>();
      sessionRepository.onAbort = ({required String sessionId}) async {
        abortStarted.complete();
        await sessionRepository.abortCompleter.future;
      };

      final startedSubscription = service.abortStartedSessions.listen(startedSessionIds.add);
      addTearDown(startedSubscription.cancel);

      final abortFuture = service.abortSession(
        sessionId: "session-1",
        subAgents: SessionAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        source: SessionStopSource.clientRequest,
      );
      await abortStarted.future;

      expect(startedSessionIds, equals(["session-1"]));

      sessionRepository.abortCompleter.complete();
      await abortFuture;
    });

    test("passes a failed repository abort through", () async {
      final startedSessionIds = <String>[];
      sessionRepository.onAbort = ({required String sessionId}) async {
        throw StateError("abort failed for $sessionId");
      };

      final startedSubscription = service.abortStartedSessions.listen(startedSessionIds.add);
      addTearDown(startedSubscription.cancel);

      await expectLater(
        service.abortSession(
          sessionId: "session-1",
          subAgents: SessionAbortSubAgentPolicy.stop,
          useAtomicStop: false,
          source: SessionStopSource.clientRequest,
        ),
        throwsA(isA<StateError>()),
      );

      expect(startedSessionIds, equals(["session-1"]));
    });

    test("returns a typed not-performed result", () async {
      sessionRepository.abortResult = const SessionAbortNotPerformed(
        refusal: SessionAbortNotPerformedRefusal(
          reason: SessionAbortRefusalReason.residentWorkCompletionUnknown,
        ),
      );

      expect(
        await service.abortSession(
          sessionId: "session-1",
          subAgents: SessionAbortSubAgentPolicy.confirm,
          useAtomicStop: true,
          source: SessionStopSource.clientRequest,
        ),
        sessionRepository.abortResult,
      );
    });

    test("passes a family resolution failure through", () async {
      final startedSessionIds = <String>[];
      sessionRepository.resolutionError = StateError("family unavailable");
      final startedSubscription = service.abortStartedSessions.listen(startedSessionIds.add);
      addTearDown(startedSubscription.cancel);

      await expectLater(
        service.abortSession(
          sessionId: "missing",
          subAgents: SessionAbortSubAgentPolicy.stop,
          useAtomicStop: false,
          source: SessionStopSource.clientRequest,
        ),
        throwsStateError,
      );

      expect(startedSessionIds, ["missing"]);
    });
  });
}

class _FakeSessionRepository() implements SessionRepository {
  final Completer<void> abortCompleter = Completer<void>();
  Future<void> Function({required String sessionId})? onAbort;
  Object? resolutionError;
  SessionAbortResult abortResult = const SessionAborted(workKept: false, subAgentsHandled: false);

  /// Whether each stop asked to keep the sub-agents resumable.
  final List<bool> resumable = [];

  @override
  Future<SessionAbortResult> abortSession({
    required String sessionId,
    required SessionAbortSubAgentPolicy subAgents,
    required bool subAgentsResumable,
    required bool useAtomicStop,
  }) async {
    resumable.add(subAgentsResumable);
    await onAbort?.call(sessionId: sessionId);
    return abortResult;
  }

  @override
  Future<SessionFamilyScope> resolveSessionFamily({
    required String sessionId,
    required SessionOperation operation,
  }) async {
    if (resolutionError case final error?) throw error;
    return (rootSessionId: sessionId, pluginId: "fake");
  }

  @override
  Future<void> ensurePluginRoutable({required String pluginId, required SessionOperation operation}) async {}

  @override
  Future<Session?> getCatalogSession({required String sessionId}) async => null;

  @override
  Future<SessionStatusResponse> getSessionStatuses() async => const SessionStatusResponse(statuses: {});

  @override
  Future<StoredSession> requireRoutableStoredSession({
    required String sessionId,
    required SessionOperation operation,
  }) async {
    throw StateError("No stored session configured for $sessionId");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
