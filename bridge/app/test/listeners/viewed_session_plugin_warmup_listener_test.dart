import "dart:async";

import "package:sesori_bridge/src/listeners/viewed_session_plugin_warmup_listener.dart";
import "package:sesori_bridge/src/services/plugin_warmup_service.dart";
import "package:sesori_bridge/src/services/session_view_tracker.dart";
import "package:test/test.dart";

void main() {
  test("each session a client starts viewing warms its plugin", () async {
    final tracker = SessionViewTracker();
    final warmupService = _FakePluginWarmupService();
    final listener = ViewedSessionPluginWarmupListener(tracker: tracker, warmupService: warmupService);
    addTearDown(() async {
      await listener.dispose();
      await tracker.dispose();
    });
    listener.start();

    tracker.setViewing(connID: 1, sessionId: "session-one");
    await _waitUntil(predicate: () => warmupService.sessionIds.contains("session-one"));
    tracker.setViewing(connID: 2, sessionId: "session-two");
    await _waitUntil(predicate: () => warmupService.sessionIds.contains("session-two"));

    expect(warmupService.sessionIds, ["session-one", "session-two"]);
  });
}

class _FakePluginWarmupService() implements PluginWarmupService {
  final List<String> sessionIds = [];

  @override
  Future<void> warmForSession({required String sessionId}) async {
    sessionIds.add(sessionId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _waitUntil({required bool Function() predicate}) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (predicate()) return;
    await Future<void>.delayed(Duration.zero);
  }
  fail("Condition was not reached");
}
