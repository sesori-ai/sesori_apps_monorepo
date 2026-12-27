import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:test/test.dart";

class _Permission() extends Mock implements FileAccessPermission;
class _Window() extends Mock implements WindowHost;

const FullDiskAccessGuide _guide = (title: "title", steps: ["open", "drag"], dragAfter: 1);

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
    when(() => permission.showGuide(guide: _guide)).thenAnswer((_) async {});
    when(permission.hideGuide).thenAnswer((_) async {});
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
    await cubit.openSystemSettings(guide: _guide);
    focus.add(WindowHostState.unfocused);
    focus.add(WindowHostState.focused);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state, FileAccessState.dismissed);
    expect(cubit.state.showPrompt, isFalse);
    verify(permission.check).called(2);
    verify(permission.openSystemSettings).called(1);
  });

  for (final (next, state) in [
    (FileAccessStatus.granted, FileAccessState.justGranted),
    (FileAccessStatus.unknown, FileAccessState.unknown),
    (FileAccessStatus.unsupported, FileAccessState.unsupported),
  ]) {
    test("focus refresh to $next hides the prompt", () async {
      await Future<void>.delayed(Duration.zero);
      status = next;
      focus.add(WindowHostState.focused);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, state);
      expect(cubit.state.showPrompt, isFalse);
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
      expect(cubit.state, FileAccessState.justGranted);
      expect(cubit.state.showsSetup, isTrue);

      // Coming back to the app in that moment does not hold it longer.
      async.elapse(const Duration(seconds: 1));
      focus.add(WindowHostState.focused);
      async.elapse(FileAccessCubit.grantedHold - const Duration(seconds: 1));
      expect(cubit.state, FileAccessState.granted);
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
          unawaited(cubit.openSystemSettingsAndWait(guide: _guide));
          async.flushMicrotasks();
          expect(cubit.state, FileAccessState.waiting);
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
        expect(cubit.state, FileAccessState.waiting);

        status = FileAccessStatus.granted;
        async.elapse(FileAccessCubit.waitingCheckInterval);
        expect(cubit.state, FileAccessState.justGranted);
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
        unawaited(cubit.openSystemSettingsAndWait(guide: _guide));
        async.elapse(FileAccessCubit.waitingCheckInterval);
        expect(checks(), 1);
      });
    });

    test("System Settings that did not open leaves it waiting", () {
      when(permission.openSystemSettings).thenThrow(StateError("launcher"));
      waiting((async, cubit, checks) {
        async.elapse(FileAccessCubit.waitingCheckInterval);
        expect(checks(), 1);
        expect(cubit.state, FileAccessState.waiting);
      });
    });

    test("nothing is checked again before it, nor from the docked card's button", () {
      fakeAsync((async) {
        final cubit = FileAccessCubit(permission: permission, windowHost: window);
        unawaited(cubit.openSystemSettings(guide: _guide));
        async.elapse(const Duration(minutes: 1));
        expect(cubit.state, FileAccessState.denied);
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
    expect(cubit.state, FileAccessState.granted);
    expect(cubit.state.showsSetup, isFalse);
  });

  for (final next in [FileAccessStatus.unknown, FileAccessStatus.unsupported]) {
    test("$next never shows the setup", () async {
      await cubit.close();
      status = next;
      cubit = FileAccessCubit(permission: permission, windowHost: window);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.showsSetup, isFalse);
    });
  }

  test("a denial put away stays away after access could not be read for a while", () async {
    await Future<void>.delayed(Duration.zero);
    cubit.dismiss();
    status = FileAccessStatus.unknown;
    await cubit.refresh();
    status = FileAccessStatus.denied;
    await cubit.refresh();
    expect(cubit.state, FileAccessState.dismissed);
  });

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
    expect(cubit.state, FileAccessState.justGranted);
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
    expect(cubit.state, FileAccessState.denied);
  });

  test("the guide shows beside System Settings and goes when access arrives or Not now is picked", () async {
    await cubit.openSystemSettings(guide: _guide);
    verifyInOrder([permission.openSystemSettings, () => permission.showGuide(guide: _guide)]);
    verifyNever(permission.hideGuide);
    cubit.dismiss();
    verify(permission.hideGuide).called(1);

    status = FileAccessStatus.granted;
    await cubit.refresh();
    verify(permission.hideGuide).called(1);
    await cubit.openSystemSettings(guide: _guide);
    verifyNever(() => permission.showGuide(guide: _guide));
  });

  test("a failed probe and a failed settings launch leave it unknown", () async {
    when(permission.check).thenThrow(StateError("probe"));
    await cubit.refresh();
    expect(cubit.state, FileAccessState.unknown);
    when(permission.openSystemSettings).thenThrow(StateError("launcher"));
    await cubit.openSystemSettings(guide: _guide);
    expect(cubit.state, FileAccessState.unknown);
    verifyNever(() => permission.showGuide(guide: _guide));
  });
}
