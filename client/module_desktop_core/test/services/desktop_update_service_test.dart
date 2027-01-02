import "dart:async";
import "dart:io";
import "dart:typed_data";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart" show DesktopUpdateCheckResult, DesktopUpdateVersion;
import "package:test/test.dart";

void main() {
  setUpAll(() {
    registerFallbackValue(DesktopAutomaticUpdates.enabled);
    registerFallbackValue(const DesktopUpdateVersion(version: "fallback", internalBuildNumber: null));
    registerFallbackValue(_linuxBuild);
    registerFallbackValue(_feed);
    registerFallbackValue(_release);
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(File("fallback"));
    registerFallbackValue(Uri());
    registerFallbackValue(({required int received, required int total}) {});
  });

  late _FakeInstalledDesktopBundleSource bundleSource;
  late _MockDesktopRelaunchApi relaunchApi;
  late _MockDesktopInstanceRepository instanceRepository;
  late _MockDesktopUpdateFeedApi feedApi;
  late _MockDesktopUpdateFeedValidator feedValidator;
  late _MockVelopackUpdateApi velopackApi;
  late _MockSparkleUpdateEngine sparkleEngine;
  late StreamController<SparkleDownloadedUpdate> sparkleDownloads;
  late StreamController<SparkleUpdateStage?> sparkleStages;

  setUp(() {
    bundleSource = _FakeInstalledDesktopBundleSource(
      compiledIdentity: _linuxBuild,
      isAppImage: false,
      channel: DesktopReleaseChannel.stable,
    );
    relaunchApi = _MockDesktopRelaunchApi();
    instanceRepository = _MockDesktopInstanceRepository();
    when(() => instanceRepository.readAutomaticUpdates()).thenAnswer((_) async => DesktopAutomaticUpdates.enabled);
    when(
      () => instanceRepository.writeAutomaticUpdates(preference: any(named: "preference")),
    ).thenAnswer((_) async {});
    when(() => relaunchApi.relaunchInstalledPackage()).thenAnswer((_) async {});
    when(() => instanceRepository.writeRestartedFrom(version: any(named: "version"))).thenAnswer((_) async {});
    when(() => instanceRepository.readRestartedFrom()).thenAnswer((_) async => null);
    when(() => instanceRepository.clearRestartedFrom()).thenAnswer((_) async {});
    feedApi = _MockDesktopUpdateFeedApi();
    feedValidator = _MockDesktopUpdateFeedValidator();
    velopackApi = _MockVelopackUpdateApi();
    sparkleEngine = _MockSparkleUpdateEngine();
    sparkleDownloads = StreamController<SparkleDownloadedUpdate>.broadcast(sync: true);
    addTearDown(sparkleDownloads.close);
    when(() => sparkleEngine.downloadedUpdates).thenAnswer((_) => sparkleDownloads.stream);
    sparkleStages = StreamController<SparkleUpdateStage?>.broadcast(sync: true);
    addTearDown(sparkleStages.close);
    when(() => sparkleEngine.stages).thenAnswer((_) => sparkleStages.stream);
  });

  DesktopUpdateService service() => DesktopUpdateService(
    updateRepository: DesktopUpdateRepository(
      bundleSource: bundleSource,
      relaunchApi: relaunchApi,
      feedApi: feedApi,
      feedValidator: feedValidator,
      velopackApi: velopackApi,
      sparkleEngine: sparkleEngine,
    ),
    instanceRepository: instanceRepository,
  );

  group("initial state", () {
    test("a source build is a development build", () {
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: null,
        isAppImage: false,
        channel: DesktopReleaseChannel.stable,
      );
      expect(
        service().currentState,
        isA<DesktopUpdateUnavailable>().having(
          (state) => state.reason,
          "reason",
          DesktopUpdateUnavailableReason.developmentBuild,
        ),
      );
    });

    test("a Linux package is managed by the system", () {
      expect(service().currentState, isA<DesktopUpdateManagedBySystem>());
    });

    for (final (os, isAppImage) in [
      (DesktopBundleOs.macos, false),
      (DesktopBundleOs.windows, false),
      (DesktopBundleOs.linux, true),
    ]) {
      test("${os.name}${isAppImage ? " AppImage" : ""} updates itself and starts idle", () {
        bundleSource = _FakeInstalledDesktopBundleSource(
          compiledIdentity: _linuxBuild.copyWith(os: os),
          isAppImage: isAppImage,
          channel: DesktopReleaseChannel.stable,
        );
        expect(service().currentState, isA<DesktopUpdateIdle>());
      });
    }
  });

  group("checks", () {
    test("start checks at once and every six hours, and finds an installed update", () {
      fakeAsync((async) {
        final updates = service();
        unawaited(updates.start());
        async.flushMicrotasks();
        expect(bundleSource.reads, 1);
        expect(updates.currentState, isA<DesktopUpdateManagedBySystem>());

        bundleSource.installed = _linuxBuild.copyWith(version: "1.8.5", buildNumber: 25);
        async.elapse(DesktopUpdateService.checkInterval);

        expect(bundleSource.reads, 2);
        expect(updates.currentState, isA<DesktopUpdateReady>().having((state) => state.version, "version", "1.8.5"));
        unawaited(updates.dispose());
      });
    });

    test("turning automatic updates off stops background checks but keeps Check for updates", () {
      fakeAsync((async) {
        final updates = service();
        unawaited(updates.start());
        async.flushMicrotasks();
        unawaited(updates.setAutomaticUpdates(preference: DesktopAutomaticUpdates.disabled));
        async.flushMicrotasks();
        verify(() => instanceRepository.writeAutomaticUpdates(preference: DesktopAutomaticUpdates.disabled)).called(1);
        expect(updates.currentAutomaticUpdates, DesktopAutomaticUpdates.disabled);

        async.elapse(DesktopUpdateService.checkInterval * 2);
        expect(bundleSource.reads, 1);

        bundleSource.installed = _linuxBuild.copyWith(sourceSha: "rebuilt");
        unawaited(updates.check(userStarted: true));
        async.flushMicrotasks();
        expect(bundleSource.reads, 2);
        expect(updates.currentState, isA<DesktopUpdateReady>());
        unawaited(updates.dispose());
      });
    });

    test("a persisted Off preference never checks in the background", () {
      fakeAsync((async) {
        when(() => instanceRepository.readAutomaticUpdates()).thenAnswer((_) async => DesktopAutomaticUpdates.disabled);
        final updates = service();
        unawaited(updates.start());
        async.elapse(DesktopUpdateService.checkInterval);
        expect(bundleSource.reads, 0);
        unawaited(updates.dispose());
      });
    });

    test("an unreadable manifest keeps the current state", () async {
      final updates = service();
      addTearDown(updates.dispose);
      bundleSource.readError = const FormatException("partial manifest");
      await updates.check(userStarted: true);
      expect(updates.currentState, isA<DesktopUpdateManagedBySystem>());
    });

    test("a source build never checks", () async {
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: null,
        isAppImage: false,
        channel: DesktopReleaseChannel.stable,
      );
      final updates = service();
      addTearDown(updates.dispose);
      await updates.start();
      await updates.check(userStarted: true);
      expect(bundleSource.reads, 0);
      verifyNever(() => sparkleEngine.checkNow(userStarted: any(named: "userStarted")));
    });
  });

  group("Sparkle", () {
    final Uri appcast = Uri.parse("https://updates.example/k1/internal/macos-arm64/appcast.xml");
    final DesktopBundleIdentity macBuild = _linuxBuild.copyWith(
      os: DesktopBundleOs.macos,
      architecture: DesktopBundleArchitecture.arm64,
    );

    setUp(() {
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: macBuild,
        isAppImage: false,
        channel: DesktopReleaseChannel.internal,
      );
      when(() => feedApi.appcastUri(identity: any(named: "identity"))).thenReturn(appcast);
      when(
        () => sparkleEngine.start(
          feedUri: any(named: "feedUri"),
          automaticChecks: any(named: "automaticChecks"),
        ),
      ).thenAnswer((_) async {});
      when(() => sparkleEngine.setAutomaticChecks(enabled: any(named: "enabled"))).thenAnswer((_) async {});
      when(() => sparkleEngine.checkNow(userStarted: any(named: "userStarted"))).thenAnswer((_) async {});
      when(() => sparkleEngine.installAndRelaunch()).thenAnswer((_) async {});
    });

    test("start hands Sparkle this build's appcast and the persisted toggle", () async {
      when(() => instanceRepository.readAutomaticUpdates()).thenAnswer((_) async => DesktopAutomaticUpdates.disabled);
      final updates = service();
      addTearDown(updates.dispose);

      await updates.start();

      verify(() => feedApi.appcastUri(identity: macBuild)).called(1);
      verify(() => sparkleEngine.start(feedUri: appcast, automaticChecks: false)).called(1);
      expect(updates.currentState, isA<DesktopUpdateIdle>());
    });

    test("Sparkle schedules its own checks; the toggle and Check for updates go to it", () {
      fakeAsync((async) {
        final updates = service();
        unawaited(updates.start());
        async.flushMicrotasks();
        async.elapse(DesktopUpdateService.checkInterval * 2);
        verifyNever(() => sparkleEngine.checkNow(userStarted: any(named: "userStarted")));

        unawaited(updates.setAutomaticUpdates(preference: DesktopAutomaticUpdates.disabled));
        async.flushMicrotasks();
        verify(() => sparkleEngine.setAutomaticChecks(enabled: false)).called(1);

        unawaited(updates.check(userStarted: true));
        async.flushMicrotasks();
        verify(() => sparkleEngine.checkNow(userStarted: any(named: "userStarted"))).called(1);
        unawaited(updates.dispose());
      });
    });

    test("a downloaded update is Ready", () async {
      final updates = service();
      addTearDown(updates.dispose);
      await updates.start();

      sparkleDownloads.add(const SparkleDownloadedUpdate(version: "1.8.5", buildNumber: 25));

      expect(
        updates.currentState,
        isA<DesktopUpdateReady>()
            .having((state) => state.version, "version", "1.8.5")
            .having((state) => state.internalBuildNumber, "internalBuildNumber", 25),
      );
    });

    test("shows each stage Sparkle tells, with the bytes it knows", () async {
      final updates = service();
      addTearDown(updates.dispose);
      await updates.start();
      final List<String> seen = _recordProgress(updates: updates);

      sparkleStages
        ..add(const SparkleUpdateDownloading(version: "1.8.5", buildNumber: 25, bytes: null))
        ..add(const SparkleUpdateDownloading(version: "1.8.5", buildNumber: 25, bytes: (received: 12, total: 47)))
        ..add(const SparkleUpdatePreparing(version: "1.8.5", buildNumber: 25))
        ..add(null);
      await pumpEventQueue();

      expect(seen, ["none", "1.8.5 (25) downloading", "1.8.5 (25) 12/47", "1.8.5 (25) preparing", "none"]);
    });

    test("tells a failed check, a failed download and a cancelled one apart", () async {
      final updates = service();
      addTearDown(updates.dispose);
      await updates.start();

      when(() => sparkleEngine.checkNow(userStarted: true)).thenAnswer((_) async => throw Exception("offline"));
      expect(await updates.check(userStarted: true), DesktopUpdateCheckOutcome.checkFailed);

      when(() => sparkleEngine.checkNow(userStarted: true)).thenAnswer((_) async {
        sparkleStages.add(
          const SparkleUpdateDownloading(version: "1.8.5", buildNumber: 25, bytes: (received: 12, total: 47)),
        );
        // The runner's "ended" can arrive before its answer to the check.
        sparkleStages.add(null);
        throw const SparkleUpdateDownloadException(cause: FormatException("connection lost"));
      });
      expect(await updates.check(userStarted: true), DesktopUpdateCheckOutcome.downloadFailed);
      expect(updates.progress.value, isNull);

      when(() => sparkleEngine.checkNow(userStarted: true)).thenAnswer((_) async {
        sparkleStages.add(const SparkleUpdatePreparing(version: "1.8.5", buildNumber: 25));
        throw const SparkleUpdateCancelledException(cause: FormatException("cancelled"));
      });
      expect(await updates.check(userStarted: true), DesktopUpdateCheckOutcome.cancelled);
      expect(updates.progress.value, isNull);
      expect(updates.currentState, isA<DesktopUpdateIdle>());
    });

    test("a remote client's check stays in the background", () async {
      when(() => sparkleEngine.installNeedsAuthorization()).thenAnswer((_) async => false);
      final updates = service();
      addTearDown(updates.dispose);

      await updates.checkForRemote();

      verify(() => sparkleEngine.checkNow(userStarted: false)).called(1);
    });

    group("checkForRemote", () {
      setUp(() {
        when(() => sparkleEngine.installNeedsAuthorization()).thenAnswer((_) async => false);
      });

      test("a download Sparkle finds answers ready", () async {
        when(() => sparkleEngine.checkNow(userStarted: any(named: "userStarted"))).thenAnswer((_) async {
          sparkleDownloads.add(const SparkleDownloadedUpdate(version: "1.8.5", buildNumber: 25));
        });
        final updates = service();
        addTearDown(updates.dispose);
        await updates.start();

        expect(await updates.checkForRemote(), DesktopUpdateCheckResult.ready);
      });

      test("a finished check with nothing new answers up to date", () async {
        final updates = service();
        addTearDown(updates.dispose);
        await updates.start();

        expect(await updates.checkForRemote(), DesktopUpdateCheckResult.upToDate);
      });

      test("a failed check answers failed", () async {
        when(() => sparkleEngine.checkNow(userStarted: any(named: "userStarted"))).thenThrow(StateError("offline"));
        final updates = service();
        addTearDown(updates.dispose);
        await updates.start();

        expect(await updates.checkForRemote(), DesktopUpdateCheckResult.failed);
      });

      test("an install needing authorization answers at once and never checks, toggle off", () async {
        when(() => instanceRepository.readAutomaticUpdates()).thenAnswer((_) async => DesktopAutomaticUpdates.disabled);
        when(() => sparkleEngine.installNeedsAuthorization()).thenAnswer((_) async => true);
        final updates = service();
        addTearDown(updates.dispose);
        await updates.start();

        expect(await updates.checkForRemote(), DesktopUpdateCheckResult.needsAuthorization);
        verifyNever(() => sparkleEngine.checkNow(userStarted: any(named: "userStarted")));
      });

      test("a failing authorization probe fails closed", () async {
        when(() => sparkleEngine.installNeedsAuthorization()).thenThrow(StateError("probe failed"));
        final updates = service();
        addTearDown(updates.dispose);
        await updates.start();

        expect(await updates.checkForRemote(), DesktopUpdateCheckResult.needsAuthorization);
        verifyNever(() => sparkleEngine.checkNow(userStarted: any(named: "userStarted")));
      });

      test("an update already downloaded answers ready without probing", () async {
        final updates = service();
        addTearDown(updates.dispose);
        await updates.start();
        sparkleDownloads.add(const SparkleDownloadedUpdate(version: "1.8.5", buildNumber: 25));

        expect(await updates.checkForRemote(), DesktopUpdateCheckResult.ready);
        verifyNever(() => sparkleEngine.installNeedsAuthorization());
      });
    });

    test("a remote restart passes only while an update is ready, apart from the Mac menu's", () async {
      final StreamController<void> sparkleRestarts = StreamController<void>.broadcast(sync: true);
      addTearDown(sparkleRestarts.close);
      when(() => sparkleEngine.restartRequests).thenAnswer((_) => sparkleRestarts.stream);
      final updates = service();
      addTearDown(updates.dispose);
      await updates.start();
      int requests = 0;
      int remoteRequests = 0;
      final StreamSubscription<void> subscription = updates.restartRequests.listen((_) => requests++);
      final StreamSubscription<void> remote = updates.remoteRestartRequests.listen((_) => remoteRequests++);
      addTearDown(subscription.cancel);
      addTearDown(remote.cancel);

      updates.requestRemoteRestart();
      await pumpEventQueue();
      expect(remoteRequests, 0);

      sparkleDownloads.add(const SparkleDownloadedUpdate(version: "1.8.5", buildNumber: 25));
      updates.requestRemoteRestart();
      sparkleRestarts.add(null);
      sparkleRestarts.add(null);
      await pumpEventQueue();
      expect(remoteRequests, 1);
      expect(requests, 2);
    });

    test("a failed start stays idle", () async {
      when(
        () => sparkleEngine.start(
          feedUri: any(named: "feedUri"),
          automaticChecks: any(named: "automaticChecks"),
        ),
      ).thenThrow(StateError("updater failed to start"));
      final updates = service();
      addTearDown(updates.dispose);

      await updates.start();

      expect(updates.currentState, isA<DesktopUpdateIdle>());
    });

    test("Restart to update installs and relaunches; Quit leaves the install to Sparkle", () async {
      final updates = service();
      addTearDown(updates.dispose);
      await updates.start();
      await updates.applyDownloadedUpdate(restart: true);
      verifyNever(() => sparkleEngine.installAndRelaunch());

      sparkleDownloads.add(const SparkleDownloadedUpdate(version: "1.8.5", buildNumber: 25));
      await updates.applyDownloadedUpdate(restart: false);
      verifyNever(() => sparkleEngine.installAndRelaunch());
      await updates.applyDownloadedUpdate(restart: true);
      verify(() => sparkleEngine.installAndRelaunch()).called(1);
    });

    test("Quit with a downloaded update records the version it leaves from; without one it records nothing", () async {
      final updates = service();
      addTearDown(updates.dispose);
      await updates.start();
      await updates.applyDownloadedUpdate(restart: false);
      verifyNever(() => instanceRepository.writeRestartedFrom(version: any(named: "version")));

      sparkleDownloads.add(const SparkleDownloadedUpdate(version: "1.8.5", buildNumber: 25));
      await updates.applyDownloadedUpdate(restart: false);

      final List<Object?> recorded = verify(
        () => instanceRepository.writeRestartedFrom(version: captureAny(named: "version")),
      ).captured;
      expect(recorded, [updates.runningVersion]);
    });
  });

  group("checkForRemote outside Sparkle", () {
    test("a source build answers development build without checking", () async {
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: null,
        isAppImage: false,
        channel: DesktopReleaseChannel.stable,
      );
      final updates = service();
      addTearDown(updates.dispose);

      expect(await updates.checkForRemote(), DesktopUpdateCheckResult.developmentBuild);
    });

    test("a Linux package with nothing new installed answers system managed", () async {
      final updates = service();
      addTearDown(updates.dispose);

      expect(await updates.checkForRemote(), DesktopUpdateCheckResult.systemManaged);
    });
  });

  group("Velopack checks", () {
    final File stagedPackage = File("staged/sesori-desktop-1.8.5-stable-full.nupkg");

    setUp(() {
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: _windowsBuild,
        isAppImage: false,
        channel: DesktopReleaseChannel.stable,
      );
      when(() => velopackApi.readPendingVersion()).thenAnswer((_) async => null);
      when(() => feedApi.fetchFeed(identity: any(named: "identity"))).thenAnswer((_) async => _feed);
      when(() => feedValidator.verify(feed: any(named: "feed"))).thenAnswer((_) async {});
      when(() => velopackApi.stageFeed(feed: any(named: "feed"))).thenAnswer((_) async => _release);
      when(() => velopackApi.stagedPackageFile(release: any(named: "release"))).thenAnswer((_) async => stagedPackage);
      when(
        () => feedApi.downloadPackage(
          identity: any(named: "identity"),
          fileName: any(named: "fileName"),
          destination: any(named: "destination"),
          onProgress: any(named: "onProgress"),
        ),
      ).thenAnswer((_) async {});
      when(() => velopackApi.downloadStagedRelease()).thenAnswer((_) async => "1.8.5");
    });

    test("verify the signed feed before Velopack stages it, then download the package it names", () async {
      final updates = service();
      addTearDown(updates.dispose);

      await updates.check(userStarted: true);

      expect(updates.currentState, isA<DesktopUpdateReady>().having((state) => state.version, "version", "1.8.5"));
      verifyInOrder([
        () => feedApi.fetchFeed(identity: _windowsBuild),
        () => feedValidator.verify(feed: _feed),
        () => velopackApi.stageFeed(feed: _feed.bytes),
        () => feedApi.downloadPackage(
          identity: _windowsBuild,
          fileName: _release.fileName,
          destination: stagedPackage,
          onProgress: any(named: "onProgress"),
        ),
        () => velopackApi.downloadStagedRelease(),
      ]);
    });

    test("names each stage of a newer version until it is Ready", () async {
      when(() => velopackApi.stageFeed(feed: any(named: "feed"))).thenAnswer(
        (_) async => const VelopackStagedRelease(fileName: "package.nupkg", version: "1.8.5-internal.25"),
      );
      when(() => velopackApi.downloadStagedRelease()).thenAnswer((_) async => "1.8.5-internal.25");
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: _windowsBuild,
        isAppImage: false,
        channel: DesktopReleaseChannel.internal,
      );
      _reportBytes(feedApi: feedApi, received: 12, total: 47);
      final updates = service();
      addTearDown(updates.dispose);
      final List<String> seen = _recordProgress(updates: updates);
      await updates.start();

      expect(await updates.check(userStarted: true), DesktopUpdateCheckOutcome.finished);
      await pumpEventQueue();

      expect(seen, ["none", "1.8.5 (25) downloading", "1.8.5 (25) 12/47", "1.8.5 (25) preparing", "none"]);
      expect(updates.currentState, isA<DesktopUpdateReady>());
    });

    test("a failed download or verification is told apart from a failed check", () async {
      final updates = service();
      addTearDown(updates.dispose);

      when(() => feedApi.fetchFeed(identity: any(named: "identity"))).thenThrow(const SocketException("offline"));
      await updates.start();
      expect(await updates.check(userStarted: true), DesktopUpdateCheckOutcome.checkFailed);

      when(() => feedApi.fetchFeed(identity: any(named: "identity"))).thenAnswer((_) async => _feed);
      when(() => velopackApi.downloadStagedRelease()).thenThrow(
        const FormatException("wrong checksum"),
      );
      expect(await updates.check(userStarted: true), DesktopUpdateCheckOutcome.downloadFailed);
      expect(updates.progress.value, isNull);
      expect(updates.currentState, isA<DesktopUpdateIdle>());

      // The next check starts clean.
      when(() => feedApi.fetchFeed(identity: any(named: "identity"))).thenThrow(const SocketException("offline"));
      expect(await updates.check(userStarted: true), DesktopUpdateCheckOutcome.checkFailed);
    });

    test("a waiting package stays Ready without a second download while the feed names it", () async {
      when(() => velopackApi.readPendingVersion()).thenAnswer((_) async => "1.8.5");
      final updates = service();
      addTearDown(updates.dispose);

      await updates.check(userStarted: true);

      expect(updates.currentState, isA<DesktopUpdateReady>().having((state) => state.version, "version", "1.8.5"));
      verify(() => feedApi.fetchFeed(identity: _windowsBuild)).called(1);
      verifyNever(() => velopackApi.downloadStagedRelease());
    });

    test("a waiting package stays Ready when the feed cannot be fetched", () async {
      when(() => velopackApi.readPendingVersion()).thenAnswer((_) async => "1.8.5");
      when(() => feedApi.fetchFeed(identity: _windowsBuild)).thenThrow(const SocketException("offline"));
      final updates = service();
      addTearDown(updates.dispose);

      await updates.check(userStarted: true);

      expect(updates.currentState, isA<DesktopUpdateReady>().having((state) => state.version, "version", "1.8.5"));
    });

    test("a build published while one waits replaces it", () async {
      when(() => velopackApi.readPendingVersion()).thenAnswer((_) async => "1.8.4");
      final updates = service();
      addTearDown(updates.dispose);

      await updates.check(userStarted: true);

      expect(updates.currentState, isA<DesktopUpdateReady>().having((state) => state.version, "version", "1.8.5"));
      verify(() => velopackApi.downloadStagedRelease()).called(1);
    });

    test("an internal package splits its SemVer into the version and build", () async {
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: _windowsBuild,
        isAppImage: false,
        channel: DesktopReleaseChannel.internal,
      );
      when(() => velopackApi.downloadStagedRelease()).thenAnswer((_) async => "1.10.0-internal.1066");
      final updates = service();
      addTearDown(updates.dispose);

      await updates.check(userStarted: true);

      expect(
        updates.currentState,
        isA<DesktopUpdateReady>()
            .having((state) => state.version, "version", "1.10.0")
            .having((state) => state.internalBuildNumber, "internalBuildNumber", 1066),
      );
    });

    test("a feed with nothing newer stays idle and downloads nothing", () async {
      when(() => velopackApi.stageFeed(feed: any(named: "feed"))).thenAnswer((_) async => null);
      final updates = service();
      addTearDown(updates.dispose);

      await updates.check(userStarted: true);

      expect(updates.currentState, isA<DesktopUpdateIdle>());
      verifyNever(() => velopackApi.downloadStagedRelease());
    });

    test("a refused signature stays idle without staging the feed", () async {
      when(() => feedValidator.verify(feed: any(named: "feed"))).thenThrow(const FormatException("bad signature"));
      final updates = service();
      addTearDown(updates.dispose);

      expect(await updates.check(userStarted: true), DesktopUpdateCheckOutcome.checkFailed);

      expect(updates.currentState, isA<DesktopUpdateIdle>());
      verifyNever(() => velopackApi.stageFeed(feed: any(named: "feed")));
    });

    test("a check that starts while one runs joins it", () async {
      final Completer<DesktopUpdateFeed> feed = Completer<DesktopUpdateFeed>();
      when(() => feedApi.fetchFeed(identity: any(named: "identity"))).thenAnswer((_) => feed.future);
      final updates = service();
      addTearDown(updates.dispose);

      final Future<DesktopUpdateCheckOutcome> first = updates.check(userStarted: true);
      final Future<DesktopUpdateCheckOutcome> second = updates.check(userStarted: true);
      feed.complete(_feed);
      await Future.wait([first, second]);

      verify(() => feedApi.fetchFeed(identity: any(named: "identity"))).called(1);
    });
  });

  group("applyDownloadedUpdate", () {
    setUp(() {
      when(() => velopackApi.applyPendingRelease(restart: any(named: "restart"))).thenAnswer((_) async {});
    });

    test("a Ready Velopack install starts the updater", () async {
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: _windowsBuild,
        isAppImage: false,
        channel: DesktopReleaseChannel.stable,
      );
      when(() => velopackApi.readPendingVersion()).thenAnswer((_) async => "1.8.5");
      when(() => feedApi.fetchFeed(identity: any(named: "identity"))).thenAnswer((_) async => _feed);
      when(() => feedValidator.verify(feed: any(named: "feed"))).thenAnswer((_) async {});
      when(() => velopackApi.stageFeed(feed: any(named: "feed"))).thenAnswer((_) async => null);
      final updates = service();
      addTearDown(updates.dispose);
      await updates.check(userStarted: true);

      await updates.applyDownloadedUpdate(restart: true);

      verify(() => velopackApi.applyPendingRelease(restart: true)).called(1);
    });

    test("Quit with a Ready Velopack install starts the updater and records the version it leaves from", () async {
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: _windowsBuild,
        isAppImage: false,
        channel: DesktopReleaseChannel.stable,
      );
      when(() => velopackApi.readPendingVersion()).thenAnswer((_) async => "1.8.5");
      when(() => feedApi.fetchFeed(identity: any(named: "identity"))).thenAnswer((_) async => _feed);
      when(() => feedValidator.verify(feed: any(named: "feed"))).thenAnswer((_) async {});
      when(() => velopackApi.stageFeed(feed: any(named: "feed"))).thenAnswer((_) async => null);
      final updates = service();
      addTearDown(updates.dispose);
      await updates.check(userStarted: true);

      await updates.applyDownloadedUpdate(restart: false);

      verify(() => velopackApi.applyPendingRelease(restart: false)).called(1);
      verify(
        () => instanceRepository.writeRestartedFrom(
          version: const DesktopUpdateVersion(version: "1.8.4", internalBuildNumber: null),
        ),
      ).called(1);
    });

    test("Quit records nothing when the Velopack updater fails to start", () async {
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: _windowsBuild,
        isAppImage: false,
        channel: DesktopReleaseChannel.stable,
      );
      when(() => velopackApi.readPendingVersion()).thenAnswer((_) async => "1.8.5");
      when(() => feedApi.fetchFeed(identity: any(named: "identity"))).thenAnswer((_) async => _feed);
      when(() => feedValidator.verify(feed: any(named: "feed"))).thenAnswer((_) async {});
      when(() => velopackApi.stageFeed(feed: any(named: "feed"))).thenAnswer((_) async => null);
      when(
        () => velopackApi.applyPendingRelease(restart: any(named: "restart")),
      ).thenThrow(StateError("updater failed to start"));
      final updates = service();
      addTearDown(updates.dispose);
      await updates.check(userStarted: true);

      await expectLater(updates.applyDownloadedUpdate(restart: false), throwsStateError);

      verifyNever(() => instanceRepository.writeRestartedFrom(version: any(named: "version")));
    });

    test("Restart to update leaves the record to prepareRestartToUpdate", () async {
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: _windowsBuild,
        isAppImage: false,
        channel: DesktopReleaseChannel.stable,
      );
      when(() => velopackApi.readPendingVersion()).thenAnswer((_) async => "1.8.5");
      when(() => feedApi.fetchFeed(identity: any(named: "identity"))).thenAnswer((_) async => _feed);
      when(() => feedValidator.verify(feed: any(named: "feed"))).thenAnswer((_) async {});
      when(() => velopackApi.stageFeed(feed: any(named: "feed"))).thenAnswer((_) async => null);
      final updates = service();
      addTearDown(updates.dispose);
      await updates.check(userStarted: true);

      await updates.applyDownloadedUpdate(restart: true);

      verifyNever(() => instanceRepository.writeRestartedFrom(version: any(named: "version")));
    });

    test("an idle Velopack install and a Ready Linux package start nothing", () async {
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: _windowsBuild,
        isAppImage: false,
        channel: DesktopReleaseChannel.stable,
      );
      final idle = service();
      addTearDown(idle.dispose);
      await idle.applyDownloadedUpdate(restart: false);

      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: _linuxBuild,
        isAppImage: false,
        channel: DesktopReleaseChannel.stable,
      );
      bundleSource.installed = _linuxBuild.copyWith(version: "1.8.5");
      final package = service();
      addTearDown(package.dispose);
      await package.check(userStarted: true);
      expect(package.currentState, isA<DesktopUpdateReady>());
      await package.applyDownloadedUpdate(restart: true);
      await package.applyDownloadedUpdate(restart: false);

      verifyNever(() => velopackApi.applyPendingRelease(restart: any(named: "restart")));
      verifyNever(() => instanceRepository.writeRestartedFrom(version: any(named: "version")));
    });
  });

  group("prepareRestartToUpdate", () {
    test("a Linux package relaunches the installed package", () async {
      final updates = service();
      addTearDown(updates.dispose);
      await updates.prepareRestartToUpdate();
      verify(() => relaunchApi.relaunchInstalledPackage()).called(1);
    });

    test("every install kind records the version it restarts from", () async {
      for (final os in [DesktopBundleOs.linux, DesktopBundleOs.macos, DesktopBundleOs.windows]) {
        bundleSource = _FakeInstalledDesktopBundleSource(
          compiledIdentity: _linuxBuild.copyWith(os: os),
          isAppImage: false,
          channel: DesktopReleaseChannel.stable,
        );
        final updates = service();
        addTearDown(updates.dispose);
        await updates.prepareRestartToUpdate();
      }
      verify(
        () => instanceRepository.writeRestartedFrom(
          version: const DesktopUpdateVersion(version: "1.8.4", internalBuildNumber: null),
        ),
      ).called(3);
    });

    test("other install kinds do nothing before the helper stops", () async {
      bundleSource = _FakeInstalledDesktopBundleSource(
        compiledIdentity: _linuxBuild.copyWith(os: DesktopBundleOs.macos),
        isAppImage: false,
        channel: DesktopReleaseChannel.stable,
      );
      final updates = service();
      addTearDown(updates.dispose);
      await updates.prepareRestartToUpdate();
      verifyNever(() => relaunchApi.relaunchInstalledPackage());
    });
  });

  group("takeUpdatedVersion", () {
    test("a launch on another version than the restart left from names it, once", () async {
      when(
        () => instanceRepository.readRestartedFrom(),
      ).thenAnswer((_) async => const DesktopUpdateVersion(version: "1.8.3", internalBuildNumber: null));
      final updates = service();
      addTearDown(updates.dispose);

      expect(
        await updates.takeUpdatedVersion(),
        const DesktopUpdateVersion(version: "1.8.4", internalBuildNumber: null),
      );
      verify(() => instanceRepository.clearRestartedFrom()).called(1);
    });

    test("a failed update relaunches on the same version and says nothing", () async {
      when(
        () => instanceRepository.readRestartedFrom(),
      ).thenAnswer((_) async => const DesktopUpdateVersion(version: "1.8.4", internalBuildNumber: null));
      final updates = service();
      addTearDown(updates.dispose);

      expect(await updates.takeUpdatedVersion(), isNull);
      verify(() => instanceRepository.clearRestartedFrom()).called(1);
    });

    test("an ordinary launch says nothing", () async {
      final updates = service();
      addTearDown(updates.dispose);

      expect(await updates.takeUpdatedVersion(), isNull);
      verifyNever(() => instanceRepository.clearRestartedFrom());
    });
  });
}

const DesktopBundleIdentity _linuxBuild = DesktopBundleIdentity(
  version: "1.8.4",
  buildNumber: 24,
  sourceSha: "source",
  os: DesktopBundleOs.linux,
  architecture: DesktopBundleArchitecture.x64,
);

final DesktopBundleIdentity _windowsBuild = _linuxBuild.copyWith(os: DesktopBundleOs.windows);

final DesktopUpdateFeed _feed = DesktopUpdateFeed(bytes: Uint8List.fromList([1, 2, 3]), signature: "signature");

const VelopackStagedRelease _release = VelopackStagedRelease(
  fileName: "sesori-desktop-1.8.5-stable-full.nupkg",
  version: "1.8.5",
);

class _FakeInstalledDesktopBundleSource({
  @override required final DesktopBundleIdentity? compiledIdentity,
  @override required final bool isAppImage,
  @override required final DesktopReleaseChannel channel,
}) implements InstalledDesktopBundleSource {
  late DesktopBundleIdentity installed = compiledIdentity ?? _linuxBuild;
  Object? readError;
  int reads = 0;

  @override
  String get velopackLibraryPath => "velopack_libc.dll";

  @override
  DesktopBundleIdentity readInstalledIdentity() {
    reads++;
    final Object? error = readError;
    if (error != null) {
      throw error;
    }
    return installed;
  }
}

class _MockDesktopRelaunchApi() extends Mock implements DesktopRelaunchApi;

class _MockDesktopInstanceRepository() extends Mock implements DesktopInstanceRepository;

class _MockDesktopUpdateFeedApi() extends Mock implements DesktopUpdateFeedApi;

class _MockDesktopUpdateFeedValidator() extends Mock implements DesktopUpdateFeedValidator;

class _MockVelopackUpdateApi() extends Mock implements VelopackUpdateApi;

class _MockSparkleUpdateEngine() extends Mock implements SparkleUpdateEngine;

void _reportBytes({required _MockDesktopUpdateFeedApi feedApi, required int received, required int total}) {
  when(
    () => feedApi.downloadPackage(
      identity: any(named: "identity"),
      fileName: any(named: "fileName"),
      destination: any(named: "destination"),
      onProgress: any(named: "onProgress"),
    ),
  ).thenAnswer((invocation) async {
    if (invocation.namedArguments[#onProgress]
        case final void Function({
              required int received,
              required int total,
            })
            onProgress) {
      onProgress(received: received, total: total);
    }
  });
}

List<String> _recordProgress({required DesktopUpdateService updates}) {
  final List<String> seen = [];
  final subscription = updates.progress.listen(
    (progress) => seen.add(
      switch (progress) {
        null => "none",
        DesktopUpdateDownloading(:final version, :final internalBuildNumber, bytes: null) =>
          "$version ($internalBuildNumber) downloading",
        DesktopUpdateDownloading(
          :final version,
          :final internalBuildNumber,
          bytes: DesktopUpdateDownloadBytes(:final received, :final total),
        ) =>
          "$version ($internalBuildNumber) $received/$total",
        DesktopUpdatePreparing(:final version, :final internalBuildNumber) =>
          "$version ($internalBuildNumber) preparing",
      },
    ),
  );
  addTearDown(subscription.cancel);
  return seen;
}
