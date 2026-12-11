import "dart:async";

import "package:sesori_bridge/src/listeners/interrupted_turn_listener.dart";
import "package:sesori_bridge/src/services/interrupted_turn_service.dart";
import "package:sesori_bridge/src/services/restart_notice_service.dart";
import "package:test/test.dart";

void main() {
  test("resolves each newly ready plugin, then tells its members once per bridge run", () async {
    final ready = StreamController<List<String>>();
    final calls = <String>[];
    final listener = InterruptedTurnListener(
      readyPluginIds: ready.stream,
      service: _Resolver(calls: calls),
      restartNotices: _Notifier(calls: calls),
    );
    listener.start();

    ready.add(["codex"]);
    await pumpEventQueue();
    // The plugin went away and came back in the same run.
    ready.add([]);
    ready.add(["codex", "claude"]);
    await pumpEventQueue();
    await listener.dispose();
    await ready.close();

    expect(calls, [
      "resolve codex",
      "notify codex {codex-cut}",
      "resolve codex",
      "resolve claude",
      "notify claude {claude-cut}",
    ]);
  });

  test("tells the members only after a resolution that could read the plugin's statuses", () async {
    final ready = StreamController<List<String>>();
    final calls = <String>[];
    final listener = InterruptedTurnListener(
      readyPluginIds: ready.stream,
      service: _Resolver(calls: calls, incompleteReads: 1),
      restartNotices: _Notifier(calls: calls),
    );
    listener.start();

    ready.add(["codex"]);
    await pumpEventQueue();
    ready.add([]);
    ready.add(["codex"]);
    await pumpEventQueue();
    ready.add([]);
    ready.add(["codex"]);
    await pumpEventQueue();
    await listener.dispose();
    await ready.close();

    expect(calls, [
      "resolve codex",
      "resolve codex",
      "notify codex {codex-cut}",
      "resolve codex",
    ]);
  });
}

/// Fails to read the plugin's statuses for the first [incompleteReads] calls.
class _Resolver({required final List<String> calls, int incompleteReads = 0}) implements InterruptedTurnService {
  int _incompleteReads = incompleteReads;

  @override
  Future<Set<String>?> resolve({required String pluginId}) async {
    calls.add("resolve $pluginId");
    if (_incompleteReads > 0) {
      _incompleteReads--;
      return null;
    }
    return {"$pluginId-cut"};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notifier({required final List<String> calls}) implements RestartNoticeService {
  @override
  Future<void> notify({required String pluginId, required Set<String> cutOffSessionIds}) async {
    calls.add("notify $pluginId $cutOffSessionIds");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
