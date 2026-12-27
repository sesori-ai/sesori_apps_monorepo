import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:test/test.dart";

class _Permission() extends Mock implements FileAccessPermission;
class _Window() extends Mock implements WindowHost;

void main() {
  late _Permission permission;
  late _Window window;
  late StreamController<WindowHostState> focus;
  late FileAccessCubit cubit;
  var status = FileAccessStatus.denied;

  setUp(() {
    permission = _Permission();
    window = _Window();
    focus = StreamController<WindowHostState>.broadcast(sync: true);
    status = FileAccessStatus.denied;
    when(permission.check).thenAnswer((_) async => status);
    when(permission.openSystemSettings).thenAnswer((_) async {});
    when(() => window.states).thenAnswer((_) => focus.stream);
    cubit = FileAccessCubit(permission: permission, windowHost: window);
  });
  tearDown(() async {
    await cubit.close();
    await focus.close();
  });

  test("denied prompt is optional and stays dismissed across focus refreshes", () async {
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.showPrompt, isTrue);
    cubit.dismiss();
    await cubit.openSystemSettings();
    focus.add(WindowHostState.unfocused);
    focus.add(WindowHostState.focused);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.status, FileAccessStatus.denied);
    expect(cubit.state.showPrompt, isFalse);
    verify(permission.check).called(2);
    verify(permission.openSystemSettings).called(1);
  });

  for (final next in [FileAccessStatus.granted, FileAccessStatus.unknown, FileAccessStatus.unsupported]) {
    test("focus refresh to $next hides the prompt", () async {
      await Future<void>.delayed(Duration.zero);
      status = next;
      focus.add(WindowHostState.focused);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.status, next);
      expect(cubit.state.showPrompt, isFalse);
      expect(cubit.state.justGranted, next == FileAccessStatus.granted);
    });
  }

  test("a grant after a denial says so for a moment, then the setup moves on by itself", () {
    fakeAsync((async) {
      final cubit = FileAccessCubit(permission: permission, windowHost: window);
      async.flushMicrotasks();
      expect(cubit.state.showsSetup, isTrue);

      status = FileAccessStatus.granted;
      focus.add(WindowHostState.focused);
      async.flushMicrotasks();
      expect(cubit.state.justGranted, isTrue);
      expect(cubit.state.showsSetup, isTrue);

      // Coming back to the app in that moment does not hold it longer.
      async.elapse(const Duration(seconds: 1));
      focus.add(WindowHostState.focused);
      async.elapse(FileAccessCubit.grantedHold - const Duration(seconds: 1));
      expect(cubit.state.justGranted, isFalse);
      expect(cubit.state.showsSetup, isFalse);
      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  group("the setup's wait for access", () {
    /// Runs [body] on a cubit that found access denied, after the setup's
    /// Open System Settings was pressed. [checks] counts from there.
    void waiting(void Function(FakeAsync async, FileAccessCubit cubit, int Function() checks) body) =>
        fakeAsync((async) {
          var checks = 0;
          final cubit = FileAccessCubit(permission: permission, windowHost: window);
          async.flushMicrotasks();
          when(permission.check).thenAnswer((_) async {
            checks++;
            return status;
          });
          unawaited(cubit.openSystemSettingsAndWait());
          async.flushMicrotasks();
          expect(cubit.state.waiting, isTrue);
          verify(permission.openSystemSettings).called(1);
          body(async, cubit, () => checks);
          unawaited(cubit.close());
          async.flushMicrotasks();
          expect(async.periodicTimerCount, 0);
        });

    test("checks again and again without focus, and moves on once access is on", () {
      waiting((async, cubit, checks) {
        focus.add(WindowHostState.unfocused);
        async.elapse(FileAccessCubit.waitingCheckInterval * 3);
        expect(checks(), 3);
        expect(cubit.state.waiting, isTrue);

        status = FileAccessStatus.granted;
        async.elapse(FileAccessCubit.waitingCheckInterval);
        expect(cubit.state.waiting, isFalse);
        expect(cubit.state.justGranted, isTrue);
        expect(async.periodicTimerCount, 0);

        async.elapse(FileAccessCubit.grantedHold);
        expect(cubit.state.showsSetup, isFalse);
        async.elapse(FileAccessCubit.waitingCheckInterval * 3);
        expect(checks(), 4);
      });
    });

    for (final (name, end) in <(String, void Function(FileAccessCubit))>[
      ("Not now", (cubit) => cubit.dismiss()),
      ("the screen going away", (cubit) => cubit.stopWaiting()),
      ("the app closing", (cubit) => unawaited(cubit.close())),
    ]) {
      test("$name ends it", () {
        waiting((async, cubit, checks) {
          end(cubit);
          async.elapse(FileAccessCubit.waitingCheckInterval * 3);
          expect(checks(), 0);
          expect(async.periodicTimerCount, 0);
        });
      });
    }

    test("a second press keeps one check going", () {
      waiting((async, cubit, checks) {
        unawaited(cubit.openSystemSettingsAndWait());
        async.elapse(FileAccessCubit.waitingCheckInterval);
        expect(checks(), 1);
      });
    });

    test("System Settings that did not open leaves it waiting", () {
      when(permission.openSystemSettings).thenThrow(StateError("launcher"));
      waiting((async, cubit, checks) {
        async.elapse(FileAccessCubit.waitingCheckInterval);
        expect(checks(), 1);
        expect(cubit.state.waiting, isTrue);
      });
    });

    test("nothing is checked again before it, nor from the docked card's button", () {
      fakeAsync((async) {
        final cubit = FileAccessCubit(permission: permission, windowHost: window);
        unawaited(cubit.openSystemSettings());
        async.elapse(const Duration(minutes: 1));
        expect(cubit.state.waiting, isFalse);
        expect(async.periodicTimerCount, 0);
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });
  });

  test("access granted from the start never shows the setup", () async {
    await cubit.close();
    status = FileAccessStatus.granted;
    cubit = FileAccessCubit(permission: permission, windowHost: window);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.justGranted, isFalse);
    expect(cubit.state.showsSetup, isFalse);
  });

  for (final next in [FileAccessStatus.unknown, FileAccessStatus.unsupported]) {
    test("$next never shows the setup", () async {
      await cubit.close();
      status = next;
      cubit = FileAccessCubit(permission: permission, windowHost: window);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.justGranted, isFalse);
      expect(cubit.state.showsSetup, isFalse);
    });
  }

  test("a denial put away keeps the setup away after a later grant", () async {
    await Future<void>.delayed(Duration.zero);
    cubit.dismiss();
    status = FileAccessStatus.granted;
    focus.add(WindowHostState.focused);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.showsSetup, isFalse);
  });

  test("late older probe cannot replace a newer permission result", () async {
    await Future<void>.delayed(Duration.zero);
    final older = Completer<FileAccessStatus>();
    when(permission.check).thenAnswer((_) => older.future);
    final pending = cubit.refresh();
    when(permission.check).thenAnswer((_) async => FileAccessStatus.granted);
    await cubit.refresh();
    older.complete(FileAccessStatus.denied);
    await pending;
    expect(cubit.state.status, FileAccessStatus.granted);
  });

  test("closed owner unsubscribes and ignores in-flight completion", () async {
    await Future<void>.delayed(Duration.zero);
    final pending = Completer<FileAccessStatus>();
    when(permission.check).thenAnswer((_) => pending.future);
    final refresh = cubit.refresh();
    await cubit.close();
    pending.complete(FileAccessStatus.granted);
    await refresh;
    expect(focus.hasListener, isFalse);
    expect(cubit.state.status, FileAccessStatus.denied);
  });

  test("probe failure remains unknown; settings failure leaves the prompt usable", () async {
    when(permission.check).thenThrow(StateError("probe"));
    await cubit.refresh();
    expect(cubit.state.status, FileAccessStatus.unknown);
    when(permission.openSystemSettings).thenThrow(StateError("launcher"));
    await cubit.openSystemSettings();
    expect(cubit.state.dismissed, isFalse);
  });
}
