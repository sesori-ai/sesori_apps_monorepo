import "dart:async";

import "package:sesori_bridge/src/repositories/mappers/session_event_mapper.dart";
import "package:sesori_bridge/src/repositories/models/normalized_bridge_event.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/services/session_event_dispatcher.dart";
import "package:sesori_bridge/src/services/session_event_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("drops a delayed created event when its binding is deleted before publication", () async {
    final normalizeGate = Completer<void>();
    final service = _GatedSessionEventService(normalizeGate: normalizeGate.future);
    final dispatcher = SessionEventDispatcher(sessionEventService: service);
    final outputFuture = dispatcher.events.take(1).toList();
    final source = service.captureSource(
      pluginId: "plugin",
      generation: 1,
      event: const BridgeSseSessionCreated(
        info: {
          "id": "stable-root",
          "pluginId": "plugin",
          "projectID": "project",
          "directory": "/repo",
          "parentID": null,
          "title": "stale",
          "time": null,
          "promptDefaults": null,
        },
      ),
    );

    final createdDispatch = dispatcher.dispatchPluginEvent(
      source: source,
      allowDuringStop: false,
      terminalHandoffConsumed: null,
    );
    service.createdIsPublishable = false;
    const deletedSession = Session(
      approvalOverride: null,
      autoContinuation: null,
      id: "stable-root",
      pluginId: "plugin",
      projectID: "project",
      directory: "/repo",
      parentID: null,
      title: "stale",
      time: null,
      promptDefaults: null,
      lastUserActivityAt: null,
      branchName: null,
      pinOrder: null,
      scheduledTask: null,
      interruption: null,
      forkedFrom: null,
      accountId: null,
    );
    final deletedDispatch = dispatcher.dispatchLocalEvent(
      source: (
        pluginId: deletedSession.pluginId,
        events: [BridgeSseSessionDeleted(info: deletedSession.toJson())],
      ),
    );
    normalizeGate.complete();

    await Future.wait([createdDispatch, deletedDispatch]);
    final output = await outputFuture;
    expect(output.single.pluginId, "plugin");
    expect((output.single.event as NormalizedOtherEvent).event, isA<BridgeSseSessionDeleted>());
    await dispatcher.dispose();
  });

  test("maps a local title update to session.updated with titleChanged", () async {
    final service = _GatedSessionEventService(normalizeGate: Future<void>.value());
    final dispatcher = SessionEventDispatcher(sessionEventService: service);
    final outputFuture = dispatcher.events.first;
    const session = Session(
      approvalOverride: null,
      autoContinuation: null,
      id: "stable-root",
      pluginId: "plugin",
      projectID: "project",
      directory: "/repo",
      parentID: null,
      title: "Generated title",
      time: null,
      promptDefaults: null,
      lastUserActivityAt: null,
      branchName: null,
      pinOrder: null,
      scheduledTask: null,
      interruption: null,
      forkedFrom: null,
      accountId: null,
    );

    await dispatcher.dispatchLocalEvent(
      source: (
        pluginId: session.pluginId,
        events: [BridgeSseSessionUpdated(info: session.toJson(), titleChanged: true)],
      ),
    );

    final output = await outputFuture;
    expect(output.pluginId, "plugin");
    expect(
      (output.event as NormalizedOtherEvent).event,
      isA<BridgeSseSessionUpdated>()
          .having((event) => event.titleChanged, "titleChanged", isTrue)
          .having((event) => event.info, "info", session.toJson()),
    );
    await dispatcher.dispose();
  });

  test("from a shutdown on, only messages and their parts pass", () async {
    final service = _GatedSessionEventService(normalizeGate: Future<void>.value());
    final dispatcher = SessionEventDispatcher(sessionEventService: service);
    final output = <NormalizedSourcedBridgeEvent>[];
    final subscription = dispatcher.events.listen(output.add);

    dispatcher.beginShutdown();
    for (final event in const [
      BridgeSseMessagePartUpdated(
        part: PluginMessagePart.text(id: "p1", sessionID: "s1", messageID: "m1", text: "The first half"),
      ),
      BridgeSseMessageUpdated(
        info: PluginMessage.error(
          id: "m2",
          sessionID: "s1",
          agent: null,
          modelID: null,
          providerID: null,
          variant: null,
          kind: PluginErrorKind.failure,
          errorName: "aborted",
          errorMessage: "This operation was aborted",
          time: null,
        ),
      ),
      BridgeSseSessionIdle(sessionID: "s1"),
      BridgeSseSessionError(sessionID: "s1"),
      BridgeSseMessageRemoved(sessionID: "s1", messageID: "m0", isUnreadNotice: false),
    ]) {
      await dispatcher.dispatchPluginEvent(
        source: service.captureSource(pluginId: "plugin", generation: 1, event: event),
        allowDuringStop: false,
        terminalHandoffConsumed: null,
      );
    }

    await pumpEventQueue();
    expect(output.map((item) => (item.event as NormalizedOtherEvent).event.runtimeType), [
      BridgeSseMessagePartUpdated,
      BridgeSseMessageRemoved,
    ]);
    await subscription.cancel();
    await dispatcher.dispose();
  });

  test("is settled once an event that waited for its normalization reached the listeners", () async {
    final gate = Completer<void>();
    final service = _GatedSessionEventService(normalizeGate: gate.future);
    final dispatcher = SessionEventDispatcher(sessionEventService: service);
    final output = <NormalizedSourcedBridgeEvent>[];
    final subscription = dispatcher.events.listen(output.add);
    unawaited(
      dispatcher.dispatchPluginEvent(
        source: service.captureSource(
          pluginId: "plugin",
          generation: 1,
          event: const BridgeSseSessionIdle(sessionID: "s1"),
        ),
        allowDuringStop: true,
        terminalHandoffConsumed: null,
      ),
    );
    int? seenWhenSettled;
    final settled = dispatcher.settled(pluginId: "plugin").then((_) => seenWhenSettled = output.length);
    await pumpEventQueue();
    expect(seenWhenSettled, isNull);
    gate.complete();
    await settled;
    expect(seenWhenSettled, 1);
    await subscription.cancel();
    await dispatcher.dispose();
  });

  test("drops normalized output after its captured generation is replaced", () async {
    final normalizeGate = Completer<void>();
    final service = _GatedSessionEventService(normalizeGate: normalizeGate.future);
    final dispatcher = SessionEventDispatcher(sessionEventService: service);
    final output = <NormalizedSourcedBridgeEvent>[];
    final subscription = dispatcher.events.listen(output.add);
    final source = service.captureSource(
      pluginId: "plugin",
      generation: 1,
      event: const BridgeSsePermissionAsked(
        requestID: "permission",
        sessionID: "session",
        displaySessionId: "session",
        tool: "read",
        description: "read a file",
        allowAlways: true,
      ),
    );

    final dispatch = dispatcher.dispatchPluginEvent(
      source: source,
      allowDuringStop: false,
      terminalHandoffConsumed: null,
    );
    service.generationCurrent = false;
    normalizeGate.complete();
    await dispatch;

    expect(output, isEmpty);
    await subscription.cancel();
    await dispatcher.dispose();
  });

  test("forwards stop authorization and handoff consumption with the final normalized event", () async {
    final service = _GatedSessionEventService(normalizeGate: Future<void>.value())..generationCurrent = false;
    final dispatcher = SessionEventDispatcher(sessionEventService: service);
    final outputFuture = dispatcher.events.first;
    final consumed = Completer<void>();
    final source = service.captureSource(
      pluginId: "plugin",
      generation: 1,
      event: const BridgeSseTerminalHandoff(
        event: BridgeSseProjectUpdated(),
      ),
    );

    await dispatcher.dispatchPluginEvent(
      source: source,
      allowDuringStop: true,
      terminalHandoffConsumed: consumed,
    );

    final output = await outputFuture;
    expect(output.allowDuringStop, isTrue);
    expect(output.terminalHandoffConsumed, same(consumed));
    await dispatcher.dispose();
  });

  test("skips a stale replay without dropping later current output", () async {
    final service = _GatedSessionEventService(normalizeGate: Future<void>.value())
      ..currentGeneration = 2
      ..bindingOutputs = const [
        (
          generation: 1,
          event: BridgeSsePermissionAsked(
            requestID: "stale",
            sessionID: "session",
            displaySessionId: "session",
            tool: "read",
            description: "stale",
            allowAlways: true,
          ),
        ),
        (
          generation: 2,
          event: BridgeSsePermissionAsked(
            requestID: "current",
            sessionID: "session",
            displaySessionId: "session",
            tool: "read",
            description: "current",
            allowAlways: true,
          ),
        ),
      ];
    final dispatcher = SessionEventDispatcher(sessionEventService: service);
    final outputFuture = dispatcher.events.take(1).toList();

    await dispatcher.dispatchBindingsCommitted(
      commit: (
        pluginId: "plugin",
        projectId: "project",
        generation: 2,
        kind: SessionBindingCommitKind.catalogSync,
        backendSessionIds: const ["session"],
      ),
    );

    final output = await outputFuture;
    expect(((output.single.event as NormalizedOtherEvent).event as BridgeSsePermissionAsked).requestID, "current");
    expect(output.single.generation, 2);
    await dispatcher.dispose();
  });

  test("dispose drains accepted dispatches and drops later work without throwing", () async {
    final normalizeGate = Completer<void>();
    final service = _GatedSessionEventService(normalizeGate: normalizeGate.future);
    final dispatcher = SessionEventDispatcher(sessionEventService: service);
    final source = service.captureSource(
      pluginId: "plugin",
      generation: 1,
      event: const BridgeSseProjectUpdated(),
    );
    final dispatch = dispatcher.dispatchPluginEvent(
      source: source,
      allowDuringStop: false,
      terminalHandoffConsumed: null,
    );
    var disposed = false;
    final dispose = dispatcher.dispose().then((_) => disposed = true);

    await Future<void>.delayed(Duration.zero);
    expect(disposed, isFalse);
    // Late work is dropped, not thrown: its callers fire and forget it.
    await expectLater(
      dispatcher.dispatchLocalEvent(
        source: (pluginId: "plugin", events: const [BridgeSseProjectUpdated()]),
      ),
      completes,
    );
    normalizeGate.complete();
    await dispatch;
    await dispose;
  });

  test("a failed dispatch reports its error and does not block later work", () async {
    final cause = StateError("failed normalization");
    final service = _GatedSessionEventService(normalizeGate: Future<void>.value())..normalizeError = cause;
    final dispatcher = SessionEventDispatcher(sessionEventService: service);
    final errors = <Object>[];
    final subscription = dispatcher.events.listen((_) {}, onError: errors.add);
    final source = service.captureSource(
      pluginId: "plugin",
      generation: 1,
      event: const BridgeSseProjectUpdated(),
    );

    await dispatcher.dispatchPluginEvent(
      source: source,
      allowDuringStop: false,
      terminalHandoffConsumed: null,
    );
    await dispatcher.dispatchLocalEvent(
      source: (pluginId: "plugin", events: const [BridgeSseProjectUpdated()]),
    );
    await Future<void>.delayed(Duration.zero);

    expect(errors, [same(cause)]);
    await subscription.cancel();
    await dispatcher.dispose();
  });
}

class _GatedSessionEventService({required final Future<void> _normalizeGate}) implements SessionEventService {
  bool createdIsPublishable = true;
  bool generationCurrent = true;
  bool eventGenerationCurrent = true;
  int currentGeneration = 1;
  List<NormalizedRuntimeEvent> bindingOutputs = const [];
  Object? normalizeError;

  @override
  SourcedBridgeEvent captureSource({
    required String pluginId,
    required int generation,
    required BridgeSseEvent event,
  }) {
    return (pluginId: pluginId, generation: generation, projectionUpdatedAt: 1, event: event);
  }

  @override
  NormalizedBridgeEvent toNormalized({required BridgeSseEvent event}) =>
      const SessionEventMapper().normalize(event: event);

  @override
  Future<List<BridgeSseEvent>> normalize({
    required SourcedBridgeEvent source,
    required bool allowDuringStop,
  }) async {
    await _normalizeGate;
    final error = normalizeError;
    normalizeError = null;
    if (error != null) throw error;
    return [source.event];
  }

  @override
  bool isCurrentGeneration({required String pluginId, required int generation}) {
    return generationCurrent && generation == currentGeneration;
  }

  @override
  bool isCurrentEvent({
    required String pluginId,
    required int generation,
    required bool allowDuringStop,
  }) {
    return generation == currentGeneration && (generationCurrent || (allowDuringStop && eventGenerationCurrent));
  }

  @override
  Future<List<NormalizedRuntimeEvent>> handleBindingsCommitted({required SessionBindingsCommitted commit}) async {
    return bindingOutputs;
  }

  @override
  Future<bool> canPublish({required BridgeSseEvent event}) async {
    return event is! BridgeSseSessionCreated || createdIsPublishable;
  }
}
