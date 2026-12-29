import "dart:async";

import "package:sesori_bridge/src/listeners/sesori_delivery_listener.dart";
import "package:sesori_bridge/src/services/agent_outage_service.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/kept_notice_service.dart";
import "package:sesori_bridge/src/services/legacy_task_adoption_service.dart";
import "package:sesori_bridge/src/services/sesori_agent_service.dart";
import "package:sesori_bridge/src/services/sesori_message_service.dart";
import "package:sesori_bridge/src/services/work_list_service.dart";
import "package:test/test.dart";

void main() {
  const everyStore = ["opening notices", "messages", "work", "inbox", "adopted duties", "kept notices", "outages"];

  test("resumes every store at startup, then only when a harness becomes ready", () async {
    final ready = StreamController<List<String>>();
    addTearDown(ready.close);
    final calls = <String>[];
    final listener = SesoriDeliveryListener(
      readyPluginIds: ready.stream,
      agents: _Agents(calls: calls),
      messages: _Messages(calls: calls),
      work: _Work(calls: calls),
      inbox: _Inbox(calls: calls),
      legacyTasks: _LegacyTasks(calls: calls),
      keptNotices: _KeptNotices(calls: calls),
      outages: _Outages(calls: calls),
    )..start();

    Future<List<String>> callsAfter(List<String> pluginIds) async {
      calls.clear();
      ready.add(pluginIds);
      await pumpEventQueue();
      return List.of(calls);
    }

    // Startup delivers even with no harness ready: the inbox also settles
    // what needs none.
    expect(await callsAfter([]), everyStore);
    expect(await callsAfter(["codex"]), everyStore);
    expect(await callsAfter(["codex", "claude"]), everyStore);
    expect(await callsAfter(["claude"]), isEmpty, reason: "codex was signed out");
    expect(await callsAfter(["codex", "claude"]), everyStore);

    await listener.dispose();
    expect(await callsAfter(["codex", "claude", "pi"]), isEmpty);
  });
}

class _Outages({required final List<String> calls}) implements AgentOutageService {
  @override
  Future<void> resumePending() async => calls.add("outages");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Agents({required final List<String> calls}) implements SesoriAgentService {
  @override
  Future<void> resumeOpeningNotices({required String? agentId}) async => calls.add("opening notices");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Messages({required final List<String> calls}) implements SesoriMessageService {
  @override
  Future<void> resumePending({required String? agentId}) async => calls.add("messages");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Work({required final List<String> calls}) implements WorkListService {
  @override
  Future<void> resumePending({required String? agentId}) async => calls.add("work");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Inbox({required final List<String> calls}) implements InboxService {
  @override
  Future<void> resumePending() async => calls.add("inbox");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LegacyTasks({required final List<String> calls}) implements LegacyTaskAdoptionService {
  @override
  Future<void> resumePending() async => calls.add("adopted duties");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _KeptNotices({required final List<String> calls}) implements KeptNoticeService {
  @override
  Future<void> resumePending() async => calls.add("kept notices");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
