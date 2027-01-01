import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/mappers/session_event_mapper.dart";
import "../repositories/models/normalized_bridge_event.dart";
import "../repositories/models/stored_session.dart";
import "../repositories/session_repository.dart";
import "../repositories/trackers/session_event_tracker.dart";
import "../runtime/plugin_runtime.dart";
import "session_prompt_service.dart";
import "session_view_service.dart";
import "turn_usage_analytics_service.dart";
import "waiting_prompt_service.dart";

typedef SourcedBridgeEvent = ({
  String pluginId,
  int generation,
  int projectionUpdatedAt,
  BridgeSseEvent event,
});
typedef NormalizedRuntimeEvent = ({int generation, BridgeSseEvent event});
typedef _ProjectedSession = ({StoredSession binding, bool inserted});

class SessionEventService({
  required final SessionRepository _sessionRepository,
  required final SessionPromptService _sessionPromptService,
  required final WaitingPromptService _waitingPrompts,
  required final SessionViewService _sessionViews,
  required final PluginRuntime _pluginRuntime,
  required final SessionEventMapper _eventMapper,
  required final SessionEventTracker _eventTracker,
  required final FailureReporter _failureReporter,
  required final TurnUsageAnalyticsService _turnUsageAnalytics,
}) {
  SourcedBridgeEvent captureSource({
    required String pluginId,
    required int generation,
    required BridgeSseEvent event,
  }) {
    return (
      pluginId: pluginId,
      generation: generation,
      projectionUpdatedAt: _sessionRepository.captureProjectionTimestamp(),
      event: event,
    );
  }

  Future<List<BridgeSseEvent>> normalize({
    required SourcedBridgeEvent source,
    required bool allowDuringStop,
  }) async {
    return await _normalizeGuarded(
      source: source,
      allowDuringStop: allowDuringStop,
      drainPending: true,
    );
  }

  Future<List<BridgeSseEvent>> _normalizeGuarded({
    required SourcedBridgeEvent source,
    required bool allowDuringStop,
    required bool drainPending,
  }) async {
    if (!isCurrentEvent(
      pluginId: source.pluginId,
      generation: source.generation,
      allowDuringStop: allowDuringStop,
    )) {
      return const [];
    }
    try {
      return await _normalize(
        source: source,
        allowDuringStop: allowDuringStop,
        drainPending: drainPending,
      );
    } on Object catch (error, stackTrace) {
      if (_isSessionPayloadEvent(source.event) &&
          !isCurrentGeneration(pluginId: source.pluginId, generation: source.generation)) {
        return const [];
      }
      if (!isCurrentEvent(
        pluginId: source.pluginId,
        generation: source.generation,
        allowDuringStop: allowDuringStop,
      )) {
        return const [];
      }
      Log.w("[sse] failed to normalize ${source.event.runtimeType}", error, stackTrace);
      try {
        await _failureReporter.recordFailure(
          error: error,
          stackTrace: stackTrace,
          uniqueIdentifier: "bridge.sse.session_event",
          fatal: false,
          reason: "failed to normalize plugin SSE event",
          information: [source.pluginId, source.event.runtimeType],
        );
      } on Object catch (reportError, reportStackTrace) {
        Log.w("[sse] failed to report normalization failure", reportError, reportStackTrace);
      }
      return const [];
    }
  }

  bool isCurrentGeneration({required String pluginId, required int generation}) {
    return _pluginRuntime.isCurrentGeneration(pluginId: pluginId, generation: generation);
  }

  bool isCurrentEvent({
    required String pluginId,
    required int generation,
    required bool allowDuringStop,
  }) {
    return _pluginRuntime.isCurrentEvent(
      pluginId: pluginId,
      generation: generation,
      allowDuringStop: allowDuringStop,
    );
  }

  Future<List<BridgeSseEvent>> _normalize({
    required SourcedBridgeEvent source,
    required bool allowDuringStop,
    required bool drainPending,
  }) async {
    if (source.event is BridgeSseSessionDeleted) return const [];
    if (source.event case BridgeSseTurnUsage(:final usage)) {
      unawaited(
        _turnUsageAnalytics.record(
          pluginId: source.pluginId,
          usage: usage,
          endedAt: DateTime.fromMillisecondsSinceEpoch(source.projectionUpdatedAt),
        ),
      );
      return const [];
    }

    final observed = _eventMapper.sessionInfo(event: source.event);
    if (observed == null) {
      final translated = await _translate(source: source, allowDuringStop: allowDuringStop);
      if (translated case BridgeSseSessionIdle(:final sessionID)
          when isCurrentGeneration(pluginId: source.pluginId, generation: source.generation)) {
        Session? session;
        try {
          session = await _sessionRepository.recordSessionCompletion(
            sessionId: sessionID,
            pluginId: source.pluginId,
            generation: source.generation,
            completedAt: source.projectionUpdatedAt,
          );
        } on Object catch (error, stackTrace) {
          // Recency persistence must not hide the terminal status from clients.
          Log.w("Failed to persist turn completion for session $sessionID", error, stackTrace);
        }
        if (!isCurrentEvent(
          pluginId: source.pluginId,
          generation: source.generation,
          allowDuringStop: allowDuringStop,
        )) {
          return const [];
        }
        return [
          if (session != null)
            BridgeSseSessionUpdated(info: (await _sessionViews.enrich(session: session)).toJson(), titleChanged: false),
          translated,
        ];
      }
      return [?translated];
    }
    if (!isCurrentGeneration(pluginId: source.pluginId, generation: source.generation)) {
      return const [];
    }

    final projection = await _projectSession(source: source, observed: observed);
    if (projection == null) return const [];
    final normalized = await _translate(source: source, allowDuringStop: allowDuringStop);
    final output = <BridgeSseEvent>[
      if (projection.inserted && source.event is! BridgeSseSessionCreated)
        ?await _createdEvent(sessionId: projection.binding.id),
      ?normalized,
    ];
    if (drainPending) {
      output.addAll(
        (await _drainPendingForBinding(
          pluginId: source.pluginId,
          backendSessionId: observed.id,
        )).map((event) => event.event),
      );
    }
    return output;
  }

  Future<List<NormalizedRuntimeEvent>> handleBindingsCommitted({required SessionBindingsCommitted commit}) async {
    final output = <NormalizedRuntimeEvent>[];
    for (final backendSessionId in commit.backendSessionIds) {
      final pendingRoot = _eventTracker.takeRoot(
        pluginId: commit.pluginId,
        backendSessionId: backendSessionId,
      );
      // A replacement's session already exists for clients, so its new
      // harness session's `session.created` announces nothing.
      if (pendingRoot != null &&
          commit.kind != SessionBindingCommitKind.sessionReplacement &&
          isCurrentGeneration(
            pluginId: pendingRoot.pluginId,
            generation: pendingRoot.generation,
          )) {
        final binding = await _sessionRepository.getStoredSessionByBackendId(
          pluginId: commit.pluginId,
          backendSessionId: backendSessionId,
        );
        final catalog = binding == null ? null : await _catalogSessionById(sessionId: binding.id);
        if (catalog != null &&
            isCurrentGeneration(
              pluginId: pendingRoot.pluginId,
              generation: pendingRoot.generation,
            )) {
          output.add((
            generation: pendingRoot.generation,
            event: BridgeSseSessionCreated(info: catalog.toJson()),
          ));
        }
      }
      output.addAll(
        await _drainPendingForBinding(
          pluginId: commit.pluginId,
          backendSessionId: backendSessionId,
        ),
      );
    }
    if (commit.kind == SessionBindingCommitKind.sessionCreation &&
        isCurrentGeneration(
          pluginId: commit.pluginId,
          generation: commit.generation,
        )) {
      output.add((generation: commit.generation, event: const BridgeSseProjectUpdated()));
    }
    return output;
  }

  /// The value delivered to consumers for an event that passed identity,
  /// enrichment, publication and generation checks.
  NormalizedBridgeEvent toNormalized({required BridgeSseEvent event}) => switch (_eventMapper.normalize(event: event)) {
    NormalizedTerminalHandoff(:final payload) => NormalizedTerminalHandoff(payload: _observeBusy(payload: payload)),
    final NormalizedBridgePayload payload => _observeBusy(payload: payload),
  };

  /// Gives a delivered busy or retry status the time its session went busy,
  /// and records a delivered idle so the next busy run is timed from its start.
  /// Also names the command a delivered user turn or queued prompt runs,
  /// from the sends this bridge registered.
  NormalizedBridgePayload _observeBusy({required NormalizedBridgePayload payload}) {
    switch (payload) {
      case NormalizedStatusEvent(:final sessionId, :final status):
        return NormalizedStatusEvent(
          sessionId: sessionId,
          status: _sessionRepository.stampLiveStatus(sessionId: sessionId, status: status),
        );
      case NormalizedOtherEvent(event: BridgeSseSessionIdle(:final sessionID)):
        _sessionRepository.markSessionIdle(sessionId: sessionID);
        return payload;
      case NormalizedMessageEvent(:final message):
        _waitingPrompts.observeMessage(message: message);
        return NormalizedMessageEvent(message: _sessionRepository.stampLiveMessage(message: message));
      case NormalizedQueuedPromptsEvent(:final sessionId, :final prompts):
        unawaited(_waitingPrompts.removeRead(sessionId: sessionId));
        return NormalizedQueuedPromptsEvent(
          sessionId: sessionId,
          prompts: _sessionRepository.stampQueuedPrompts(sessionId: sessionId, prompts: prompts),
        );
      case NormalizedQuotaInterruptionEvent() || NormalizedOtherEvent():
        return payload;
    }
  }

  Future<bool> canPublish({required BridgeSseEvent event}) async {
    if (event is! BridgeSseSessionCreated && event is! BridgeSseSessionUpdated) return true;
    final session = _eventMapper.sessionInfo(event: event);
    if (session == null || await _sessionRepository.getStoredSession(sessionId: session.id) == null) return false;
    return !await _sessionRepository.isSessionTombstoned(sessionId: session.id);
  }

  Future<_ProjectedSession?> _projectSession({
    required SourcedBridgeEvent source,
    required Session observed,
  }) async {
    final existing = await _sessionRepository.getStoredSessionByBackendId(
      pluginId: source.pluginId,
      backendSessionId: observed.id,
    );
    if (!isCurrentGeneration(pluginId: source.pluginId, generation: source.generation)) return null;
    final backendParentId = observed.parentID;
    if (existing != null) {
      if (backendParentId != null) {
        final parent = await _sessionRepository.getStoredSessionByBackendId(
          pluginId: source.pluginId,
          backendSessionId: backendParentId,
        );
        if (!isCurrentGeneration(pluginId: source.pluginId, generation: source.generation)) return null;
        if (parent == null || existing.parentSessionId != parent.id) return null;
      } else if (existing.parentSessionId != null) {
        return null;
      }
      final binding = await _sessionRepository.updateObservedSessionProjection(
        pluginId: source.pluginId,
        generation: source.generation,
        observed: observed,
        updateCatalogTitle: switch (source.event) {
          BridgeSseSessionCreated() => true,
          BridgeSseSessionUpdated(:final titleChanged) => titleChanged || observed.title != null,
          BridgeSseTerminalHandoff() ||
          BridgeSseServerConnected() ||
          BridgeSseServerHeartbeat() ||
          BridgeSseServerInstanceDisposed() ||
          BridgeSseGlobalDisposed() ||
          BridgeSseWeeklyAllowanceChanged() ||
          BridgeSseTurnUsage() ||
          BridgeSseCommandCatalogUpdated() ||
          BridgeSseSessionOptionsChanged() ||
          BridgeSseSessionQuotaBlocked() ||
          BridgeSseSessionEditsAutoAcceptedChanged() ||
          BridgeSseSessionPromptDefaultsChanged() ||
          BridgeSseSessionDeleted() ||
          BridgeSseSessionError() ||
          BridgeSseSessionSignInFailed() ||
          BridgeSseFormDeclined() ||
          BridgeSseSessionCompacted() ||
          BridgeSseSessionHistoryIncomplete() ||
          BridgeSsePromptSettled() ||
          BridgeSseSessionStatus() ||
          BridgeSseSessionIdle() ||
          BridgeSseCommandExecuted() ||
          BridgeSseQueuedPromptsUpdated() ||
          BridgeSseMessageUpdated() ||
          BridgeSseMessageRemoved() ||
          BridgeSseMessagePartUpdated() ||
          BridgeSseMessagePartDelta() ||
          BridgeSseMessagePartRemoved() ||
          BridgeSsePermissionAsked() ||
          BridgeSsePermissionReplied() ||
          BridgeSsePermissionUpdated() ||
          BridgeSseQuestionAsked() ||
          BridgeSseQuestionReplied() ||
          BridgeSseQuestionRejected() ||
          BridgeSseTodoUpdated() ||
          BridgeSseProjectUpdated() ||
          BridgeSseVcsBranchUpdated() ||
          BridgeSseFileEdited() ||
          BridgeSseInstallationUpdateAvailable() ||
          BridgeSseTuiToastShow() => observed.title != null,
        },
        projectionUpdatedAt: source.projectionUpdatedAt,
      );
      if (!isCurrentGeneration(pluginId: source.pluginId, generation: source.generation)) return null;
      return binding == null ? null : (binding: binding, inserted: false);
    }
    if (backendParentId == null) {
      if (source.event is BridgeSseSessionCreated) {
        _warnIfEvicted(
          evicted: _eventTracker.addRoot(
            event: PendingSessionEvent(
              pluginId: source.pluginId,
              generation: source.generation,
              event: source.event,
              session: observed,
              projectionUpdatedAt: source.projectionUpdatedAt,
            ),
          ),
        );
      } else {
        final pendingGeneration = _eventTracker.pendingBindingGeneration(
          pluginId: source.pluginId,
          backendSessionId: observed.id,
        );
        if (pendingGeneration == source.generation) {
          _warnIfEvicted(
            evicted: _eventTracker.addTranslation(
              event: PendingTranslationEvent(
                pluginId: source.pluginId,
                generation: source.generation,
                event: source.event,
                backendSessionId: observed.id,
                projectionUpdatedAt: source.projectionUpdatedAt,
              ),
            ),
          );
        } else if (pendingGeneration != null) {
          _warnIfEvicted(
            evicted: _eventTracker.addRoot(
              event: PendingSessionEvent(
                pluginId: source.pluginId,
                generation: source.generation,
                event: source.event,
                session: observed,
                projectionUpdatedAt: source.projectionUpdatedAt,
              ),
            ),
          );
          _warnIfEvicted(
            evicted: _eventTracker.addTranslation(
              event: PendingTranslationEvent(
                pluginId: source.pluginId,
                generation: source.generation,
                event: source.event,
                backendSessionId: observed.id,
                projectionUpdatedAt: source.projectionUpdatedAt,
              ),
            ),
          );
        }
      }
      return null;
    }

    final parent = await _sessionRepository.getStoredSessionByBackendId(
      pluginId: source.pluginId,
      backendSessionId: backendParentId,
    );
    if (!isCurrentGeneration(pluginId: source.pluginId, generation: source.generation)) return null;
    if (parent == null) {
      _warnIfEvicted(
        evicted: _eventTracker.addChild(
          event: PendingSessionEvent(
            pluginId: source.pluginId,
            generation: source.generation,
            event: source.event,
            session: observed,
            projectionUpdatedAt: source.projectionUpdatedAt,
          ),
        ),
      );
      return null;
    }
    final binding = await _sessionRepository.insertObservedChild(
      pluginId: source.pluginId,
      generation: source.generation,
      observed: observed,
      parent: parent,
      projectionUpdatedAt: source.projectionUpdatedAt,
    );
    if (!isCurrentGeneration(pluginId: source.pluginId, generation: source.generation)) return null;
    return binding == null ? null : (binding: binding, inserted: true);
  }

  Future<List<NormalizedRuntimeEvent>> _drainPendingForBinding({
    required String pluginId,
    required String backendSessionId,
  }) async {
    final output = <NormalizedRuntimeEvent>[];
    final readyBindings = {
      (pluginId: pluginId, backendSessionId: backendSessionId),
    };
    while (true) {
      final pending = _eventTracker.takeNextReady(readyBindings: readyBindings);
      if (pending == null) break;
      final normalized = await _normalizeGuarded(
        source: (
          pluginId: pending.pluginId,
          generation: pending.generation,
          projectionUpdatedAt: pending.projectionUpdatedAt,
          event: pending.event,
        ),
        allowDuringStop: false,
        drainPending: false,
      );
      output.addAll([
        for (final event in normalized) (generation: pending.generation, event: event),
      ]);
      if (pending is PendingSessionEvent) {
        final binding = await _sessionRepository.getStoredSessionByBackendId(
          pluginId: pending.pluginId,
          backendSessionId: pending.session.id,
        );
        if (binding != null) {
          readyBindings.add((
            pluginId: pending.pluginId,
            backendSessionId: pending.session.id,
          ));
        }
      }
    }
    return output;
  }

  /// The sessions a permission or question event names, or null for any
  /// other event.
  static ({String sessionID, String? displaySessionId})? _interactionSessions({required BridgeSseEvent event}) =>
      switch (event) {
        BridgeSseTerminalHandoff(:final event) => _interactionSessions(event: event),
        BridgeSsePermissionAsked(:final sessionID, :final displaySessionId) ||
        BridgeSsePermissionReplied(:final sessionID, :final displaySessionId) ||
        BridgeSseQuestionAsked(:final sessionID, :final displaySessionId) ||
        BridgeSseQuestionReplied(:final sessionID, :final displaySessionId) ||
        BridgeSseQuestionRejected(:final sessionID, :final displaySessionId) => (
          sessionID: sessionID,
          displaySessionId: displaySessionId,
        ),
        BridgeSseServerConnected() ||
        BridgeSseServerHeartbeat() ||
        BridgeSseServerInstanceDisposed() ||
        BridgeSseGlobalDisposed() ||
        BridgeSseCommandCatalogUpdated() ||
        BridgeSseSessionCreated() ||
        BridgeSseSessionUpdated() ||
        BridgeSseSessionOptionsChanged() ||
        BridgeSseSessionQuotaBlocked() ||
        BridgeSseWeeklyAllowanceChanged() ||
        BridgeSseTurnUsage() ||
        BridgeSseSessionPromptDefaultsChanged() ||
        BridgeSseSessionEditsAutoAcceptedChanged() ||
        BridgeSseSessionDeleted() ||
        BridgeSseSessionError() ||
        BridgeSseSessionSignInFailed() ||
        BridgeSseFormDeclined() ||
        BridgeSseSessionCompacted() ||
        BridgeSseSessionHistoryIncomplete() ||
        BridgeSsePromptSettled() ||
        BridgeSseSessionStatus() ||
        BridgeSseSessionIdle() ||
        BridgeSseCommandExecuted() ||
        BridgeSseQueuedPromptsUpdated() ||
        BridgeSseMessageUpdated() ||
        BridgeSseMessageRemoved() ||
        BridgeSseMessagePartUpdated() ||
        BridgeSseMessagePartDelta() ||
        BridgeSseMessagePartRemoved() ||
        BridgeSsePermissionUpdated() ||
        BridgeSseTodoUpdated() ||
        BridgeSseProjectUpdated() ||
        BridgeSseVcsBranchUpdated() ||
        BridgeSseFileEdited() ||
        BridgeSseInstallationUpdateAvailable() ||
        BridgeSseTuiToastShow() => null,
      };

  void _warnIfEvicted({required PendingTrackedEvent? evicted}) {
    if (evicted == null) return;
    Log.w(
      "Dropping pending session event ${evicted.pluginId}/${evicted.backendSessionId}: "
      "the ${_eventTracker.maxPendingEntriesPerPlugin}-event ancestry buffer is full",
    );
  }

  Future<BridgeSseEvent?> _translate({
    required SourcedBridgeEvent source,
    required bool allowDuringStop,
  }) async {
    final backendSessionIds = _eventMapper.backendSessionIds(event: source.event);
    // Optional references are looked up in the same read but never gate
    // delivery: an unbound one is translated to null instead of parking or
    // dropping the event that merely mentions it.
    final optionalBackendSessionIds = _eventMapper.optionalBackendSessionIds(event: source.event);
    final bindings = await _sessionRepository.getSessionIdsByBackendIds(
      pluginId: source.pluginId,
      backendSessionIds: {...backendSessionIds, ...optionalBackendSessionIds}.toList(growable: false),
    );
    if (!isCurrentEvent(
      pluginId: source.pluginId,
      generation: source.generation,
      allowDuringStop: allowDuringStop,
    )) {
      return null;
    }
    var resolvedBindings = bindings;
    final missingBackendSessionIds = backendSessionIds.where((id) => !bindings.containsKey(id)).toList();
    if (missingBackendSessionIds.isNotEmpty) {
      if (missingBackendSessionIds.every(
        (id) => _eventTracker.isBindingPending(
          pluginId: source.pluginId,
          generation: source.generation,
          backendSessionId: id,
        ),
      )) {
        _warnIfEvicted(
          evicted: _eventTracker.addTranslation(
            event: PendingTranslationEvent(
              pluginId: source.pluginId,
              generation: source.generation,
              event: source.event,
              backendSessionId: missingBackendSessionIds.first,
              projectionUpdatedAt: source.projectionUpdatedAt,
            ),
          ),
        );
        return null;
      }
      final interaction = _interactionSessions(event: source.event);
      switch (interaction) {
        // A sub-agent's permission or question names a child session the
        // bridge never bound. It still blocks the turn, so deliver it under
        // its bound display root: YOLO then applies through the root, clients
        // see it there, and the reply reaches the request by its ID.
        case (:final sessionID, displaySessionId: final displayId?)
            when missingBackendSessionIds.length == 1 && missingBackendSessionIds.single == sessionID:
          if (await _sessionRepository.isBackendSessionTombstoned(
            pluginId: source.pluginId,
            backendSessionId: sessionID,
          )) {
            Log.w("[sse] dropping ${source.event.runtimeType}: its session $sessionID was deleted");
            return null;
          }
          if (bindings[displayId] case final displaySessionId?) {
            Log.w(
              "[sse] ${source.event.runtimeType} names unbound session $sessionID; "
              "delivering it under its display root $displayId",
            );
            resolvedBindings = {...bindings, sessionID: displaySessionId};
          }
        case _:
          break;
      }
      if (identical(resolvedBindings, bindings)) {
        if (interaction != null) {
          Log.w(
            "[sse] dropping ${source.event.runtimeType} of plugin ${source.pluginId}: "
            "sessions $missingBackendSessionIds are not bound",
          );
        }
        return null;
      }
    }
    final translated = _eventMapper.map(event: source.event, sessionIdsByBackendId: resolvedBindings);
    if (!isCurrentEvent(
      pluginId: source.pluginId,
      generation: source.generation,
      allowDuringStop: allowDuringStop,
    )) {
      return null;
    }
    if (translated == null) return null;

    final translatedSession = _eventMapper.sessionInfo(event: translated);
    return await switch (translated) {
      BridgeSseSessionPromptDefaultsChanged(
        :final sessionID,
        :final agent,
        model: final pluginModel,
      ) =>
        () async {
          final model = switch (pluginModel) {
            PluginAgentModel(:final providerID, :final modelID, :final variant) => AgentModel(
              providerID: providerID,
              modelID: modelID,
              variant: variant,
            ),
            null => null,
          };
          // Clients hear about it from SessionPromptService, which publishes
          // the stored defaults including the session's fast mode.
          await _sessionPromptService.recordBackendPromptDefaults(
            sessionId: sessionID,
            agent: agent,
            agentModel: model,
            isCurrentSource: () => isCurrentEvent(
              pluginId: source.pluginId,
              generation: source.generation,
              allowDuringStop: allowDuringStop,
            ),
          );
          return translated;
        }(),
      BridgeSseSessionCreated() => switch (translatedSession) {
        final session? => switch (await _catalogSession(session: session)) {
          final catalogSession? => BridgeSseSessionCreated(info: catalogSession.toJson()),
          null => null,
        },
        null => null,
      },
      BridgeSseSessionUpdated(:final titleChanged) => switch (translatedSession) {
        final session? => await _enrichUpdatedSession(
          source: source,
          session: session,
          titleChanged: titleChanged,
          allowDuringStop: allowDuringStop,
        ),
        null => null,
      },
      BridgeSseTerminalHandoff() ||
      BridgeSseServerConnected() ||
      BridgeSseServerHeartbeat() ||
      BridgeSseServerInstanceDisposed() ||
      BridgeSseGlobalDisposed() ||
      BridgeSseWeeklyAllowanceChanged() ||
      BridgeSseTurnUsage() ||
      BridgeSseCommandCatalogUpdated() ||
      BridgeSseSessionOptionsChanged() ||
      BridgeSseSessionQuotaBlocked() ||
      BridgeSseSessionEditsAutoAcceptedChanged() ||
      BridgeSseSessionDeleted() ||
      BridgeSseSessionError() ||
      BridgeSseSessionSignInFailed() ||
      BridgeSseFormDeclined() ||
      BridgeSseSessionCompacted() ||
      BridgeSseSessionHistoryIncomplete() ||
      BridgeSsePromptSettled() ||
      BridgeSseSessionStatus() ||
      BridgeSseSessionIdle() ||
      BridgeSseCommandExecuted() ||
      BridgeSseQueuedPromptsUpdated() ||
      BridgeSseMessageUpdated() ||
      BridgeSseMessageRemoved() ||
      BridgeSseMessagePartUpdated() ||
      BridgeSseMessagePartDelta() ||
      BridgeSseMessagePartRemoved() ||
      BridgeSsePermissionAsked() ||
      BridgeSsePermissionReplied() ||
      BridgeSsePermissionUpdated() ||
      BridgeSseQuestionAsked() ||
      BridgeSseQuestionReplied() ||
      BridgeSseQuestionRejected() ||
      BridgeSseTodoUpdated() ||
      BridgeSseProjectUpdated() ||
      BridgeSseVcsBranchUpdated() ||
      BridgeSseFileEdited() ||
      BridgeSseInstallationUpdateAvailable() ||
      BridgeSseTuiToastShow() => translated,
    };
  }

  Future<BridgeSseEvent?> _enrichUpdatedSession({
    required SourcedBridgeEvent source,
    required Session session,
    required bool titleChanged,
    required bool allowDuringStop,
  }) async {
    if (!isCurrentEvent(
      pluginId: source.pluginId,
      generation: source.generation,
      allowDuringStop: allowDuringStop,
    )) {
      return null;
    }
    final catalogSession = await _catalogSessionById(sessionId: session.id);
    if (!isCurrentEvent(
      pluginId: source.pluginId,
      generation: source.generation,
      allowDuringStop: allowDuringStop,
    )) {
      return null;
    }
    if (catalogSession == null) return null;
    return BridgeSseSessionUpdated(info: catalogSession.toJson(), titleChanged: titleChanged);
  }

  Future<Session?> _catalogSession({required Session session}) {
    return _catalogSessionById(
      sessionId: session.id,
    );
  }

  Future<Session?> _catalogSessionById({required String sessionId}) async {
    final session = await _sessionRepository.getCatalogSession(sessionId: sessionId);
    return session == null ? null : await _sessionViews.enrich(session: session);
  }

  Future<BridgeSseEvent?> _createdEvent({required String sessionId}) async {
    final session = await _catalogSessionById(sessionId: sessionId);
    return session == null ? null : BridgeSseSessionCreated(info: session.toJson());
  }

  bool _isSessionPayloadEvent(BridgeSseEvent event) {
    return switch (event) {
      BridgeSseTerminalHandoff(:final event) => _isSessionPayloadEvent(event),
      BridgeSseSessionCreated() || BridgeSseSessionUpdated() || BridgeSseSessionDeleted() => true,
      BridgeSseServerConnected() ||
      BridgeSseServerHeartbeat() ||
      BridgeSseServerInstanceDisposed() ||
      BridgeSseGlobalDisposed() ||
      BridgeSseWeeklyAllowanceChanged() ||
      BridgeSseTurnUsage() ||
      BridgeSseCommandCatalogUpdated() ||
      BridgeSseSessionOptionsChanged() ||
      BridgeSseSessionQuotaBlocked() ||
      BridgeSseSessionEditsAutoAcceptedChanged() ||
      BridgeSseSessionPromptDefaultsChanged() ||
      BridgeSseSessionError() ||
      BridgeSseSessionSignInFailed() ||
      BridgeSseFormDeclined() ||
      BridgeSseSessionCompacted() ||
      BridgeSseSessionHistoryIncomplete() ||
      BridgeSsePromptSettled() ||
      BridgeSseSessionStatus() ||
      BridgeSseSessionIdle() ||
      BridgeSseCommandExecuted() ||
      BridgeSseQueuedPromptsUpdated() ||
      BridgeSseMessageUpdated() ||
      BridgeSseMessageRemoved() ||
      BridgeSseMessagePartUpdated() ||
      BridgeSseMessagePartDelta() ||
      BridgeSseMessagePartRemoved() ||
      BridgeSsePermissionAsked() ||
      BridgeSsePermissionReplied() ||
      BridgeSsePermissionUpdated() ||
      BridgeSseQuestionAsked() ||
      BridgeSseQuestionReplied() ||
      BridgeSseQuestionRejected() ||
      BridgeSseTodoUpdated() ||
      BridgeSseProjectUpdated() ||
      BridgeSseVcsBranchUpdated() ||
      BridgeSseFileEdited() ||
      BridgeSseInstallationUpdateAvailable() ||
      BridgeSseTuiToastShow() => false,
    };
  }
}
