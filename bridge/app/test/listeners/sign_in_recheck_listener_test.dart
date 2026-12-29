import "package:fake_async/fake_async.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_bridge/src/listeners/sign_in_recheck_listener.dart";
import "package:sesori_bridge/src/repositories/plugin_lifecycle_repository.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  test("a login that is fine on the next check needs no tap", () {
    fakeAsync((async) {
      final repository = _FakeRepository(answers: [true]);
      final listener = SignInRecheckListener(pluginLifecycleRepository: repository)..start();
      async.flushMicrotasks();

      async.elapse(const Duration(seconds: 2));
      expect(repository.checkedPluginIds, isEmpty);
      async.elapse(const Duration(seconds: 1));
      expect(repository.checkedPluginIds, ["one"]);
      expect(repository.due, isFalse);

      async.elapse(const Duration(hours: 1));
      expect(repository.checkedPluginIds, ["one"]);
      listener.dispose();
    });
  });

  test("a harness that stays signed out is checked twice, then left alone", () {
    fakeAsync((async) {
      final repository = _FakeRepository(answers: [false, false, true, false]);
      final listener = SignInRecheckListener(pluginLifecycleRepository: repository)..start();
      async.elapse(const Duration(seconds: 3));
      expect(repository.checkedPluginIds, hasLength(1));
      // Other harness changes don't start more checks.
      repository.publish();
      async.elapse(const Duration(seconds: 29));
      expect(repository.checkedPluginIds, hasLength(1));
      async.elapse(const Duration(seconds: 1));
      expect(repository.checkedPluginIds, hasLength(2));
      repository.publish();
      async.elapse(const Duration(hours: 1));
      expect(repository.checkedPluginIds, hasLength(2));

      // Signed in again elsewhere, then refused anew: it starts over.
      repository
        ..due = false
        ..publish();
      async.flushMicrotasks();
      repository
        ..due = true
        ..publish();
      async.elapse(const Duration(seconds: 3));
      expect(repository.checkedPluginIds, hasLength(3));
      listener.dispose();
    });
  });

  test("a harness fixed or turned off before the check isn't checked", () {
    fakeAsync((async) {
      final repository = _FakeRepository(answers: []);
      final listener = SignInRecheckListener(pluginLifecycleRepository: repository)..start();
      async.elapse(const Duration(seconds: 1));
      repository
        ..due = false
        ..publish();
      async.elapse(const Duration(hours: 1));

      expect(repository.checkedPluginIds, isEmpty);
      listener.dispose();
    });
  });
}

class _FakeRepository({required final List<bool> answers}) implements PluginLifecycleRepository {
  final List<String> checkedPluginIds = [];
  bool due = true;
  late final BehaviorSubject<List<PluginRuntimeSnapshot>> _subject = BehaviorSubject.seeded(snapshot);

  void publish() => _subject.add(snapshot);

  @override
  List<PluginRuntimeSnapshot> get snapshot => [
    PluginRuntimeSnapshot(
      pluginId: "one",
      projectOwnership: PluginProjectOwnership.native,
      setup: const PluginSetupAuthenticationRequired(actionHint: null),
      setupSource: PluginSetupSource.inspection,
      accessGate: PluginRuntimeAccessGate.enabled,
      startAllowed: false,
      generation: null,
      state: const PluginRuntimeBlocked(),
      workState: PluginWorkState.unknown,
      leaseCount: 0,
      transition: PluginRuntimeTransition.none,
      generationResidency: null,
      signInCheckDue: due,
    ),
  ];

  @override
  Stream<List<PluginRuntimeSnapshot>> get snapshots => _subject.stream;

  @override
  Future<void> recheckSignIn({required String pluginId}) async {
    checkedPluginIds.add(pluginId);
    due = !answers.removeAt(0);
    publish();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
