import "dart:async";

import "package:codex_plugin/src/models/codex_background_terminals.dart";
import "package:codex_plugin/src/services/codex_idle_thread_release_service.dart";
import "package:codex_plugin/src/services/codex_session_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginSessionRelease;
import "package:test/test.dart";

void main() {
  test("an unsupported terminal list answered after a reconnect leaves the new connection's sweep running", () async {
    final session = _FakeSessionService();
    final service = CodexIdleThreadReleaseService(
      idleTimeout: const Duration(milliseconds: 50),
      sessionService: session,
    );
    bool holdsWork({required String threadId}) => false;
    service.start(holdsWork: holdsWork);

    final staleAnswer = Completer<CodexBackgroundTerminals>();
    session.terminalsAnswer = staleAnswer.future;
    final staleRelease = service.releaseNow(threadId: "t-old", holdsWork: holdsWork);
    await Future<void>.delayed(Duration.zero);

    service.stop();
    session.loaded.remove("t-old");
    service.start(holdsWork: holdsWork);
    staleAnswer.complete(CodexBackgroundTerminals.unsupported);
    expect(await staleRelease, PluginSessionRelease.notHeld);

    session.terminalsAnswer = Future.value(CodexBackgroundTerminals.none);
    session.loaded.add("t-new");
    final deadline = DateTime.now().add(const Duration(seconds: 2));
    while (!session.released.contains("t-new") && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    service.stop();

    expect(session.released, ["t-new"]);
  });
}

class _FakeSessionService() implements CodexSessionService {
  final Set<String> loaded = {"t-old"};
  final List<String> released = [];
  Future<CodexBackgroundTerminals> terminalsAnswer = Future.value(CodexBackgroundTerminals.none);

  @override
  Set<String> get releasableThreadIds => {...loaded};

  @override
  String? rootSessionId({required String sessionId}) => null;

  @override
  Future<CodexBackgroundTerminals> backgroundTerminals({required String threadId}) => terminalsAnswer;

  @override
  Future<PluginSessionRelease> releaseThread({required String threadId}) async {
    released.add(threadId);
    loaded.remove(threadId);
    return PluginSessionRelease.released;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(invocation.memberName.toString());
}
