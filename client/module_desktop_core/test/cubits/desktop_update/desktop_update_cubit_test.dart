import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:test/test.dart";

void main() {
  setUpAll(() {
    registerFallbackValue(DesktopAutomaticUpdates.enabled);
  });

  late BehaviorSubject<DesktopUpdateState> states;
  late BehaviorSubject<DesktopAutomaticUpdates> automaticUpdates;
  late BehaviorSubject<DesktopUpdateProgress?> progress;
  late _MockDesktopUpdateService service;
  late DesktopUpdateCubit cubit;

  setUp(() {
    states = BehaviorSubject<DesktopUpdateState>.seeded(const DesktopUpdateManagedBySystem());
    automaticUpdates = BehaviorSubject<DesktopAutomaticUpdates>.seeded(DesktopAutomaticUpdates.enabled);
    progress = BehaviorSubject<DesktopUpdateProgress?>.seeded(null);
    service = _MockDesktopUpdateService();
    when(() => service.progress).thenAnswer((_) => progress.stream);
    when(() => service.states).thenAnswer((_) => states.stream);
    when(() => service.currentState).thenAnswer((_) => states.value);
    when(() => service.automaticUpdates).thenAnswer((_) => automaticUpdates.stream);
    when(() => service.currentAutomaticUpdates).thenAnswer((_) => automaticUpdates.value);
    when(() => service.installKind).thenReturn(DesktopInstallKind.velopack);
    cubit = DesktopUpdateCubit(service: service);
  });

  tearDown(() async {
    await cubit.close();
    await states.close();
    await automaticUpdates.close();
    await progress.close();
  });

  test("starts from the service and follows its update and toggle states", () async {
    expect(cubit.state.update, isA<DesktopUpdateManagedBySystem>());
    expect(cubit.state.automaticUpdates, DesktopAutomaticUpdates.enabled);

    states.add(const DesktopUpdateReady(version: "1.8.5", internalBuildNumber: null));
    automaticUpdates.add(DesktopAutomaticUpdates.disabled);
    await pumpEventQueue();

    expect(cubit.state.update, isA<DesktopUpdateReady>());
    expect(cubit.state.automaticUpdates, DesktopAutomaticUpdates.disabled);
  });

  test("the toggle writes through the service and a failed write is only logged", () async {
    when(
      () => service.setAutomaticUpdates(preference: any(named: "preference")),
    ).thenThrow(const FileSystemFailure());

    await cubit.setAutomaticUpdates(enabled: false);

    verify(() => service.setAutomaticUpdates(preference: DesktopAutomaticUpdates.disabled)).called(1);
  });

  test("Check for updates shows the check running, then up to date for a few seconds", () {
    fakeAsync((async) {
      final Completer<DesktopUpdateCheckOutcome> check = Completer<DesktopUpdateCheckOutcome>();
      when(() => service.check(userStarted: true)).thenAnswer((_) => check.future);

      unawaited(cubit.checkForUpdates());
      unawaited(cubit.checkForUpdates());
      expect(cubit.state.check, DesktopUpdateCheckStatus.checking);
      verify(() => service.check(userStarted: true)).called(1);

      check.complete(DesktopUpdateCheckOutcome.finished);
      async.flushMicrotasks();
      expect(cubit.state.check, DesktopUpdateCheckStatus.upToDate);

      async.elapse(DesktopUpdateCubit.checkResultDuration);
      expect(cubit.state.check, DesktopUpdateCheckStatus.idle);
    });
  });

  test("a failed check says so, and a found update needs no message", () async {
    when(() => service.check(userStarted: true)).thenAnswer((_) async => DesktopUpdateCheckOutcome.checkFailed);
    await cubit.checkForUpdates();
    expect(cubit.state.check, DesktopUpdateCheckStatus.failed);

    when(() => service.check(userStarted: true)).thenAnswer((_) async => DesktopUpdateCheckOutcome.downloadFailed);
    await cubit.checkForUpdates();
    expect(cubit.state.check, DesktopUpdateCheckStatus.downloadFailed);

    when(() => service.check(userStarted: true)).thenAnswer((_) async => DesktopUpdateCheckOutcome.cancelled);
    await cubit.checkForUpdates();
    expect(cubit.state.check, DesktopUpdateCheckStatus.idle);

    when(() => service.check(userStarted: true)).thenAnswer((_) async {
      states.add(const DesktopUpdateReady(version: "1.8.5", internalBuildNumber: null));
      return DesktopUpdateCheckOutcome.finished;
    });
    await cubit.checkForUpdates();
    expect(cubit.state.check, DesktopUpdateCheckStatus.idle);
  });

  test("follows a download the user did not start, and claims nothing when it ends", () async {
    const found = DesktopUpdateDownloading(version: "1.8.5", internalBuildNumber: null, bytes: null);
    progress.add(found);
    await pumpEventQueue();
    expect(cubit.state.progress, found);
    expect(cubit.state.check, DesktopUpdateCheckStatus.idle);

    progress.add(null);
    await pumpEventQueue();
    expect(cubit.state.progress, isNull);
    expect(cubit.state.check, DesktopUpdateCheckStatus.idle);
  });

  test("a package-managed check never claims to be up to date", () async {
    when(() => service.installKind).thenReturn(DesktopInstallKind.linuxPackage);
    when(() => service.check(userStarted: true)).thenAnswer((_) async => DesktopUpdateCheckOutcome.finished);

    await cubit.checkForUpdates();

    expect(cubit.state.check, DesktopUpdateCheckStatus.idle);
  });
}

class const FileSystemFailure() implements Exception;

class _MockDesktopUpdateService() extends Mock implements DesktopUpdateService;
