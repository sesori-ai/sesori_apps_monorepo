import "package:sesori_bridge/src/repositories/trackers/session_event_tracker.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("SessionEventTracker", () {
    test("requires a positive bound", () {
      expect(
        () => SessionEventTracker(maxPendingEntriesPerPlugin: 0),
        throwsArgumentError,
      );
    });

    test("evicts only the oldest entry in the plugin whose bound overflows", () {
      final tracker = SessionEventTracker(
        maxPendingEntriesPerPlugin: SessionEventTracker.defaultMaxPendingEntries,
      );

      expect(
        tracker.addRoot(
          event: _pending(pluginId: "plugin-a", sessionId: "root", parentId: null),
        ),
        isNull,
      );
      for (var index = 1; index < SessionEventTracker.defaultMaxPendingEntries; index++) {
        expect(
          tracker.addChild(
            event: _pending(
              pluginId: "plugin-a",
              sessionId: "child-$index",
              parentId: "parent-${index % 3}",
            ),
          ),
          isNull,
        );
      }
      tracker.addRoot(
        event: _pending(pluginId: "plugin-b", sessionId: "other-root", parentId: null),
      );

      final evicted = tracker.addChild(
        event: _pending(
          pluginId: "plugin-a",
          sessionId: "overflow",
          parentId: "parent-overflow",
        ),
      );

      expect(evicted?.backendSessionId, "root");
      expect(tracker.length, SessionEventTracker.defaultMaxPendingEntries + 1);
      expect(tracker.takeRoot(pluginId: "plugin-a", backendSessionId: "root"), isNull);
      expect(
        tracker.takeRoot(pluginId: "plugin-b", backendSessionId: "other-root"),
        isNotNull,
      );
    });

    test("drains only the requested plugin and parent while preserving sibling order", () {
      final tracker = SessionEventTracker(maxPendingEntriesPerPlugin: 4);
      tracker.addChild(
        event: _pending(pluginId: "a", sessionId: "a-1", parentId: "parent"),
      );
      tracker.addChild(
        event: _pending(pluginId: "b", sessionId: "b-1", parentId: "parent"),
      );
      tracker.addChild(
        event: _pending(pluginId: "a", sessionId: "a-2", parentId: "parent"),
      );

      expect(
        _drain(tracker, pluginId: "a", backendSessionId: "parent").map((entry) => entry.backendSessionId),
        ["a-1", "a-2"],
      );
      expect(tracker.length, 1);
      expect(
        _drain(tracker, pluginId: "b", backendSessionId: "parent").map((entry) => entry.backendSessionId),
        ["b-1"],
      );
      expect(tracker.length, 0);
    });

    test("stores pending roots separately by plugin and backend session", () {
      final tracker = SessionEventTracker(maxPendingEntriesPerPlugin: 2);
      tracker.addRoot(
        event: _pending(pluginId: "a", sessionId: "root", parentId: null),
      );
      tracker.addRoot(
        event: _pending(pluginId: "b", sessionId: "root", parentId: null),
      );

      expect(tracker.takeRoot(pluginId: "a", backendSessionId: "root")?.pluginId, "a");
      expect(tracker.takeRoot(pluginId: "a", backendSessionId: "root"), isNull);
      expect(tracker.takeRoot(pluginId: "b", backendSessionId: "root")?.pluginId, "b");
      expect(tracker.length, 0);
    });

    test("drains child projections and following input in source order", () {
      final tracker = SessionEventTracker(maxPendingEntriesPerPlugin: 4);
      tracker.addRoot(
        event: _pending(pluginId: "a", sessionId: "root", parentId: null),
      );
      tracker.addChild(
        event: _pending(pluginId: "a", sessionId: "child", parentId: "root"),
      );
      tracker.addTranslation(
        event: _pendingTranslation(
          pluginId: "a",
          backendSessionId: "child",
        ),
      );

      expect(
        tracker.isBindingPending(
          pluginId: "a",
          generation: 1,
          backendSessionId: "child",
        ),
        isTrue,
      );
      tracker.takeRoot(pluginId: "a", backendSessionId: "root");
      final rootReady = _drain(tracker, pluginId: "a", backendSessionId: "root");
      expect(rootReady, [isA<PendingSessionEvent>()]);

      final childReady = _drain(tracker, pluginId: "a", backendSessionId: "child");
      expect(childReady, [isA<PendingTranslationEvent>()]);
      expect(tracker.length, 0);
    });

    test("keeps child input ahead of a later pending child update", () {
      final tracker = SessionEventTracker(maxPendingEntriesPerPlugin: 4);
      tracker.addChild(
        event: _pending(pluginId: "a", sessionId: "child", parentId: "root"),
      );
      tracker.addTranslation(
        event: _pendingTranslation(
          pluginId: "a",
          backendSessionId: "child",
        ),
      );
      tracker.addChild(
        event: _pending(
          pluginId: "a",
          sessionId: "child",
          parentId: "root",
          updated: true,
        ),
      );

      final readyBindings = {
        (pluginId: "a", backendSessionId: "root"),
      };
      final child = tracker.takeNextReady(readyBindings: readyBindings);
      expect(child, isA<PendingSessionEvent>());
      readyBindings.add((pluginId: "a", backendSessionId: "child"));
      expect(tracker.takeNextReady(readyBindings: readyBindings), isA<PendingTranslationEvent>());
      final update = tracker.takeNextReady(readyBindings: readyBindings);
      expect(update, isA<PendingTranslationEvent>());
      expect(update?.event, isA<BridgeSseSessionUpdated>());
      expect(tracker.length, 0);
    });

    test("successor child replaces stale pending ancestry and translations", () {
      final tracker = SessionEventTracker(maxPendingEntriesPerPlugin: 4);
      tracker.addChild(
        event: _pending(pluginId: "a", sessionId: "child", parentId: "root"),
      );
      tracker.addTranslation(
        event: _pendingTranslation(pluginId: "a", backendSessionId: "child"),
      );
      const successor = Session(
        approvalOverride: null,
        autoContinuation: null,
        id: "child",
        pluginId: "a",
        projectID: "project",
        directory: "/repo/child",
        parentID: "root",
        title: null,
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

      tracker.addChild(
        event: PendingSessionEvent(
          pluginId: "a",
          generation: 2,
          event: BridgeSseSessionCreated(info: successor.toJson()),
          session: successor,
          projectionUpdatedAt: 3,
        ),
      );

      final children = _drain(tracker, pluginId: "a", backendSessionId: "root");
      expect(children.map((event) => event.generation), [2]);
      expect(_drain(tracker, pluginId: "a", backendSessionId: "child"), isEmpty);
      expect(tracker.length, 0);
    });

    test("rejects translation retention without a pending binding", () {
      final tracker = SessionEventTracker(maxPendingEntriesPerPlugin: 1);

      expect(
        () => tracker.addTranslation(
          event: _pendingTranslation(
            pluginId: "a",
            backendSessionId: "unknown",
          ),
        ),
        throwsArgumentError,
      );
    });
  });
}

/// Drains everything the production drain API releases once
/// [backendSessionId] is bound, in source order.
List<PendingTrackedEvent> _drain(
  SessionEventTracker tracker, {
  required String pluginId,
  required String backendSessionId,
}) {
  final readyBindings = {(pluginId: pluginId, backendSessionId: backendSessionId)};
  return [
    for (
      var event = tracker.takeNextReady(readyBindings: readyBindings);
      event != null;
      event = tracker.takeNextReady(readyBindings: readyBindings)
    )
      event,
  ];
}

PendingSessionEvent _pending({
  required String pluginId,
  required String sessionId,
  required String? parentId,
  bool updated = false,
}) {
  final session = Session(
    approvalOverride: null,
    autoContinuation: null,
    id: sessionId,
    pluginId: pluginId,
    projectID: "project",
    directory: "/repo/$sessionId",
    parentID: parentId,
    title: null,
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
  return PendingSessionEvent(
    pluginId: pluginId,
    generation: 1,
    event: updated
        ? BridgeSseSessionUpdated(info: session.toJson(), titleChanged: false)
        : BridgeSseSessionCreated(info: session.toJson()),
    session: session,
    projectionUpdatedAt: 1,
  );
}

PendingTranslationEvent _pendingTranslation({
  required String pluginId,
  required String backendSessionId,
}) {
  return PendingTranslationEvent(
    pluginId: pluginId,
    generation: 1,
    event: BridgeSsePermissionAsked(
      requestID: "permission-$backendSessionId",
      sessionID: backendSessionId,
      displaySessionId: "root",
      tool: "bash",
      description: "continue",
      allowAlways: true,
    ),
    backendSessionId: backendSessionId,
    projectionUpdatedAt: 2,
  );
}
