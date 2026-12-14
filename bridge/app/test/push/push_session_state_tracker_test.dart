import "package:sesori_bridge/src/push/push_session_state_tracker.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("PushSessionStateTracker", () {
    late _FakeClock clock;
    late PushSessionStateTracker tracker;

    setUp(() {
      clock = _FakeClock(initial: DateTime.utc(2026, 1, 1, 12));
      tracker = PushSessionStateTracker(now: clock.now);
    });

    void send(SesoriSseEvent event) => tracker.handleEvent(event: event);

    test("attributes a session to its project from session events", () {
      send(
        SesoriSseEvent.sessionCreated(
          info: _session(id: "x", projectID: "p1"),
        ),
      );

      expect(tracker.getSessionProjectId(sessionId: "x"), equals("p1"));
      expect(tracker.getSessionProjectId(sessionId: "unknown"), isNull);
    });

    test("projects summary attributes roots and children and overwrites an older project", () {
      send(
        SesoriSseEvent.sessionCreated(
          info: _session(id: "root", projectID: "proj-old"),
        ),
      );
      send(_summary(projectId: "proj-new", rootId: "root", childIds: ["child"]));

      expect(tracker.getSessionProjectId(sessionId: "root"), equals("proj-new"));
      expect(tracker.getSessionProjectId(sessionId: "child"), equals("proj-new"));
    });

    test("a subtree prune follows parent links from session events", () {
      send(SesoriSseEvent.sessionCreated(info: _session(id: "root")));
      send(
        SesoriSseEvent.sessionCreated(
          info: _session(id: "child", parentID: "root"),
        ),
      );
      send(
        SesoriSseEvent.sessionCreated(
          info: _session(id: "detached", parentID: "root"),
        ),
      );
      send(SesoriSseEvent.sessionUpdated(info: _session(id: "detached")));

      expect(tracker.pruneRootSubtree(rootSessionId: "root"), unorderedEquals(["root", "child"]));
      expect(tracker.sessionCount, equals(1));
      expect(tracker.pruneRootSubtree(rootSessionId: "root"), isEmpty);
    });

    test("projects summary links sessions it knows but keeps links from session events", () {
      send(SesoriSseEvent.sessionCreated(info: _session(id: "root-a")));
      send(
        SesoriSseEvent.sessionCreated(
          info: _session(id: "child", parentID: "root-a"),
        ),
      );
      send(const SesoriSseEvent.sessionStatus(sessionID: "status-only", status: SessionStatus.idle()));
      send(_summary(projectId: "project-a", rootId: "root-b", childIds: ["child", "status-only"]));

      expect(tracker.pruneRootSubtree(rootSessionId: "root-b"), unorderedEquals(["root-b", "status-only"]));
      expect(tracker.pruneRootSubtree(rootSessionId: "root-a"), unorderedEquals(["root-a", "child"]));
    });

    test("prunes a root once its whole subtree has been idle for 30 minutes", () {
      send(SesoriSseEvent.sessionCreated(info: _session(id: "root")));
      send(
        SesoriSseEvent.sessionCreated(
          info: _session(id: "child", parentID: "root"),
        ),
      );
      clock.advance(const Duration(minutes: 20));
      send(
        const SesoriSseEvent.messagePartUpdated(
          part: MessagePart.text(id: "part-1", sessionID: "child", messageID: "msg-1", text: "still working"),
        ),
      );

      clock.advance(const Duration(minutes: 20));
      expect(tracker.findPrunableRoots(), isEmpty);

      clock.advance(const Duration(minutes: 10));
      expect(tracker.findPrunableRoots(), equals(["root"]));
    });

    test("does not prune busy roots or roots waiting on the user", () {
      send(SesoriSseEvent.sessionCreated(info: _session(id: "root")));
      send(
        SesoriSseEvent.sessionCreated(
          info: _session(id: "child", parentID: "root"),
        ),
      );
      send(const SesoriSseEvent.sessionStatus(sessionID: "child", status: SessionStatus.busy(since: null)));

      clock.advance(const Duration(minutes: 40));
      expect(tracker.findPrunableRoots(), isEmpty);

      send(const SesoriSseEvent.sessionStatus(sessionID: "child", status: SessionStatus.idle()));
      send(
        const SesoriSseEvent.questionAsked(
          id: "q-1",
          sessionID: "child",
          displaySessionId: null,
          questions: [QuestionInfo(header: "h", question: "q")],
        ),
      );
      send(
        const SesoriSseEvent.permissionAsked(
          requestID: "perm-1",
          sessionID: "root",
          displaySessionId: null,
          tool: "bash",
          description: "run",
        ),
      );

      clock.advance(const Duration(minutes: 40));
      expect(tracker.findPrunableRoots(), isEmpty);

      send(const SesoriSseEvent.questionReplied(requestID: "q-1", sessionID: "child", displaySessionId: null));
      send(
        const SesoriSseEvent.permissionReplied(
          requestID: "perm-1",
          sessionID: "root",
          displaySessionId: null,
          reply: "once",
        ),
      );

      clock.advance(const Duration(minutes: 31));
      expect(tracker.findPrunableRoots(), equals(["root"]));
    });

    test("a deleted session's children become their own roots", () {
      send(SesoriSseEvent.sessionCreated(info: _session(id: "root")));
      send(
        SesoriSseEvent.sessionCreated(
          info: _session(id: "child", parentID: "root"),
        ),
      );
      send(SesoriSseEvent.sessionDeleted(info: _session(id: "root")));

      expect(tracker.sessionCount, equals(1));
      expect(tracker.pruneRootSubtree(rootSessionId: "child"), equals(["child"]));
    });

    test("unknown session deletes clear stale parent links so summaries can repair them", () {
      send(
        SesoriSseEvent.sessionUpdated(
          info: _session(id: "child", parentID: "missing-root"),
        ),
      );
      send(SesoriSseEvent.sessionDeleted(info: _session(id: "missing-root")));
      send(_summary(projectId: "project-a", rootId: "repaired-root", childIds: ["child"]));

      expect(tracker.pruneRootSubtree(rootSessionId: "repaired-root"), unorderedEquals(["repaired-root", "child"]));
    });

    test("summary-only roots become prunable and a replayed summary does not refresh their age", () {
      final summary = _summary(projectId: "project-a", rootId: "root", childIds: ["child"]);
      send(summary);
      clock.advance(const Duration(minutes: 20));
      send(summary);
      clock.advance(const Duration(minutes: 11));

      expect(tracker.findPrunableRoots(), equals(["root"]));
    });
  });
}

class _FakeClock({required DateTime initial}) {
  DateTime _current = initial;

  DateTime now() => _current;

  void advance(Duration delta) {
    _current = _current.add(delta);
  }
}

SesoriSseEvent _summary({required String projectId, required String rootId, required List<String> childIds}) {
  return SesoriSseEvent.projectsSummary(
    projects: [
      ProjectActivitySummary(
        id: projectId,
        activeSessions: [
          ActiveSession(
            sending: null,
            id: rootId,
            mainAgentRunning: false,
            childSessionIds: childIds,
            lastUserActivityAt: null,
            updatedAt: null,
          ),
        ],
      ),
    ],
  );
}

Session _session({required String id, String projectID = "project-a", String? parentID}) {
  return Session(
    approvalOverride: null,
    autoContinuation: null,
    branchName: null,
    id: id,
    pluginId: "fake",
    projectID: projectID,
    directory: "/tmp/project",
    parentID: parentID,
    title: null,
    time: null,
    promptDefaults: null,
    lastUserActivityAt: null,
    pinOrder: null,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
    accountId: null,
  );
}
