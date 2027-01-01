import "dart:async";
import "dart:io";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop/core/widgets/desktop_bridge_recovery_card.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  setUpAll(() {
    registerFallbackValue(const Stream<List<int>>.empty());
    registerFallbackValue(const ControlPromptRequest(id: "", message: ""));
    registerFallbackValue(SystemTrayMenu(status: SystemTrayStatus.off, entries: const []));
  });

  testWidgets("another bridge ends by itself: this one starts without a click and the Take over card leaves", (
    tester,
  ) async {
    var otherBridgeRuns = true;
    var spawns = 0;
    final answers = <bool>[];
    final exits = StreamController<BridgeProcessExit>.broadcast(sync: true);
    final repository = _ProcessRepository();
    final controlChannel = _ControlChannel();
    final logTracker = _LogTracker();
    final executable = _ExecutableResolver();
    final auth = _AuthSession();
    final commands = _ControlCommands();
    final instance = _InstanceService();
    final relay = _RelayConnection();
    final update = _UpdateService();
    final launchAtLogin = _LaunchAtLogin();
    final bridgeIds = _BridgeIds();
    final tray = _Tray();
    final window = _Window();
    final stdin = _Stdin();
    final status = BridgeStatusTracker(bridgeIdStorage: bridgeIds);
    final prompts = BridgePromptTracker();
    final logout = DesktopLogoutTracker();

    const signedIn = AuthState.authenticated(
      user: AuthUser(
        id: "user-1",
        provider: AuthProvider.github,
        providerUserId: "gh-1",
        providerUsername: "sam",
        email: null,
      ),
    );
    when(() => auth.currentState).thenReturn(signedIn);
    when(() => auth.authStateStream).thenAnswer((_) => BehaviorSubject.seeded(signedIn));
    when(executable.resolve).thenReturn("/app/bridge");
    when(controlChannel.start).thenAnswer((_) async {});
    when(controlChannel.stop).thenAnswer((_) async {});
    when(() => controlChannel.url).thenReturn(Uri.parse("ws://127.0.0.1:41001"));
    when(() => controlChannel.secret).thenReturn("secret");
    when(
      () => logTracker.attach(
        stdout: any(named: "stdout"),
        stderr: any(named: "stderr"),
      ),
    ).thenAnswer((_) async {});
    when(stdin.flush).thenAnswer((_) async {});
    when(() => update.states).thenAnswer((_) => BehaviorSubject.seeded(const DesktopUpdateIdle()));
    when(() => update.currentState).thenReturn(const DesktopUpdateIdle());
    when(() => update.restartRequests).thenAnswer((_) => const Stream.empty());
    when(() => update.remoteRestartRequests).thenAnswer((_) => const Stream.empty());
    when(() => update.checkRequests).thenAnswer((_) => const Stream.empty());
    when(() => instance.focusRequests).thenAnswer((_) => const Stream.empty());
    when(launchAtLogin.isEnabled).thenAnswer((_) async => false);
    when(relay.recoverFromRefusal).thenAnswer((_) async {});
    when(() => tray.commands).thenAnswer((_) => const Stream.empty());
    when(
      () => tray.initialize(menu: any(named: "menu")),
    ).thenAnswer((_) async => SystemTrayAvailability.unavailable);
    when(() => window.events).thenAnswer((_) => const Stream.empty());

    // The helper asks whether to replace a running bridge, and leaves on a no.
    var helperRuns = false;
    void exitWithContention() {
      status.markHelperDisconnected();
      helperRuns = false;
      exits.add(
        BridgeProcessExit(pid: spawns, exitCode: BridgeSupervisedExitCode.bridgeContention.code, expected: false),
      );
    }

    when(() => repository.exits).thenAnswer((_) => exits.stream);
    when(() => repository.isRunning).thenAnswer((_) => helperRuns);
    when(() => repository.activePid).thenAnswer((_) => helperRuns ? spawns : null);
    when(repository.resolveEnvironment).thenAnswer((_) async => {});
    when(repository.stopExpected).thenAnswer((_) async => helperRuns = false);
    when(
      () => repository.spawn(
        executable: any(named: "executable"),
        arguments: any(named: "arguments"),
        workingDirectory: any(named: "workingDirectory"),
        environment: any(named: "environment"),
      ),
    ).thenAnswer((_) async {
      spawns++;
      helperRuns = true;
      Timer(const Duration(seconds: 1), () {
        status.markHelperConnected();
        if (otherBridgeRuns) {
          prompts.addPrompt(
            prompt: ControlPromptRequest(id: "replace-$spawns", message: "Replace the running bridge?"),
          );
          return;
        }
        status.applyStatus(
          status: const ControlStatus(
            startup: ControlStartupState.ready,
            relay: ControlRelayConnectionState.connected,
            unhealthyPlugins: [],
          ),
        );
      });
      return BridgeProcessStreams(
        pid: spawns,
        stdin: stdin,
        stdout: const Stream.empty(),
        stderr: const Stream.empty(),
      );
    });
    when(
      () => commands.answerPrompt(
        prompt: any(named: "prompt"),
        accepted: any(named: "accepted"),
      ),
    ).thenAnswer((call) {
      switch (call.namedArguments[#accepted]) {
        case final bool accepted:
          answers.add(accepted);
        case final other:
          fail("Unexpected answer $other");
      }
      prompts.clear();
      exitWithContention();
    });

    final process = BridgeProcessService(
      repository: repository,
      logTracker: logTracker,
      statusTracker: status,
      controlChannelServer: controlChannel,
      authSession: auth,
      executablePathResolver: executable,
    );
    final takeover = DesktopBridgeTakeoverOrchestrator(
      processService: process,
      controlCommandService: commands,
      instanceService: instance,
      promptTracker: prompts,
      statusTracker: status,
      logoutTracker: logout,
    );
    final cubit = BridgeControlCubit(
      processService: process,
      statusTracker: status,
      systemTray: tray,
      windowHost: window,
      windowBoundsService: _WindowBounds(),
      applicationTerminator: _Terminator(),
      logRepository: _Logs(),
      instanceService: instance,
      relayConnectionService: relay,
      takeoverOrchestrator: takeover,
      logoutTracker: logout,
      urlLauncher: _Urls(),
      launchAtLogin: launchAtLogin,
      updateService: update,
      exitOrchestrator: DesktopExitOrchestrator(processService: process, updateService: update),
      restartImpactService: _RestartImpact(),
      hiddenLaunch: false,
    );
    final refusedConnection = DesktopRefusedConnectionOrchestrator(
      processService: process,
      relayConnectionService: relay,
    )..start();
    unawaited(cubit.initialize());
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: buildPregoThemeData(brightness: Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: DesktopBridgeRecoveryCard(shown: true)),
        ),
      ),
    );

    unawaited(process.start());
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text("Take over"), findsOneWidget);

    // Several checks later the other bridge still runs, and the card never left.
    for (var second = 0; second < 60; second++) {
      await tester.pump(const Duration(seconds: 1));
      expect(find.text("Take over"), findsOneWidget);
    }
    expect(spawns, greaterThan(3));
    expect(answers, everyElement(isFalse), reason: "a check must never replace the other bridge");
    expect(cubit.state.processState, isA<BridgeProcessContention>());

    // Its own first start tried once too.
    clearInteractions(relay);
    otherBridgeRuns = false;
    final spawnsBefore = spawns;
    await tester.pump(const Duration(seconds: 92));
    await tester.pumpAndSettle();

    expect(find.text("Take over"), findsNothing);
    expect(cubit.state.processState, isA<BridgeProcessRunning>());
    expect(cubit.state.statusLabel, "Connected");
    verify(relay.recoverFromRefusal).called(1);

    await tester.pump(const Duration(hours: 1));
    expect(spawns, spawnsBefore + 1);

    await tester.pumpWidget(const SizedBox());
    unawaited(cubit.close());
    unawaited(refusedConnection.dispose());
    unawaited(takeover.dispose());
    unawaited(process.dispose());
    await tester.pump();
  });
}

class _ProcessRepository() extends Mock implements BridgeProcessRepository;

class _ControlChannel() extends Mock implements ControlChannelServer;

class _LogTracker() extends Mock implements BridgeProcessLogTracker;

class _ExecutableResolver() extends Mock implements BridgeExecutablePathResolver;

class _AuthSession() extends Mock implements AuthSession;

class _ControlCommands() extends Mock implements ControlCommandService;

class _InstanceService() extends Mock implements DesktopInstanceService;

class _RelayConnection() extends Mock implements DesktopRelayConnectionService;

class _UpdateService() extends Mock implements DesktopUpdateService;

class _LaunchAtLogin() extends Mock implements LaunchAtLogin;

class _BridgeIds() extends Mock implements BridgeIdStorage;

class _Tray() extends Mock implements SystemTray;

class _Window() extends Mock implements WindowHost;

class _WindowBounds() extends Mock implements WindowBoundsService;

class _Terminator() extends Mock implements DesktopApplicationTerminator;

class _Logs() extends Mock implements BridgeProcessLogRepository;

class _Urls() extends Mock implements UrlLauncher;

class _Stdin() extends Mock implements IOSink;

class _RestartImpact() extends Fake implements DesktopRestartImpactService;
