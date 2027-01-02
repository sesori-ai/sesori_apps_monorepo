import "dart:async";
import "dart:io";

import "package:http/http.dart" as http;
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_desktop_core/src/api/app_log_storage.dart";
import "package:sesori_desktop_core/src/api/rotating_file_storage.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../support/bridge_id_storage.dart";

void main() {
  group("BridgeControlCubit", () {
    late _FakeBridgeProcessService processService;
    late BridgeStatusTracker statusTracker;
    late _FakeSystemTray systemTray;
    late _FakeWindowHost windowHost;
    late _FakeWindowBoundsService windowBoundsService;
    late _FakeDesktopApplicationTerminator applicationTerminator;
    late _FakeBridgeProcessLogRepository logRepository;
    late _FakeDesktopInstanceService instanceService;
    late _FakeDesktopRelayConnectionService relayConnectionService;
    late _FakeDesktopBridgeTakeoverOrchestrator takeoverOrchestrator;
    late DesktopLogoutTracker logoutTracker;
    late _FakeUrlLauncher urlLauncher;
    late _FakeLaunchAtLogin launchAtLogin;
    late _FakeRestartImpactService restartImpact;
    late _FakeInstalledDesktopBundleSource bundleSource;
    late _FakeDesktopRelaunchApi relaunchApi;
    late DesktopUpdateService updateService;
    late DesktopExitOrchestrator exitOrchestrator;
    late BridgeControlCubit cubit;

    late _UnusedSparkleUpdateEngine sparkleEngine;

    setUp(() {
      sparkleEngine = _UnusedSparkleUpdateEngine();
      processService = _FakeBridgeProcessService();
      statusTracker = BridgeStatusTracker(bridgeIdStorage: MemoryBridgeIdStorage());
      systemTray = _FakeSystemTray();
      windowHost = _FakeWindowHost();
      windowBoundsService = _FakeWindowBoundsService();
      applicationTerminator = _FakeDesktopApplicationTerminator();
      logRepository = _FakeBridgeProcessLogRepository();
      instanceService = _FakeDesktopInstanceService();
      relayConnectionService = _FakeDesktopRelayConnectionService();
      takeoverOrchestrator = _FakeDesktopBridgeTakeoverOrchestrator();
      logoutTracker = DesktopLogoutTracker();
      urlLauncher = _FakeUrlLauncher();
      launchAtLogin = _FakeLaunchAtLogin();
      restartImpact = _FakeRestartImpactService();
      bundleSource = _FakeInstalledDesktopBundleSource();
      relaunchApi = _FakeDesktopRelaunchApi();
      updateService = DesktopUpdateService(
        // A Linux package never reaches the Velopack engine.
        updateRepository: DesktopUpdateRepository(
          bundleSource: bundleSource,
          relaunchApi: relaunchApi,
          feedApi: DesktopUpdateFeedApi(client: http.Client(), bundleSource: bundleSource),
          feedValidator: DesktopUpdateFeedValidator(),
          velopackApi: VelopackUpdateApi(
            bundleSource: bundleSource,
            applicationSupportDirectory: _LogDirectory(root: Directory.systemTemp),
          ),
          sparkleEngine: sparkleEngine,
        ),
        instanceRepository: _RecordingDesktopInstanceRepository(),
      );
      exitOrchestrator = DesktopExitOrchestrator(processService: processService, updateService: updateService);
      cubit = BridgeControlCubit(
        processService: processService,
        statusTracker: statusTracker,
        systemTray: systemTray,
        windowHost: windowHost,
        windowBoundsService: windowBoundsService,
        applicationTerminator: applicationTerminator,
        logRepository: logRepository,
        instanceService: instanceService,
        relayConnectionService: relayConnectionService,
        takeoverOrchestrator: takeoverOrchestrator,
        logoutTracker: logoutTracker,
        urlLauncher: urlLauncher,
        launchAtLogin: launchAtLogin,
        updateService: updateService,
        exitOrchestrator: exitOrchestrator,
        restartImpactService: restartImpact,
        hiddenLaunch: false,
      );
    });

    tearDown(() async {
      setLogSink(sink: const StdoutLogSink());
      await cubit.close();
      await processService.disposeFake();
      await statusTracker.dispose();
      await systemTray.disposeFake();
      await windowHost.disposeFake();
      await instanceService.disposeFake();
      await logoutTracker.dispose();
      await updateService.dispose();
    });

    test("a live helper waiting for the server stays starting until readiness", () async {
      await cubit.initialize();
      statusTracker.markHelperConnected();
      processService.emit(state: const BridgeProcessRunning(pid: 123), desiredState: BridgeProcessDesiredState.on);
      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.waitingForServer,
          relay: ControlRelayConnectionState.disconnected,
          unhealthyPlugins: [],
        ),
      );
      await pumpEventQueue();
      expect(cubit.state.statusLabel, "Starting — waiting for server (retrying every minute)");
      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.ready,
          relay: ControlRelayConnectionState.connected,
          unhealthyPlugins: [],
        ),
      );
      await pumpEventQueue();
      expect(cubit.state.statusLabel, "Connected");
    });

    test("a temporary desktop token failure shows an authentication wait", () async {
      await cubit.initialize();
      statusTracker.markHelperConnected();
      processService.emit(state: const BridgeProcessRunning(pid: 123), desiredState: BridgeProcessDesiredState.on);
      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.waitingForAuthentication,
          relay: ControlRelayConnectionState.disconnected,
          unhealthyPlugins: [],
        ),
      );
      await pumpEventQueue();
      expect(cubit.state.statusLabel, "Starting — waiting for desktop authentication (retrying every minute)");
    });

    test("initializes a typed tray menu and reacts to process/status snapshots", () async {
      await cubit.initialize();

      expect(cubit.state.trayAvailability, SystemTrayAvailability.available);
      expect(_textLabels(menu: systemTray.menus.last), containsAll(<String>["Bridge: Off", "Active sessions: 0"]));
      expect(_command(menu: systemTray.menus.last, command: SystemTrayCommand.openWindow).label, "Open Sesori");
      expect(_command(menu: systemTray.menus.last, command: SystemTrayCommand.toggleBridge).label, "Turn Bridge On");
      expect(cubit.state.launchAtLoginEnabled, isFalse);
      expect(
        _command(menu: systemTray.menus.last, command: SystemTrayCommand.toggleLaunchAtLogin).label,
        "Enable Launch at Login",
      );

      statusTracker.markHelperConnected();
      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.ready,
          relay: ControlRelayConnectionState.connected,
          unhealthyPlugins: [
            ControlUnhealthyPlugin(
              displayName: "Pi",
              state: ControlUnhealthyPluginState.degraded,
              actionHint: "Verify the Pi binary.",
            ),
          ],
          activeSessionCount: 3,
        ),
      );
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      await pumpEventQueue(times: 2);

      expect(
        _textLabels(menu: systemTray.menus.last),
        containsAll(<String>["Bridge: Degraded · Pi", "Active sessions: 3"]),
      );
      expect(_command(menu: systemTray.menus.last, command: SystemTrayCommand.toggleBridge).label, "Turn Bridge Off");
    });

    test("names unhealthy plugins and carries their hints only while otherwise connected", () async {
      await cubit.initialize();
      statusTracker.markHelperConnected();
      processService.emit(state: const BridgeProcessRunning(pid: 42), desiredState: BridgeProcessDesiredState.on);
      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.ready,
          relay: ControlRelayConnectionState.connected,
          unhealthyPlugins: [
            ControlUnhealthyPlugin(
              displayName: "Pi",
              state: ControlUnhealthyPluginState.degraded,
              actionHint: "Verify the Pi binary.",
            ),
          ],
        ),
      );
      await pumpEventQueue();
      expect(cubit.state.statusLabel, "Degraded · Pi");
      expect(cubit.state.statusDetail, "Verify the Pi binary.");

      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.ready,
          relay: ControlRelayConnectionState.connected,
          unhealthyPlugins: [
            ControlUnhealthyPlugin(
              displayName: "Pi",
              state: ControlUnhealthyPluginState.degraded,
              actionHint: "Verify the Pi binary.",
            ),
            ControlUnhealthyPlugin(displayName: "Codex", state: ControlUnhealthyPluginState.failed, actionHint: null),
            ControlUnhealthyPlugin(
              displayName: "Cursor",
              state: ControlUnhealthyPluginState.degraded,
              actionHint: "Sign in again.",
            ),
          ],
        ),
      );
      await pumpEventQueue();
      // Mixed states lead with the worst and keep each name under its own state.
      expect(cubit.state.statusLabel, "Failed · Codex; Degraded · Pi, Cursor");
      expect(cubit.state.statusDetail, "Pi: Verify the Pi binary.\nCursor: Sign in again.");

      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.ready,
          relay: ControlRelayConnectionState.connected,
          unhealthyPlugins: [
            ControlUnhealthyPlugin(
              displayName: "Codex",
              state: ControlUnhealthyPluginState.failed,
              actionHint: "Restart the bridge to retry.",
            ),
          ],
        ),
      );
      await pumpEventQueue();
      expect(cubit.state.statusLabel, "Failed · Codex");
      expect(cubit.state.statusDetail, "Restart the bridge to retry.");

      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.ready,
          relay: ControlRelayConnectionState.disconnected,
          unhealthyPlugins: [
            ControlUnhealthyPlugin(
              displayName: "Pi",
              state: ControlUnhealthyPluginState.degraded,
              actionHint: "Verify the Pi binary.",
            ),
          ],
        ),
      );
      await pumpEventQueue();
      expect(cubit.state.statusLabel, "Reconnecting");
      expect(cubit.state.statusDetail, isNull);

      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.ready,
          relay: ControlRelayConnectionState.connected,
          unhealthyPlugins: [],
        ),
      );
      await pumpEventQueue();
      expect(cubit.state.statusLabel, "Connected");
      expect(cubit.state.statusDetail, isNull);
    });

    test("tray status follows the bridge from off through starting to connected and back off", () async {
      await cubit.initialize();
      expect(systemTray.menus.last.status, SystemTrayStatus.off);

      processService.emit(state: const BridgeProcessStarting(), desiredState: BridgeProcessDesiredState.on);
      await pumpEventQueue();
      expect(systemTray.menus.last.status, SystemTrayStatus.connecting);

      processService.emit(state: const BridgeProcessRunning(pid: 42), desiredState: BridgeProcessDesiredState.on);
      statusTracker.markHelperConnected();
      await pumpEventQueue();
      expect(systemTray.menus.last.status, SystemTrayStatus.connecting);

      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.ready,
          relay: ControlRelayConnectionState.connected,
          unhealthyPlugins: [],
        ),
      );
      await pumpEventQueue();
      expect(systemTray.menus.last.status, SystemTrayStatus.connected);

      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.ready,
          relay: ControlRelayConnectionState.disconnected,
          unhealthyPlugins: [],
        ),
      );
      await pumpEventQueue();
      expect(systemTray.menus.last.status, SystemTrayStatus.connecting);

      // A failed stop leaves the bridge running, so it keeps its live colour.
      processService.emit(state: const BridgeProcessRunning(pid: 42), desiredState: BridgeProcessDesiredState.off);
      await pumpEventQueue();
      expect(systemTray.menus.last.status, SystemTrayStatus.connecting);

      processService.emit(state: const BridgeProcessStopping(pid: 42), desiredState: BridgeProcessDesiredState.off);
      await pumpEventQueue();
      expect(systemTray.menus.last.status, SystemTrayStatus.off);
    });

    test("tray status is red only for states that need the user", () async {
      await cubit.initialize();
      final Map<BridgeProcessState, SystemTrayStatus> expected = <BridgeProcessState, SystemTrayStatus>{
        const BridgeProcessCrashRetryScheduled(exitCode: 1, crashCount: 1, delay: Duration(seconds: 2)):
            SystemTrayStatus.connecting,
        const BridgeProcessStartFailed(message: "Repair Sesori"): SystemTrayStatus.failed,
        const BridgeProcessLoginRequired(): SystemTrayStatus.failed,
        const BridgeProcessContention(): SystemTrayStatus.failed,
        const BridgeProcessCrashGiveUp(exitCode: 1, crashCount: 5): SystemTrayStatus.failed,
        const BridgeProcessStopped(): SystemTrayStatus.failed,
      };
      for (final MapEntry<BridgeProcessState, SystemTrayStatus>(:key, :value) in expected.entries) {
        processService.emit(state: key, desiredState: BridgeProcessDesiredState.on);
        await pumpEventQueue();
        expect(systemTray.menus.last.status, value, reason: "$key while desired On");

        processService.emit(state: key, desiredState: BridgeProcessDesiredState.off);
        await pumpEventQueue();
        expect(systemTray.menus.last.status, SystemTrayStatus.off, reason: "$key while desired Off");
      }

      processService.emit(state: const BridgeProcessRunning(pid: 42), desiredState: BridgeProcessDesiredState.on);
      statusTracker.markHelperConnected();
      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.ready,
          relay: ControlRelayConnectionState.takenOver,
          unhealthyPlugins: [],
        ),
      );
      await pumpEventQueue();
      expect(systemTray.menus.last.status, SystemTrayStatus.failed);
    });

    test("exposes and handles Take Over for local bridge contention", () async {
      processService.emit(
        state: const BridgeProcessContention(),
        desiredState: BridgeProcessDesiredState.on,
      );
      await cubit.initialize();

      expect(_command(menu: systemTray.menus.last, command: SystemTrayCommand.takeOver).label, "Take Over");

      systemTray.emit(command: SystemTrayCommand.takeOver);
      await pumpEventQueue(times: 2);

      expect(takeoverOrchestrator.takeOverCalls, 1);
      expect(
        relayConnectionService.recoverCalls,
        1,
        reason: "the app must leave the replaced bridge's refusal by itself",
      );
    });

    group("Turn Bridge Off", () {
      late List<_ManualTimer> looks;

      Future<void> turnOff() async {
        await runZoned(
          cubit.stopBridge,
          zoneSpecification: ZoneSpecification(
            createTimer: (self, parent, zone, duration, callback) {
              if (duration != BridgeControlCubit.otherBridgeLookDelay) {
                return parent.createTimer(zone, duration, callback);
              }
              final timer = _ManualTimer(callback: callback);
              looks.add(timer);
              return timer;
            },
          ),
        );
        await pumpEventQueue();
      }

      setUp(() => looks = []);

      group("while another bridge runs here", () {
        setUp(() async {
          processService.emit(state: const BridgeProcessContention(), desiredState: BridgeProcessDesiredState.on);
          await cubit.initialize();
        });

        test("ends that one from the menu too, and never starts this one", () async {
          final toggle = _command(menu: systemTray.menus.last, command: SystemTrayCommand.toggleBridge);
          expect(toggle.label, "Turn Bridge Off");
          final gate = processService.otherBridgesGate = Completer();
          systemTray.emit(command: SystemTrayCommand.toggleBridge);
          await pumpEventQueue();
          expect(processService.otherBridgesChecks, [true]);
          expect(instanceService.writes.last, BridgeProcessDesiredState.off);
          expect(processService.stopCalls, 1, reason: "this one must be gone, or it counts as another");
          expect(cubit.state.statusLabel, "Stopping");
          expect(cubit.state.processState, isA<BridgeProcessContention>());

          gate.complete();
          await pumpEventQueue();
          expect(cubit.state.statusLabel, "Off");
          expect(cubit.state.canTakeOver, isFalse);
          expect(cubit.state.toggleTarget, BridgeProcessDesiredState.on);
          expect(processService.startCalls, 0);
          await cubit.close();
        });

        for (final (result, survived) in const [
          (OtherBridgesExitCode.survived, true),
          (null, true),
          (OtherBridgesExitCode.running, false),
        ]) {
          test("never says Off when the answer is $result", () async {
            processService.otherBridges = result;
            await turnOff();
            expect(cubit.state.statusLabel, "Another bridge is running");
            expect(cubit.state.otherBridgeSurvived, survived);
            expect(cubit.state.activity, BridgeControlActivity.idle);
            expect(cubit.state.canTakeOver, isTrue);
            expect(looks, isEmpty);

            // Off again tries again, and Take over ends the notice.
            expect(cubit.state.toggleTarget, BridgeProcessDesiredState.off);
            await turnOff();
            expect(processService.otherBridgesChecks, [true, true]);
            await cubit.takeOver();
            expect(takeoverOrchestrator.takeOverCalls, 1);
            expect(cubit.state.statusLabel, "Off");
            expect(cubit.state.otherBridgeSurvived, isFalse);
          });
        }

        test("never says Off when the check fails", () async {
          processService.otherBridgesError = StateError("failed");
          await turnOff();
          expect(cubit.state.statusLabel, "Another bridge is running");
          expect(cubit.state.otherBridgeSurvived, isTrue);
        });
      });

      group("looks once more later", () {
        setUp(() async {
          processService.emit(
            state: const BridgeProcessRunning(pid: 7),
            desiredState: BridgeProcessDesiredState.on,
          );
          await cubit.initialize();
          await turnOff();
          expect(processService.otherBridgesChecks, isEmpty);
          expect(cubit.state.statusLabel, "Off");
          expect(looks, hasLength(1));
        });

        test("and shows a bridge that was started again, without ending it", () async {
          processService.otherBridges = OtherBridgesExitCode.running;
          looks.single.fire();
          await pumpEventQueue();
          expect(processService.otherBridgesChecks, [false]);
          expect(cubit.state.statusLabel, "Another bridge is running");
          expect(cubit.state.otherBridgeSurvived, isFalse);
          expect(cubit.state.toggleTarget, BridgeProcessDesiredState.off);
          expect(processService.startCalls, 0);
          expect(looks, hasLength(1));
        });

        for (final result in const [OtherBridgesExitCode.none, null]) {
          test("and keeps Off when the answer is $result", () async {
            processService.otherBridges = result;
            looks.single.fire();
            await pumpEventQueue();
            expect(cubit.state.statusLabel, "Off");
            expect(looks, hasLength(1));
          });
        }

        test("but not after another command", () async {
          await cubit.startBridge();
          expect(looks.single.isActive, isFalse);
        });

        test("but not after a sign-out began", () async {
          logoutTracker.markInProgress();
          await pumpEventQueue();
          expect(looks.single.isActive, isFalse);
        });

        test("and a start meanwhile waits for it and drops its answer", () async {
          processService.otherBridges = OtherBridgesExitCode.running;
          final gate = processService.otherBridgesGate = Completer();
          looks.single.fire();
          final start = cubit.startBridge();
          await pumpEventQueue();
          expect(processService.startCalls, 0);
          gate.complete();
          await start;
          expect(processService.startCalls, 1);
          expect(cubit.state.processState, isA<BridgeProcessRunning>());
        });
      });
    });

    test("says that Take over could not end the other bridge until this one starts", () async {
      processService.emit(state: const BridgeProcessContention(), desiredState: BridgeProcessDesiredState.on);
      await cubit.initialize();
      expect(cubit.state.otherBridgeSurvived, isFalse);
      await cubit.takeOver();
      expect(cubit.state.otherBridgeSurvived, isTrue);

      // The app's own check found the other bridge gone.
      processService.emit(state: const BridgeProcessRunning(pid: 7), desiredState: BridgeProcessDesiredState.on);
      await pumpEventQueue();
      expect(cubit.state.otherBridgeSurvived, isFalse);
      processService.emit(state: const BridgeProcessContention(), desiredState: BridgeProcessDesiredState.on);
      await pumpEventQueue();
      expect(cubit.state.otherBridgeSurvived, isFalse, reason: "another bridge later is a new one");
    });

    test("exposes Take Over when the relay was displaced", () async {
      statusTracker.markHelperConnected();
      statusTracker.applyStatus(
        status: const ControlStatus(
          startup: ControlStartupState.ready,
          relay: ControlRelayConnectionState.takenOver,
          unhealthyPlugins: [],
          activeSessionCount: 0,
        ),
      );
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      await cubit.initialize();

      expect(_command(menu: systemTray.menus.last, command: SystemTrayCommand.takeOver).label, "Take Over");
    });

    test("toggle launch-at-login updates the menu only after registration succeeds", () async {
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.toggleLaunchAtLogin);
      await pumpEventQueue(times: 2);

      expect(launchAtLogin.enableCalls, 1);
      expect(launchAtLogin.disableCalls, 0);
      expect(cubit.state.launchAtLoginEnabled, isTrue);
      expect(
        _command(menu: systemTray.menus.last, command: SystemTrayCommand.toggleLaunchAtLogin).label,
        "Disable Launch at Login",
      );

      systemTray.emit(command: SystemTrayCommand.toggleLaunchAtLogin);
      await pumpEventQueue(times: 2);
      expect(launchAtLogin.disableCalls, 1);
      expect(cubit.state.launchAtLoginEnabled, isFalse);
    });

    test("native registration refresh updates both General state and the tray", () async {
      await cubit.initialize();
      final activities = <BridgeControlActivity>[];
      final subscription = cubit.stream.map((state) => state.activity).listen(activities.add);
      addTearDown(subscription.cancel);
      launchAtLogin.enabled = true;
      await cubit.refreshLaunchAtLogin();
      await pumpEventQueue();
      expect(activities, [BridgeControlActivity.configuringLaunchAtLogin, BridgeControlActivity.idle]);
      expect(cubit.state.launchAtLoginEnabled, isTrue);
      expect(
        _command(menu: systemTray.menus.last, command: SystemTrayCommand.toggleLaunchAtLogin).label,
        "Disable Launch at Login",
      );
      expect(cubit.state.activity, BridgeControlActivity.idle);
      expect(launchAtLogin.enableCalls, 0);
      expect(launchAtLogin.disableCalls, 0);
    });

    test("native refresh locks preference writes and releases them after a read failure", () async {
      await cubit.initialize();
      final read = Completer<bool>();
      launchAtLogin.read = read;
      final refresh = cubit.refreshLaunchAtLogin();
      expect(cubit.state.activity, BridgeControlActivity.configuringLaunchAtLogin);
      await cubit.setLaunchAtLogin(enabled: true);
      expect(launchAtLogin.enableCalls, 0);
      read.completeError(StateError("native registration unavailable"), StackTrace.current);
      await refresh;
      expect(cubit.state.activity, BridgeControlActivity.idle);
      expect(cubit.state.launchAtLoginEnabled, isFalse);
    });

    test("a switch setting the same value twice does not invert its intent", () async {
      await cubit.initialize();
      await cubit.setLaunchAtLogin(enabled: true);
      await cubit.setLaunchAtLogin(enabled: true);
      expect(cubit.state.launchAtLoginEnabled, isTrue);
      expect(launchAtLogin.disableCalls, 0);
    });

    test("failed launch-at-login registration remains retryable", () async {
      launchAtLogin.enableError = StateError("login item unavailable");
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.toggleLaunchAtLogin);
      await pumpEventQueue(times: 2);

      expect(launchAtLogin.enableCalls, 1);
      expect(cubit.state.launchAtLoginEnabled, isFalse);
      expect(
        _command(menu: systemTray.menus.last, command: SystemTrayCommand.toggleLaunchAtLogin).label,
        "Enable Launch at Login",
      );
    });

    test("hidden launch shows the window when tray availability is unavailable", () async {
      await cubit.close();
      systemTray.availability = SystemTrayAvailability.unavailable;
      final BridgeControlCubit hiddenCubit = BridgeControlCubit(
        processService: processService,
        statusTracker: statusTracker,
        systemTray: systemTray,
        windowHost: windowHost,
        windowBoundsService: windowBoundsService,
        applicationTerminator: applicationTerminator,
        logRepository: logRepository,
        instanceService: instanceService,
        relayConnectionService: relayConnectionService,
        takeoverOrchestrator: takeoverOrchestrator,
        logoutTracker: logoutTracker,
        urlLauncher: urlLauncher,
        launchAtLogin: launchAtLogin,
        updateService: updateService,
        exitOrchestrator: exitOrchestrator,
        restartImpactService: restartImpact,
        hiddenLaunch: true,
      );
      addTearDown(hiddenCubit.close);

      await hiddenCubit.initialize();

      expect(windowHost.showCalls, 1);
      expect(hiddenCubit.state.trayAvailability, SystemTrayAvailability.unavailable);
    });

    test("hidden bundle refusal stays non-modal, offers tray guidance, and permits explicit retry", () async {
      await cubit.close();
      final BridgeControlCubit hiddenCubit = BridgeControlCubit(
        processService: processService,
        statusTracker: statusTracker,
        systemTray: systemTray,
        windowHost: windowHost,
        windowBoundsService: windowBoundsService,
        applicationTerminator: applicationTerminator,
        logRepository: logRepository,
        instanceService: instanceService,
        relayConnectionService: relayConnectionService,
        takeoverOrchestrator: takeoverOrchestrator,
        logoutTracker: logoutTracker,
        urlLauncher: urlLauncher,
        launchAtLogin: launchAtLogin,
        updateService: updateService,
        exitOrchestrator: exitOrchestrator,
        restartImpactService: restartImpact,
        hiddenLaunch: true,
      );
      addTearDown(hiddenCubit.close);
      await hiddenCubit.initialize();
      processService.emit(
        state: const BridgeProcessStartFailed(message: "Restart Sesori or reinstall the matching desktop download."),
        desiredState: BridgeProcessDesiredState.on,
      );
      await pumpEventQueue();

      expect(hiddenCubit.state.processState, isA<BridgeProcessStartFailed>());
      expect(hiddenCubit.state.statusLabel, "Repair required");
      expect(_textLabels(menu: systemTray.menus.last), contains("Bridge: ${hiddenCubit.state.statusLabel}"));
      expect(_command(menu: systemTray.menus.last, command: SystemTrayCommand.toggleBridge).label, "Turn Bridge On");
      expect(windowHost.showCalls, 0);
      expect(processService.startCalls, 0);

      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue();

      expect(processService.startCalls, 1);
      expect(processService.stopCalls, 0);
      expect(windowHost.showCalls, 0);
    });

    test("reports window-only fallback when no usable tray host exists", () async {
      systemTray.availability = SystemTrayAvailability.unavailable;

      await cubit.initialize();

      expect(cubit.state.trayAvailability, SystemTrayAvailability.unavailable);
      expect(systemTray.setMenuCalls, 0);
      expect(applicationTerminator.terminations, 0);
    });

    test("reports window-only fallback when tray initialization throws", () async {
      systemTray.initializeError = StateError("tray plugin unavailable");

      await cubit.initialize();

      expect(cubit.state.trayAvailability, SystemTrayAvailability.unavailable);
      expect(applicationTerminator.terminations, 0);
    });

    test("Open and native close route through the window host when the tray is available", () async {
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.openWindow);
      await pumpEventQueue(times: 2);
      expect(windowHost.showCalls, 1);

      windowHost.emit(event: WindowHostEvent.closeRequested);
      await pumpEventQueue(times: 2);
      expect(windowHost.hideCalls, 1);
      expect(applicationTerminator.terminations, 0);
    });

    test("tray-backed close hides while a lifecycle operation is pending", () async {
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      final Completer<void> stopGate = Completer<void>();
      processService.stopGate = stopGate;
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue();
      windowHost.emit(event: WindowHostEvent.closeRequested);
      await pumpEventQueue();

      expect(cubit.state.activity, BridgeControlActivity.toggling);
      expect(windowHost.hideCalls, 1);
      stopGate.complete();
      await pumpEventQueue(times: 2);
    });

    test("no-tray close waits for a lifecycle operation before safe Quit", () async {
      systemTray.availability = SystemTrayAvailability.unavailable;
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      final Completer<void> stopGate = Completer<void>();
      processService.stopGate = stopGate;
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue();
      windowHost.emit(event: WindowHostEvent.closeRequested);
      await pumpEventQueue();
      expect(applicationTerminator.terminations, 0);

      stopGate.complete();
      await pumpEventQueue(times: 3);
      expect(processService.stopCalls, 2);
      expect(applicationTerminator.terminations, 1);
    });

    test("a system quit request quits safely even when the tray is available", () async {
      await cubit.initialize();

      windowHost.emit(event: WindowHostEvent.quitRequested);
      await pumpEventQueue(times: 2);

      expect(processService.stopCalls, 1);
      expect(windowHost.hideCalls, 0);
      expect(applicationTerminator.terminations, 1);
    });

    test("a system quit request waits for a lifecycle operation, then quits once", () async {
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      final Completer<void> stopGate = Completer<void>();
      processService.stopGate = stopGate;
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue();
      windowHost.emit(event: WindowHostEvent.quitRequested);
      windowHost.emit(event: WindowHostEvent.quitRequested);
      await pumpEventQueue();
      expect(applicationTerminator.terminations, 0);

      stopGate.complete();
      await pumpEventQueue(times: 3);
      expect(windowHost.hideCalls, 0);
      expect(applicationTerminator.terminations, 1);
    });

    test("a failed quit declines the system quit request and keeps the app running", () async {
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      processService.stopError = StateError("bridge remained alive");
      await cubit.initialize();

      windowHost.emit(event: WindowHostEvent.quitRequested);
      await pumpEventQueue(times: 2);

      expect(applicationTerminator.terminations, 0);
      expect(applicationTerminator.cancellations, 1);
      expect(cubit.state.activity, BridgeControlActivity.idle);
    });

    test("logout status locks lifecycle controls until local auth clears", () async {
      await cubit.initialize();

      logoutTracker.markInProgress();
      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue();

      expect(cubit.state.activity, BridgeControlActivity.signingOut);
      expect(processService.startCalls, 0);

      logoutTracker.markIdle();
      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue(times: 2);
      expect(processService.startCalls, 1);
    });

    test("the app menu's Check for Updates… shows the window and checks", () async {
      await cubit.initialize();
      bundleSource.installed = _installedUpdate;

      sparkleEngine.menuChecks.add(null);
      await pumpEventQueue();

      expect(windowHost.showCalls, 1);
      expect(updateService.currentState, isA<DesktopUpdateReady>());
    });

    test("a second-launch focus request restores and focuses the window", () async {
      await cubit.initialize();

      instanceService.emitFocusRequest();
      await pumpEventQueue(times: 2);

      expect(windowHost.showCalls, 1);
    });

    test("native close safely quits instead of hiding without a tray host", () async {
      systemTray.availability = SystemTrayAvailability.unavailable;
      await cubit.initialize();

      windowHost.emit(event: WindowHostEvent.closeRequested);
      await pumpEventQueue(times: 2);

      expect(processService.stopCalls, 1);
      expect(windowHost.hideCalls, 0);
      expect(applicationTerminator.terminations, 1);
    });

    test("Open Logs launches the repository-owned local file URI", () async {
      expect(await cubit.openLogs(), isTrue);

      expect(urlLauncher.launched, <Uri>[Uri.directory("/tmp/sesori/logs")]);
    });

    test("toggle commands drive desired On and Off through the process service", () async {
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue(times: 2);
      expect(processService.startCalls, 1);
      expect(processService.desiredState, BridgeProcessDesiredState.on);

      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue(times: 2);
      expect(processService.stopCalls, 1);
      expect(processService.desiredState, BridgeProcessDesiredState.off);
      expect(instanceService.writes, <BridgeProcessDesiredState>[
        BridgeProcessDesiredState.on,
        BridgeProcessDesiredState.off,
      ]);
    });

    test("explicit Start persists On and retries a stopped desired-On bridge", () async {
      processService.emit(
        state: const BridgeProcessStopped(),
        desiredState: BridgeProcessDesiredState.on,
      );
      await cubit.initialize();

      await cubit.startBridge();

      expect(processService.startCalls, 1);
      expect(processService.desiredState, BridgeProcessDesiredState.on);
      expect(instanceService.writes, <BridgeProcessDesiredState>[BridgeProcessDesiredState.on]);
    });

    test("explicit Stop persists Off even when the helper has already stopped", () async {
      await cubit.initialize();
      await cubit.stopBridge();
      expect(processService.startCalls, 0);
      expect(processService.stopCalls, 1);
      expect(instanceService.writes, <BridgeProcessDesiredState>[BridgeProcessDesiredState.off]);
    });

    test("connection recovery starts the helper and reconnects the relay", () async {
      await cubit.initialize();

      await cubit.recoverConnection();

      expect(processService.startCalls, 1);
      expect(relayConnectionService.recoverCalls, 1);
    });

    test("does not recover either owner while logout locks controls", () async {
      await cubit.initialize();
      relayConnectionService.recoverCalls = 0;
      logoutTracker.markInProgress();
      await pumpEventQueue();

      await cubit.recoverConnection();

      expect(processService.startCalls, 0);
      expect(relayConnectionService.recoverCalls, 0);
    });

    test("a failed start leaves the next toggle targeted at retrying start", () async {
      processService.startError = StateError("spawn failed");
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue(times: 2);

      expect(processService.startCalls, 1);
      expect(processService.desiredState, BridgeProcessDesiredState.on);
      expect(_command(menu: systemTray.menus.last, command: SystemTrayCommand.toggleBridge).label, "Turn Bridge On");

      processService.startError = null;
      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue(times: 2);
      expect(processService.startCalls, 2);
      expect(processService.stopCalls, 0);
    });

    test("failed Off persistence leaves the helper running and the toggle retryable", () async {
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      instanceService.writeError = StateError("application support is read-only");
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue(times: 2);

      expect(instanceService.writes, <BridgeProcessDesiredState>[BridgeProcessDesiredState.off]);
      expect(processService.stopCalls, 0);
      expect(processService.desiredState, BridgeProcessDesiredState.on);
      expect(_command(menu: systemTray.menus.last, command: SystemTrayCommand.toggleBridge).label, "Turn Bridge Off");

      instanceService.writeError = null;
      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue(times: 2);
      expect(processService.stopCalls, 1);
    });

    test("a failed stop leaves the next toggle targeted at retrying stop", () async {
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      processService.stopError = StateError("stop failed");
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue(times: 2);

      expect(processService.stopCalls, 1);
      expect(processService.desiredState, BridgeProcessDesiredState.off);
      expect(_command(menu: systemTray.menus.last, command: SystemTrayCommand.toggleBridge).label, "Turn Bridge Off");

      processService.stopError = null;
      systemTray.emit(command: SystemTrayCommand.toggleBridge);
      await pumpEventQueue(times: 2);
      expect(processService.stopCalls, 2);
      expect(processService.startCalls, 0);
    });

    test("Quit preserves a persisted On intent while stopping the helper", () async {
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.quit);
      await pumpEventQueue(times: 2);

      expect(instanceService.cancelRestoreCalls, 1);
      expect(instanceService.writes, isEmpty);
      expect(processService.stopCalls, 1);
      expect(applicationTerminator.terminations, 1);
      expect(systemTray.disposeCalls, 1);
      expect(windowBoundsService.disposeCalls, 1);
      expect(cubit.state.activity, BridgeControlActivity.quitting);
    });

    test("Quit terminates only after expected bridge stop completes", () async {
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      final Completer<void> stopGate = Completer<void>();
      processService.stopGate = stopGate;
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.quit);
      await pumpEventQueue(times: 2);

      expect(instanceService.cancelRestoreCalls, 1);
      expect(processService.stopCalls, 1);
      expect(applicationTerminator.terminations, 0);
      expect(systemTray.disposeCalls, 0);

      stopGate.complete();
      await pumpEventQueue(times: 2);

      expect(systemTray.disposeCalls, 1);
      expect(windowBoundsService.disposeCalls, 1);
      expect(windowHost.disposeCalls, 1);
      expect(instanceService.writes, isEmpty);
      expect(applicationTerminator.terminations, 1);
      expect(cubit.state.activity, BridgeControlActivity.quitting);
    });

    test("tray Quit flushes a pending resize before disposing the native window", () async {
      await cubit.close();
      final boundsRepository = _RecordingDesktopInstanceRepository();
      final boundsService = WindowBoundsService.test(
        windowHost: windowHost,
        repository: boundsRepository,
        persistenceDebounce: const Duration(hours: 1),
      );
      await boundsService.initializeWindow(hidden: false);
      const latestBounds = WindowBounds(left: 30, top: 40, width: 900, height: 700);
      windowHost.bounds = latestBounds;
      final quittingCubit = BridgeControlCubit(
        processService: processService,
        statusTracker: statusTracker,
        systemTray: systemTray,
        windowHost: windowHost,
        windowBoundsService: boundsService,
        applicationTerminator: applicationTerminator,
        logRepository: logRepository,
        instanceService: instanceService,
        relayConnectionService: relayConnectionService,
        takeoverOrchestrator: takeoverOrchestrator,
        logoutTracker: logoutTracker,
        urlLauncher: urlLauncher,
        launchAtLogin: launchAtLogin,
        updateService: updateService,
        exitOrchestrator: exitOrchestrator,
        restartImpactService: restartImpact,
        hiddenLaunch: false,
      );
      addTearDown(quittingCubit.close);
      addTearDown(boundsService.dispose);
      await quittingCubit.initialize();

      windowHost.emit(event: WindowHostEvent.resized);
      systemTray.emit(command: SystemTrayCommand.quit);
      await pumpEventQueue(times: 3);

      expect(boundsRepository.windowBoundsWrites, <WindowBounds>[latestBounds]);
      expect(windowHost.disposeCalls, 1);
      expect(applicationTerminator.terminations, 1);
    });

    test("Quit waits for final cleanup diagnostics before terminating", () async {
      final sink = _PendingLogSink();
      setLogSink(sink: sink);
      windowHost.disposeError = StateError("window cleanup /tmp/context");
      await cubit.initialize();
      final quitting = cubit.quit();
      await sink.started.future;
      expect(windowHost.disposeCalls, 1);
      expect(applicationTerminator.terminations, 0);
      expect(sink.records.last.message, "Failed to dispose the desktop window host during quit");
      expect(sink.records.last.diagnosticError, contains("window cleanup /tmp/context"));
      sink.pending.complete();
      await quitting;
      expect(applicationTerminator.terminations, 1);
    });

    test("Quit persists the final cleanup record before the termination callback", () async {
      final root = Directory.systemTemp.createTempSync("sesori_quit_logs_");
      addTearDown(() {
        setLogSink(sink: const StdoutLogSink());
        root.deleteSync(recursive: true);
      });
      setLogSink(
        sink: AppLogStorage.forTesting(
          applicationSupportDirectory: _LogDirectory(root: root),
          storage: RotatingFileStorage.forTesting(
            fileName: "app.log",
            maxFileBytes: 8192,
            isWindows: true,
            setPermissions: ({required path, required mode}) async {},
          ),
          reportFailure: fail,
        ),
      );
      windowHost.disposeError = StateError("final cleanup /tmp/context");
      applicationTerminator.beforeTerminate = () {
        final persisted = File("${root.path}/logs/app.log").readAsStringSync();
        expect(persisted, contains("Failed to dispose the desktop window host during quit"));
        expect(persisted, contains("final cleanup /tmp/context"));
      };
      await cubit.initialize();
      await cubit.quit();
      expect(applicationTerminator.terminations, 1);
    });

    test("Restart to Update appears in the tray only once an update is installed", () async {
      await cubit.initialize();
      expect(
        systemTray.menus.last.entries.whereType<SystemTrayCommandItem>().map((item) => item.command),
        isNot(contains(SystemTrayCommand.restartToUpdate)),
      );

      bundleSource.installed = _installedUpdate;
      await updateService.check(userStarted: true);
      await pumpEventQueue();

      expect(
        _command(menu: systemTray.menus.last, command: SystemTrayCommand.restartToUpdate).label,
        "Restart to Update",
      );
    });

    test("tray Restart to Update relaunches the package before stopping the helper, then exits", () async {
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      final Completer<void> stopGate = Completer<void>();
      processService.stopGate = stopGate;
      bundleSource.installed = _installedUpdate;
      await updateService.check(userStarted: true);
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.restartToUpdate);
      await pumpEventQueue(times: 2);
      expect(relaunchApi.relaunches, 1);
      expect(processService.stopCalls, 1);
      expect(applicationTerminator.terminations, 0);

      stopGate.complete();
      await pumpEventQueue(times: 3);

      expect(relaunchApi.relaunches, 1);
      expect(instanceService.writes, isEmpty);
      expect(applicationTerminator.terminations, 1);
    });

    group("asking before a restart", () {
      late List<DesktopRestartQuestion> questions;

      setUp(() async {
        processService.emit(
          state: const BridgeProcessRunning(pid: 42),
          desiredState: BridgeProcessDesiredState.on,
        );
        bundleSource.installed = _installedUpdate;
        await updateService.check(userStarted: true);
        await cubit.initialize();
        questions = [];
        final asked = cubit.restartQuestions.listen(questions.add);
        addTearDown(asked.cancel);
      });

      for (final (what, impact, whenIdle) in [
        (
          "a command runs",
          _nothingLost.copyWith(commandCount: 1),
          const WhenIdleRestart.untilNothingIsLost(quietPluginIds: []),
        ),
        (
          "a chat nobody goes on with is mid-turn",
          _nothingLost.copyWith(cutOffChatCount: 1),
          const WhenIdleRestart.untilNothingIsLost(quietPluginIds: []),
        ),
        ("the bridge can't say", null, const WhenIdleRestart.notOffered()),
      ]) {
        test("the tray's restart asks in the window when $what", () async {
          restartImpact.wait = Future.value(impact == null ? null : _wait(impact: impact));
          final shown = windowHost.showCalls;

          systemTray.emit(command: SystemTrayCommand.restartToUpdate);
          await pumpEventQueue();

          expect(questions, [(impact: impact, impactIncomplete: false, unsentFileCount: 0, whenIdle: whenIdle)]);
          expect(windowHost.showCalls, shown + 1);
          expect(relaunchApi.relaunches, 0);
          expect(cubit.state.activity, BridgeControlActivity.idle);

          // The count is bound when the question is answered, not when it is
          // asked, so a later ask can't change it.
          expect(cubit.state.stoppingCommandCount, 0);
          await cubit.restartToUpdate(stoppingCommandCount: impact?.commandCount ?? 0);
          expect(relaunchApi.relaunches, 1);
          expect(cubit.state.stoppingCommandCount, impact?.commandCount ?? 0);
        });
      }

      test("the helper going offline drops the stopping command count", () async {
        statusTracker.markHelperConnected();
        restartImpact.wait = Future.value(_wait(impact: _nothingLost.copyWith(commandCount: 3)));

        systemTray.emit(command: SystemTrayCommand.restartToUpdate);
        await pumpEventQueue();
        await cubit.restartToUpdate(stoppingCommandCount: 3);
        expect(cubit.state.stoppingCommandCount, 3);

        statusTracker.markHelperDisconnected();
        await pumpEventQueue();
        expect(cubit.state.stoppingCommandCount, 0);
      });

      test("a harness that didn't say what it runs is asked about, with what is known", () async {
        for (final impact in [_nothingLost, _nothingLost.copyWith(commandCount: 1)]) {
          questions.clear();
          restartImpact.wait = Future.value(_wait(impact: impact, activityUnavailable: true));
          await cubit.askToRestartToUpdate();
          await pumpEventQueue();
          expect(questions, [
            (
              impact: impact,
              impactIncomplete: true,
              unsentFileCount: 0,
              whenIdle: const WhenIdleRestart.untilNothingIsLost(quietPluginIds: []),
            ),
          ]);
        }
        expect(relaunchApi.relaunches, 0);
      });

      test("nothing lost restarts without a question", () async {
        await cubit.askToRestartToUpdate();
        expect(questions, isEmpty);
        expect(relaunchApi.relaunches, 1);
      });

      for (final state in [const BridgeProcessRunning(pid: 42), const BridgeProcessStopped()]) {
        test("files in an unsent message are asked about when the bridge is $state", () async {
          processService.emit(state: state, desiredState: BridgeProcessDesiredState.on);
          restartImpact.unsentFileCount = 2;

          await cubit.askToRestartToUpdate();
          await pumpEventQueue();
          expect(questions.map((question) => question.unsentFileCount), [2]);
          expect(questions.single.impact?.stopsNothing, isTrue);
          // It would restart at once, or has no bridge to wait.
          expect(questions.single.whenIdle, const WhenIdleRestart.notOffered());
          expect(relaunchApi.relaunches, 0);
        });
      }

      for (final (what, wait, whenIdle) in [
        (
          "a running session",
          _wait(sessionCount: 1),
          const WhenIdleRestart.untilNothingIsLost(quietPluginIds: []),
        ),
        (
          "a tool that must be quiet first",
          _wait(quietPluginIds: ["cursor"]),
          const WhenIdleRestart.untilNothingIsLost(quietPluginIds: ["cursor"]),
        ),
        (
          "an activity read that failed",
          _wait(activityUnavailable: true),
          const WhenIdleRestart.untilNothingIsLost(quietPluginIds: []),
        ),
        // It would restart at once and lose the secret.
        (
          "only a secret",
          _wait(impact: _nothingLost.copyWith(secretCount: 1)),
          const WhenIdleRestart.notOffered(),
        ),
      ]) {
        test("unsent files beside $what offer to wait only when the bridge would", () async {
          restartImpact
            ..unsentFileCount = 1
            ..wait = Future.value(wait);
          await cubit.askToRestartToUpdate();
          await pumpEventQueue();
          expect(questions, [
            (impact: wait.impact, impactIncomplete: wait.activityUnavailable, unsentFileCount: 1, whenIdle: whenIdle),
          ]);
        });
      }

      test("a waiting restart is asked about even when nothing is lost", () async {
        const offer = DesktopUpdateOffer.restartWhenIdle(
          update: DesktopUpdateVersion(version: "2.1.0", internalBuildNumber: null),
          waitingFor: null,
        );
        statusTracker
          ..markHelperConnected()
          ..applyUpdateOffer(offer: offer);
        await pumpEventQueue();
        expect(cubit.state.controlStatus.updateOffer, offer);

        await cubit.askToRestartToUpdate();
        await pumpEventQueue();
        expect(questions, [
          (
            impact: _nothingLost,
            impactIncomplete: false,
            unsentFileCount: 0,
            whenIdle: const WhenIdleRestart.notOffered(),
          ),
        ]);
        expect(relaunchApi.relaunches, 0);

        statusTracker.markHelperDisconnected();
        expect(statusTracker.status.updateOffer, const DesktopUpdateOffer.none());
      });

      test("a stopped bridge has nothing to ask about", () async {
        processService.emit(state: const BridgeProcessStopped(), desiredState: BridgeProcessDesiredState.off);
        await cubit.askToRestartToUpdate();
        expect(restartImpact.reads, 0);
        expect(relaunchApi.relaunches, 1);
      });

      test("a remote restart was confirmed on its own device", () async {
        restartImpact.wait = Future.value(null);
        updateService.requestRemoteRestart();
        await pumpEventQueue();
        expect(questions, isEmpty);
        expect(relaunchApi.relaunches, 1);
      });

      test("Quit goes first while the bridge still answers", () async {
        final answer = Completer<RestartWait?>();
        restartImpact.wait = answer.future;
        final asked = cubit.askToRestartToUpdate();
        expect(cubit.state.activity, BridgeControlActivity.checkingRestart);
        // A second click asks nothing new.
        await cubit.askToRestartToUpdate();
        expect(restartImpact.reads, 1);

        await cubit.quit();
        answer.complete(null);
        await asked;
        expect(questions, isEmpty);
        expect(relaunchApi.relaunches, 0);
        expect(applicationTerminator.terminations, 1);
      });
    });

    test("Restart to update names its own activity while the helper stops, unlike Quit", () async {
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      final Completer<void> stopGate = Completer<void>();
      processService.stopGate = stopGate;
      bundleSource.installed = _installedUpdate;
      await updateService.check(userStarted: true);
      await cubit.initialize();

      final restarting = cubit.restartToUpdate();
      await pumpEventQueue(times: 2);
      expect(cubit.state.activity, BridgeControlActivity.restartingToUpdate);
      expect(cubit.state.activity.locksCommands, isTrue);

      // A second request while it runs starts nothing new.
      await cubit.restartToUpdate();
      expect(relaunchApi.relaunches, 1);

      stopGate.complete();
      await restarting;
      expect(applicationTerminator.terminations, 1);
    });

    test("a remote restart restarts to update, except while controls are locked", () async {
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      bundleSource.installed = _installedUpdate;
      await updateService.check(userStarted: true);
      await cubit.initialize();

      logoutTracker.markInProgress();
      updateService.requestRemoteRestart();
      await pumpEventQueue(times: 2);
      expect(relaunchApi.relaunches, 0);

      logoutTracker.markIdle();
      updateService.requestRemoteRestart();
      await pumpEventQueue(times: 2);
      expect(relaunchApi.relaunches, 1);
      expect(processService.stopCalls, 1);
    });

    test("a failed relaunch keeps the app running with its helper untouched", () async {
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      relaunchApi.error = const ProcessException("/usr/bin/sesori-desktop", <String>[]);
      bundleSource.installed = _installedUpdate;
      await updateService.check(userStarted: true);
      await cubit.initialize();

      await cubit.restartToUpdate();

      expect(processService.stopCalls, 0);
      expect(processService.startCalls, 0);
      expect(applicationTerminator.terminations, 0);
      expect(systemTray.disposeCalls, 0);
      expect(cubit.state.activity, BridgeControlActivity.idle);
    });

    test("Quit leaves the app alive when expected bridge stop fails", () async {
      processService.emit(
        state: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
      );
      processService.stopError = StateError("bridge remained alive");
      final sink = _PendingLogSink();
      setLogSink(sink: sink);
      await cubit.initialize();

      systemTray.emit(command: SystemTrayCommand.quit);
      await pumpEventQueue(times: 2);

      expect(applicationTerminator.terminations, 0);
      expect(systemTray.disposeCalls, 0);
      expect(sink.started.isCompleted, isFalse);
      expect(cubit.state.activity, BridgeControlActivity.idle);
    });
  });
}

List<String> _textLabels({required SystemTrayMenu menu}) =>
    menu.entries.whereType<SystemTrayTextItem>().map((item) => item.label).toList(growable: false);

SystemTrayCommandItem _command({required SystemTrayMenu menu, required SystemTrayCommand command}) =>
    menu.entries.whereType<SystemTrayCommandItem>().singleWhere((item) => item.command == command);

class _ManualTimer({required final void Function() _callback}) implements Timer {
  @override
  bool isActive = true;

  @override
  int get tick => 0;

  @override
  void cancel() => isActive = false;

  void fire() {
    isActive = false;
    _callback();
  }
}

class _FakeBridgeProcessService() implements BridgeProcessService {
  final BehaviorSubject<BridgeProcessState> _states = BehaviorSubject<BridgeProcessState>.seeded(
    const BridgeProcessStopped(),
  );
  BridgeProcessDesiredState _desiredState = BridgeProcessDesiredState.off;
  int startCalls = 0;
  int stopCalls = 0;
  Object? startError;
  Completer<void>? stopGate;
  Object? stopError;

  /// Whether each check was to end the bridges it found.
  final List<bool> otherBridgesChecks = [];
  OtherBridgesExitCode? otherBridges = OtherBridgesExitCode.none;
  Completer<void>? otherBridgesGate;
  Object? otherBridgesError;

  @override
  Future<OtherBridgesExitCode?> checkOtherBridges({required bool end}) async {
    otherBridgesChecks.add(end);
    await otherBridgesGate?.future;
    final Object? failure = otherBridgesError;
    if (failure != null) Error.throwWithStackTrace(failure, StackTrace.current);
    return otherBridges;
  }

  @override
  ValueStream<BridgeProcessState> get states => _states.stream;

  @override
  BridgeProcessState get state => _states.value;

  @override
  BridgeProcessDesiredState get desiredState => _desiredState;

  @override
  Future<void> start() async {
    startCalls++;
    _desiredState = BridgeProcessDesiredState.on;
    final Object? failure = startError;
    if (failure != null) {
      _states.add(const BridgeProcessStopped());
      Error.throwWithStackTrace(failure, StackTrace.current);
    }
    _states.add(const BridgeProcessRunning(pid: 42));
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    _desiredState = BridgeProcessDesiredState.off;
    _states.add(const BridgeProcessStopping(pid: 42));
    final Object? failure = stopError;
    if (failure != null) {
      _states.add(const BridgeProcessRunning(pid: 42));
      Error.throwWithStackTrace(failure, StackTrace.current);
    }
    final Completer<void>? gate = stopGate;
    if (gate != null) {
      await gate.future;
    }
    _states.add(const BridgeProcessStopped());
  }

  void emit({required BridgeProcessState state, required BridgeProcessDesiredState desiredState}) {
    _desiredState = desiredState;
    _states.add(state);
  }

  Future<void> disposeFake() => _states.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSystemTray() implements SystemTray {
  final StreamController<SystemTrayCommand> _commands = StreamController<SystemTrayCommand>.broadcast(sync: true);
  final List<SystemTrayMenu> menus = <SystemTrayMenu>[];
  SystemTrayAvailability availability = SystemTrayAvailability.available;
  Object? initializeError;
  int setMenuCalls = 0;
  int disposeCalls = 0;

  @override
  Stream<SystemTrayCommand> get commands => _commands.stream;

  @override
  Future<SystemTrayAvailability> initialize({required SystemTrayMenu menu}) async {
    menus.add(menu);
    final Object? failure = initializeError;
    if (failure != null) {
      Error.throwWithStackTrace(failure, StackTrace.current);
    }
    return availability;
  }

  @override
  Future<void> setMenu({required SystemTrayMenu menu}) async {
    setMenuCalls++;
    menus.add(menu);
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }

  void emit({required SystemTrayCommand command}) {
    _commands.add(command);
  }

  Future<void> disposeFake() => _commands.close();
}

class _FakeWindowHost() implements WindowHost {
  final StreamController<WindowHostEvent> _events = StreamController<WindowHostEvent>.broadcast(sync: true);
  WindowBounds bounds = const WindowBounds(left: 0, top: 0, width: 720, height: 620);
  int showCalls = 0;
  int hideCalls = 0;
  int disposeCalls = 0;
  Object? disposeError;

  @override
  Stream<WindowHostEvent> get events => _events.stream;

  @override
  WindowHostState get currentState => WindowHostState.focused;

  @override
  Stream<WindowHostState> get states => const Stream<WindowHostState>.empty();

  @override
  Future<void> initialize({
    required bool hidden,
    required WindowBounds? initialBounds,
    required WindowSize minimumSize,
  }) async {}

  @override
  Future<WindowBounds> getBounds() async => bounds;

  @override
  Future<void> setBounds({required WindowBounds bounds}) async {}

  @override
  Future<List<WindowBounds>> getDisplayBounds() async => const <WindowBounds>[];

  @override
  Future<void> show() async {
    showCalls++;
  }

  @override
  Future<void> hide() async {
    hideCalls++;
  }

  @override
  Future<void> startDragging() async {}

  @override
  Future<void> toggleZoom() async {}

  @override
  Future<void> setBrightness({required WindowBrightness brightness}) async {}

  @override
  Future<void> dispose() async {
    disposeCalls++;
    if (disposeError case final error?) throw error;
  }

  void emit({required WindowHostEvent event}) {
    _events.add(event);
  }

  Future<void> disposeFake() => _events.close();
}

class _FakeWindowBoundsService() implements WindowBoundsService {
  int disposeCalls = 0;

  @override
  Future<void> initializeWindow({required bool hidden}) async {}

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

const DesktopBundleIdentity _runningIdentity = DesktopBundleIdentity(
  version: "1.8.4",
  buildNumber: 24,
  sourceSha: "running",
  os: DesktopBundleOs.linux,
  architecture: DesktopBundleArchitecture.x64,
);

const DesktopBundleIdentity _installedUpdate = DesktopBundleIdentity(
  version: "1.8.5",
  buildNumber: 25,
  sourceSha: "installed",
  os: DesktopBundleOs.linux,
  architecture: DesktopBundleArchitecture.x64,
);

class _FakeInstalledDesktopBundleSource() implements InstalledDesktopBundleSource {
  DesktopBundleIdentity installed = _runningIdentity;

  @override
  DesktopBundleIdentity? get compiledIdentity => _runningIdentity;

  @override
  DesktopReleaseChannel get channel => DesktopReleaseChannel.stable;

  @override
  bool get isAppImage => false;

  @override
  String get velopackLibraryPath => "unused";

  @override
  DesktopBundleIdentity readInstalledIdentity() => installed;
}

class _FakeDesktopRelaunchApi() implements DesktopRelaunchApi {
  int relaunches = 0;
  Object? error;

  @override
  Future<void> relaunchInstalledPackage() async {
    relaunches++;
    final Object? failure = error;
    if (failure != null) {
      throw failure;
    }
  }
}

class _RecordingDesktopInstanceRepository() implements DesktopInstanceRepository {
  final List<WindowBounds> windowBoundsWrites = <WindowBounds>[];

  @override
  Future<WindowBounds?> readWindowBounds() async => null;

  @override
  Future<void> writeWindowBounds({required WindowBounds bounds}) async {
    windowBoundsWrites.add(bounds);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBridgeProcessLogRepository() implements BridgeProcessLogRepository {
  @override
  Future<Uri> get logDirectoryUri async => Uri.directory("/tmp/sesori/logs");
}

class _FakeDesktopInstanceService() implements DesktopInstanceService {
  final StreamController<void> _focusRequests = StreamController<void>.broadcast(sync: true);
  final List<BridgeProcessDesiredState> writes = <BridgeProcessDesiredState>[];
  int cancelRestoreCalls = 0;
  Object? writeError;

  @override
  Stream<void> get focusRequests => _focusRequests.stream;

  @override
  void cancelPendingBridgeRestore() {
    cancelRestoreCalls++;
  }

  @override
  Future<void> writeBridgeDesiredState({required BridgeProcessDesiredState state}) async {
    writes.add(state);
    final Object? error = writeError;
    if (error != null) {
      throw error;
    }
  }

  void emitFocusRequest() {
    _focusRequests.add(null);
  }

  Future<void> disposeFake() => _focusRequests.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDesktopRelayConnectionService() implements DesktopRelayConnectionService {
  int recoverCalls = 0;

  @override
  Future<void> recoverForAuthenticatedDestination() async {
    recoverCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDesktopBridgeTakeoverOrchestrator() implements DesktopBridgeTakeoverOrchestrator {
  int takeOverCalls = 0;
  Object? takeOverError;

  @override
  Future<void> takeOver() async {
    takeOverCalls++;
    final Object? error = takeOverError;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<void> dispose() async {}
}

class _FakeUrlLauncher() implements UrlLauncher {
  final List<Uri> launched = <Uri>[];

  @override
  Future<bool> launch(Uri url, {UrlLaunchMode mode = UrlLaunchMode.externalApp}) async {
    launched.add(url);
    return true;
  }
}

class _PendingLogSink() implements LogSink {
  final records = <LogRecord>[];
  final started = Completer<void>();
  final pending = Completer<void>();
  @override
  void write({required LogRecord record}) => records.add(record);
  @override
  Future<void> flush() {
    started.complete();
    return pending.future;
  }
}

class _LogDirectory({required final Directory root}) implements DesktopApplicationSupportDirectory {
  @override
  Future<Directory> resolve() async => root;
}

class _FakeDesktopApplicationTerminator() implements DesktopApplicationTerminator {
  int terminations = 0;
  int cancellations = 0;
  void Function()? beforeTerminate;

  @override
  void terminate() {
    beforeTerminate?.call();
    terminations++;
  }

  @override
  void cancelTermination() {
    cancellations++;
  }
}

/// Linux packages never reach Sparkle; only its menu request is played here.
class _UnusedSparkleUpdateEngine() implements SparkleUpdateEngine {
  final StreamController<void> menuChecks = StreamController<void>.broadcast(sync: true);

  @override
  Stream<void> get checkRequests => menuChecks.stream;

  @override
  Stream<SparkleUpdateStage?> get stages => const Stream<SparkleUpdateStage?>.empty();

  @override
  Stream<SparkleDownloadedUpdate> get downloadedUpdates => const Stream<SparkleDownloadedUpdate>.empty();

  @override
  Stream<void> get restartRequests => const Stream<void>.empty();

  @override
  Future<void> start({required Uri feedUri, required bool automaticChecks}) => throw UnimplementedError();

  @override
  Future<void> setAutomaticChecks({required bool enabled}) => throw UnimplementedError();

  @override
  Future<void> checkNow({required bool userStarted}) => throw UnimplementedError();

  @override
  Future<void> installAndRelaunch() => throw UnimplementedError();

  @override
  Future<bool> installNeedsAuthorization() => throw UnimplementedError();
}

class _FakeLaunchAtLogin() implements LaunchAtLogin {
  bool enabled = false;
  int enableCalls = 0;
  int disableCalls = 0;
  Object? enableError;
  Object? disableError;
  Completer<bool>? read;

  @override
  Future<bool> isEnabled() async {
    final pending = read;
    return pending == null ? enabled : await pending.future;
  }

  @override
  Future<void> enable() async {
    enableCalls++;
    final Object? error = enableError;
    if (error != null) {
      throw error;
    }
    enabled = true;
  }

  @override
  Future<void> disable() async {
    disableCalls++;
    final Object? error = disableError;
    if (error != null) {
      throw error;
    }
    enabled = false;
  }
}

const _nothingLost = RestartImpact(
  commandCount: 0,
  commandNames: [],
  subAgentCount: 0,
  subAgentsResumable: true,
  requestCount: 0,
  secretCount: 0,
  scheduledJobCount: 0,
  scheduledJobNames: [],
  unseenPluginIds: [],
  agentTurnRunning: true,
);

RestartWait _wait({
  RestartImpact impact = _nothingLost,
  int sessionCount = 0,
  List<String> quietPluginIds = const [],
  bool activityUnavailable = false,
}) => RestartWait(
  impact: impact,
  sessionCount: sessionCount,
  quietPluginIds: quietPluginIds,
  activityUnavailable: activityUnavailable,
);

class _FakeRestartImpactService() implements DesktopRestartImpactService {
  Future<RestartWait?> wait = Future.value(_wait());
  int reads = 0;

  @override
  int unsentFileCount = 0;

  @override
  Future<RestartWait?> read() {
    reads++;
    return wait;
  }

  @override
  bool restartWhenIdle() => throw UnimplementedError();

  @override
  bool cancelScheduledRestart() => throw UnimplementedError();

  @override
  void handleAnswer({required String id, required RestartWait? wait}) => throw UnimplementedError();
}
