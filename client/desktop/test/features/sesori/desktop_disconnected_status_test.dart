import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_desktop/core/di/injection.dart";
import "package:sesori_desktop/features/sesori/desktop_disconnected_status.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  late _MockBridgeControlCubit bridgeControlCubit;
  late int accountOpened;
  late MockRegisteredBridgesService bridges;
  late BehaviorSubject<ConnectionStatus> statuses;
  late BehaviorSubject<String?> localIds;
  late _MockComputerSwitchDispatcher switches;
  late _MockLocalBridgeStartupCubit startup;
  late _MockConnectionOverlayCubit overlay;

  setUp(() {
    startup = _MockLocalBridgeStartupCubit();
    overlay = _MockConnectionOverlayCubit();
    whenListen(
      overlay,
      const Stream<ConnectionOverlayState>.empty(),
      initialState: const ConnectionOverlayState.bridgeOffline(),
    );
    whenListen(startup, const Stream<LocalBridgeStartupState>.empty(), initialState: LocalBridgeStartupState.settled);
    bridges = MockRegisteredBridgesService();
    when(bridges.hasRegisteredBridges).thenAnswer((_) async => false);
    when(bridges.getRegisteredBridges).thenAnswer((_) async => []);
    final connection = _MockConnectionService();
    statuses = BehaviorSubject<ConnectionStatus>.seeded(const ConnectionStatus.disconnected());
    addTearDown(statuses.close);
    when(() => connection.status).thenAnswer((_) => statuses);
    when(() => connection.currentStatus).thenAnswer((_) => statuses.value);
    when(() => connection.events).thenAnswer((_) => const Stream.empty());
    getIt.registerSingleton<RegisteredBridgesService>(bridges);
    getIt.registerSingleton<ConnectionService>(connection);
    getIt.registerSingleton<SelectedComputerService>(_ConnectionTargetSelection(statuses: statuses));
    localIds = BehaviorSubject<String?>.seeded(null);
    addTearDown(localIds.close);
    getIt.registerSingleton<ActiveBridgeLocality>(_Locality(localIds: localIds));
    switches = _MockComputerSwitchDispatcher();
    when(
      () => switches.switchTo(
        bridgeId: any(named: "bridgeId"),
        source: ComputerSwitchSource.menu,
      ),
    ).thenAnswer((_) async {});
    when(
      () => switches.switchTo(
        bridgeId: any(named: "bridgeId"),
        source: ComputerSwitchSource.offlineScreen,
      ),
    ).thenAnswer((_) async {});
    getIt.registerSingleton<ComputerSwitchDispatcher>(switches);
    accountOpened = 0;
    bridgeControlCubit = _MockBridgeControlCubit();
    when(bridgeControlCubit.recoverConnection).thenAnswer((_) async {});
    whenListen(
      bridgeControlCubit,
      const Stream<BridgeControlState>.empty(),
      initialState: _bridgeControlState,
    );
  });

  tearDown(getIt.reset);

  Future<void> pumpPane({required WidgetTester tester, Brightness brightness = Brightness.light}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildPregoThemeData(brightness: brightness),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<BridgeControlCubit>.value(value: bridgeControlCubit),
            BlocProvider<LocalBridgeStartupCubit>.value(value: startup),
            BlocProvider<ConnectionOverlayCubit>.value(value: overlay),
            // As the cockpit provides them around its pages.
            BlocProvider(
              lazy: false,
              create: (_) => BridgeIdentityCubit(
                registeredBridgesService: getIt<RegisteredBridgesService>(),
                connectionService: getIt<ConnectionService>(),
                selectedComputerService: getIt<SelectedComputerService>(),
              ),
            ),
            BlocProvider(
              create: (_) => ComputerSwitcherCubit(
                registeredBridgesService: getIt<RegisteredBridgesService>(),
                connectionService: getIt<ConnectionService>(),
                selectedComputerService: getIt<SelectedComputerService>(),
                activeBridgeLocality: getIt<ActiveBridgeLocality>(),
                sesoriRepository: _NoCountsSesoriRepository(),
              ),
            ),
          ],
          child: Scaffold(body: DesktopDisconnectedStatus(onOpenAccountSettings: () => accountOpened++)),
        ),
      ),
    );
    await tester.pump();
  }

  // This computer's bridge starting: a load the chat's rows show, with only
  // the slow-start line here.
  final loader = find.byKey(const Key("desktop-home-loading"));
  final start = find.text("Start the bridge");
  // The label paints inside the button, which takes the clicks.
  final startButton = find.widgetWithText(PregoButtonsSolid, "Start the bridge");

  // The opacity [finder] is painted with: every fade above it, multiplied.
  double opacityOf({required WidgetTester tester, required Finder finder}) => tester
      .widgetList<FadeTransition>(find.ancestor(of: finder, matching: find.byType(FadeTransition)))
      .fold<double>(1, (opacity, fade) => opacity * fade.opacity.value);

  /// Lets [startup] report each state added to the returned subject.
  BehaviorSubject<LocalBridgeStartupState> arrangeStartup({required LocalBridgeStartupState initial}) {
    final starts = BehaviorSubject<LocalBridgeStartupState>.seeded(initial);
    addTearDown(starts.close);
    whenListen(startup, starts, initialState: starts.value);
    return starts;
  }

  // The state lands, then the frame it schedules starts the cross-fade.
  Future<void> land({
    required WidgetTester tester,
    required BehaviorSubject<LocalBridgeStartupState> starts,
    required LocalBridgeStartupState state,
  }) async {
    starts.add(state);
    await tester.pump();
    await tester.pump();
  }

  testWidgets("never-registered recovery offers supervised Start without CLI guidance", (tester) async {
    await pumpPane(tester: tester);

    expect(start, findsOneWidget);
    expect(find.text("Start the local bridge to load your projects and sessions in Sesori."), findsOneWidget);
    expect(find.text("Install commands"), findsNothing);
    expect(find.text("Make sure the Bridge is running"), findsNothing);

    await tester.tap(start);
    verify(bridgeControlCubit.recoverConnection).called(1);
  });

  testWidgets("registered-but-disconnected recovery uses the same supervised action", (tester) async {
    when(bridges.hasRegisteredBridges).thenAnswer((_) async => true);
    when(bridges.getRegisteredBridges).thenAnswer(
      (_) async => [
        BridgeSummary(
          id: "bridge-1",
          name: "workstation.local",
          hostname: "workstation.local",
          platform: BridgePlatform.macos,
          status: BridgeRegistrationStatus.active,
          addedAt: DateTime.utc(2026, 1, 1),
          lastSeenAt: DateTime.utc(2026, 9, 1),
          kind: null,
          identityKey: null,
        ),
      ],
    );
    await pumpPane(tester: tester);

    expect(find.text("workstation.local"), findsOneWidget);
    expect(start, findsOneWidget);
    expect(find.text("Install commands"), findsNothing);

    await tester.tap(start);
    verify(bridgeControlCubit.recoverConnection).called(1);
  });

  testWidgets("another bridge on this computer is taken over, never started", (tester) async {
    when(bridgeControlCubit.takeOver).thenAnswer((_) async {});
    whenListen(
      bridgeControlCubit,
      const Stream<BridgeControlState>.empty(),
      initialState: _bridgeControlStateWith(processState: const BridgeProcessContention()),
    );
    await pumpPane(tester: tester);

    expect(
      find.text(
        "Another bridge is running on this computer. Take over to use Sesori's own. This stops the other bridge. "
        "If it comes back, turn off the service that starts\u00a0it.",
      ),
      findsOneWidget,
    );
    expect(start, findsNothing);

    await tester.tap(find.text("Take over"));
    verify(bridgeControlCubit.takeOver).called(1);
    verifyNever(bridgeControlCubit.recoverConnection);
  });

  testWidgets("a signed-out bridge says the account is needed and offers Account and Start", (tester) async {
    whenListen(
      bridgeControlCubit,
      const Stream<BridgeControlState>.empty(),
      initialState: _bridgeControlStateWith(processState: const BridgeProcessLoginRequired()),
    );
    await pumpPane(tester: tester);

    expect(find.text("Your Sesori account is required before the local bridge can start."), findsOneWidget);

    await tester.tap(find.byKey(const Key("desktop-recovery-account")));
    expect(accountOpened, 1);

    await tester.tap(start);
    verify(bridgeControlCubit.recoverConnection).called(1);
  });

  testWidgets("this computer's starting bridge is a load until the start fails", (tester) async {
    final starts = arrangeStartup(initial: LocalBridgeStartupState.starting);
    await pumpPane(tester: tester);

    expect(loader, findsOneWidget);
    expect(start, findsNothing);

    starts.add(LocalBridgeStartupState.settled);
    await tester.pumpAndSettle();
    expect(loader, findsNothing);
    expect(start, findsOneWidget);
  });

  group("a slow start of this computer's bridge", () {
    const line = "Still starting this computer's bridge…";

    // The opacity the line is painted with now: its nearest fade's.
    double lineOpacity(WidgetTester tester) => tester
        .widget<FadeTransition>(find.ancestor(of: find.text(line), matching: find.byType(FadeTransition)).first)
        .opacity
        .value;

    testWidgets("a launch ending before 10 s never shows the line", (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final starts = arrangeStartup(initial: LocalBridgeStartupState.starting);
        await pumpPane(tester: tester);

        await tester.pump(const Duration(milliseconds: 9900));
        expect(lineOpacity(tester), 0);
        expect(find.bySemanticsLabel(line), findsNothing);

        // The launch ends: its wait is dropped with the loader.
        starts.add(LocalBridgeStartupState.settled);
        await tester.pumpAndSettle();
        expect(find.text(line), findsNothing);
        expect(start, findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      } finally {
        semantics.dispose();
      }
    });

    testWidgets("after 10 s the line fades in, centred over the chat's rows", (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        arrangeStartup(initial: LocalBridgeStartupState.starting);
        await pumpPane(tester: tester);

        // The timer fires, and the frame it builds starts the fade.
        await tester.pump(const Duration(seconds: 10));
        await tester.pump(const Duration(milliseconds: 110));
        expect(lineOpacity(tester), allOf(greaterThan(0), lessThan(1)));

        await tester.pump(const Duration(milliseconds: 200));
        expect(lineOpacity(tester), 1);
        expect(tester.getCenter(find.text(line)), tester.getCenter(find.byType(DesktopDisconnectedStatus)));
        expect(find.bySemanticsLabel(line), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      } finally {
        semantics.dispose();
      }
    });

    testWidgets("with reduced motion, the line still fades in", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      arrangeStartup(initial: LocalBridgeStartupState.starting);
      await pumpPane(tester: tester);

      await tester.pump(const Duration(milliseconds: 9999));
      expect(lineOpacity(tester), 0);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 60));
      expect(lineOpacity(tester), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(lineOpacity(tester), 1);
    });

    testWidgets("a start that fails or stops after the line shows still gives way to recovery", (tester) async {
      final starts = arrangeStartup(initial: LocalBridgeStartupState.starting);
      await pumpPane(tester: tester);
      await tester.pump(const Duration(seconds: 10));
      await tester.pump(const Duration(milliseconds: 300));
      expect(lineOpacity(tester), 1);

      // Failed and stopped alike leave the launch.
      starts.add(LocalBridgeStartupState.settled);
      await tester.pumpAndSettle();
      expect(find.text(line), findsNothing);
      expect(loader, findsNothing);
      expect(start, findsOneWidget);
    });

    testWidgets("a later launch waits afresh", (tester) async {
      final starts = arrangeStartup(initial: LocalBridgeStartupState.starting);
      await pumpPane(tester: tester);
      await tester.pump(const Duration(seconds: 10));
      await tester.pump(const Duration(milliseconds: 300));
      expect(lineOpacity(tester), 1);

      starts.add(LocalBridgeStartupState.settled);
      await tester.pumpAndSettle();
      starts.add(LocalBridgeStartupState.starting);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(lineOpacity(tester), 0);

      await tester.pump(const Duration(seconds: 10));
      await tester.pump(const Duration(milliseconds: 300));
      expect(lineOpacity(tester), 1);
    });
  });

  group("with several computers", () {
    final local = _computer(id: "local", name: "this-mac", status: BridgeRegistrationStatus.active);
    final remote = _computer(id: "remote", name: "workstation", status: BridgeRegistrationStatus.inactive);
    final gpu = _computer(id: "gpu", name: "gpu-box", status: BridgeRegistrationStatus.active);

    void arrange({required List<BridgeSummary> computers, required String? targetId, required String? localId}) {
      when(bridges.hasRegisteredBridges).thenAnswer((_) async => true);
      when(bridges.getRegisteredBridges).thenAnswer((_) async => computers);
      bridges.emitBridges(bridges: computers);
      if (targetId != null) {
        statuses.add(
          ConnectionStatus.reconnecting(
            config: ServerConnectionConfig(relayUrl: "relay", authToken: "token", bridgeId: targetId),
          ),
        );
      }
      localIds.add(localId);
    }

    testWidgets("an offline remote computer offers switching, never a supervised start", (tester) async {
      arrange(computers: [local, remote, gpu], targetId: remote.id, localId: local.id);
      await pumpPane(tester: tester);
      await tester.pumpAndSettle();

      expect(find.text("workstation is offline"), findsOneWidget);
      expect(find.text("Start the bridge on that computer to load its projects and sessions here."), findsOneWidget);
      expect(start, findsNothing);

      await tester.tap(find.text("this-mac"));
      verify(() => switches.switchTo(bridgeId: local.id, source: ComputerSwitchSource.offlineScreen)).called(1);
      verifyNever(bridgeControlCubit.recoverConnection);
    });

    testWidgets("an offline remote Sesori Desktop is told to open the app", (tester) async {
      final desktop = _computer(
        id: "remote",
        name: "workstation",
        status: BridgeRegistrationStatus.inactive,
        kind: BridgeKind.desktop,
      );
      arrange(computers: [local, desktop], targetId: desktop.id, localId: local.id);
      await pumpPane(tester: tester);
      await tester.pumpAndSettle();

      expect(
        find.text("Open Sesori Desktop on that computer to load its projects and sessions here."),
        findsOneWidget,
      );
      expect(find.text("Start the bridge on that computer to load its projects and sessions here."), findsNothing);
    });

    for (final (step, title, body) in [
      (
        BridgeRestartStep.restarting,
        "Studio Mac is restarting to update",
        "Sesori's chat picks up here once it's back.",
      ),
      (
        BridgeRestartStep.slow,
        "This is taking longer than usual",
        "If Sesori Desktop doesn't come back, open it on Studio Mac.",
      ),
      (
        BridgeRestartStep.notBack,
        "Studio Mac hasn't come back since the restart",
        "The app can't see why from here. Open Sesori Desktop on Studio Mac to check.",
      ),
    ]) {
      testWidgets("a remote computer in a restart (${step.name}) says so instead of offline", (tester) async {
        arrange(computers: [local, remote, gpu], targetId: remote.id, localId: local.id);
        whenListen(
          overlay,
          const Stream<ConnectionOverlayState>.empty(),
          initialState: ConnectionOverlayState.bridgeRestarting(
            computerName: "Studio Mac",
            app: RestartingApp.sesoriDesktop,
            step: step,
          ),
        );
        await pumpPane(tester: tester);
        await tester.pump(const Duration(seconds: 1));

        expect(find.text(title), findsOneWidget);
        expect(find.text(body), findsOneWidget);
        expect(find.text("workstation is offline"), findsNothing);
        expect(find.byType(OtherComputersCard), findsOneWidget);
      });
    }

    testWidgets("an offline remote computer of unknown kind names both ways to start it", (tester) async {
      final unknown = _computer(
        id: "remote",
        name: "workstation",
        status: BridgeRegistrationStatus.inactive,
        kind: null,
      );
      arrange(computers: [local, unknown], targetId: unknown.id, localId: local.id);
      await pumpPane(tester: tester);
      await tester.pumpAndSettle();

      expect(
        find.text("Open Sesori Desktop or start the bridge on that computer to load its projects and sessions here."),
        findsOneWidget,
      );
    });

    testWidgets("an offline remote computer shows offline while this computer's bridge starts", (tester) async {
      whenListen(
        startup,
        const Stream<LocalBridgeStartupState>.empty(),
        initialState: LocalBridgeStartupState.starting,
      );
      arrange(computers: [local, remote], targetId: remote.id, localId: local.id);
      await pumpPane(tester: tester);
      await tester.pumpAndSettle();

      expect(find.text("workstation is offline"), findsOneWidget);
      expect(loader, findsNothing);
    });

    testWidgets("this computer offline keeps the supervised start", (tester) async {
      arrange(computers: [local, remote], targetId: local.id, localId: local.id);
      await pumpPane(tester: tester);
      await tester.pumpAndSettle();

      expect(find.text("workstation is offline"), findsNothing);
      await tester.tap(start);
      verify(bridgeControlCubit.recoverConnection).called(1);
    });

    testWidgets("before this computer's id is known, the body treats it as this computer", (tester) async {
      // A fresh install: no target yet, the helper has not registered, and the
      // account already lists other computers.
      arrange(computers: [remote, gpu], targetId: null, localId: null);
      await pumpPane(tester: tester);
      await tester.pumpAndSettle();

      expect(start, findsOneWidget);
    });
  });
  group("a change of body", () {
    testWidgets("cross-fades from recovery to the loader and back, each staying in its place", (tester) async {
      final starts = arrangeStartup(initial: LocalBridgeStartupState.settled);
      await pumpPane(tester: tester);
      final startRect = tester.getRect(start);
      expect(opacityOf(tester: tester, finder: start), 1);

      // A start begins: recovery fades out as the loader fades in.
      await land(tester: tester, starts: starts, state: LocalBridgeStartupState.starting);
      await tester.pump(const Duration(milliseconds: 110));
      expect(opacityOf(tester: tester, finder: start), inExclusiveRange(0, 1));
      expect(opacityOf(tester: tester, finder: loader), inExclusiveRange(0, 1));
      expect(tester.getRect(start), startRect);
      final loaderRect = tester.getRect(loader);

      await tester.pump(const Duration(milliseconds: 120));
      expect(start, findsNothing);
      expect(opacityOf(tester: tester, finder: loader), 1);
      expect(tester.getRect(loader), loaderRect);

      // The start fails: recovery fades in over the leaving loader.
      await land(tester: tester, starts: starts, state: LocalBridgeStartupState.settled);
      await tester.pump(const Duration(milliseconds: 110));
      expect(opacityOf(tester: tester, finder: start), inExclusiveRange(0, 1));
      expect(opacityOf(tester: tester, finder: loader), inExclusiveRange(0, 1));
      expect(tester.getRect(start), startRect);
      expect(tester.getRect(loader), loaderRect);
      // The arriving recovery takes clicks while it fades in.
      expect(startButton.hitTestable(), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 120));
      expect(loader, findsNothing);
      expect(opacityOf(tester: tester, finder: start), 1);
    });

    testWidgets("the leaving body takes no clicks or announcements as it fades", (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final starts = arrangeStartup(initial: LocalBridgeStartupState.settled);
        await pumpPane(tester: tester);

        await land(tester: tester, starts: starts, state: LocalBridgeStartupState.starting);
        await tester.pump(const Duration(milliseconds: 110));
        expect(start, findsOneWidget);
        expect(startButton.hitTestable(), findsNothing);

        await tester.pump(const Duration(milliseconds: 230));
        await land(tester: tester, starts: starts, state: LocalBridgeStartupState.settled);
        await tester.pump(const Duration(milliseconds: 110));
        expect(loader, findsOneWidget);
        expect(startButton.hitTestable(), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      } finally {
        semantics.dispose();
      }
    });

    testWidgets("with reduced motion, still cross-fades", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final starts = arrangeStartup(initial: LocalBridgeStartupState.settled);
      await pumpPane(tester: tester);

      await land(tester: tester, starts: starts, state: LocalBridgeStartupState.starting);
      await tester.pump(const Duration(milliseconds: 60));
      expect(opacityOf(tester: tester, finder: start), inExclusiveRange(0, 1));
      expect(opacityOf(tester: tester, finder: loader), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(start, findsNothing);
      expect(opacityOf(tester: tester, finder: loader), 1);

      await land(tester: tester, starts: starts, state: LocalBridgeStartupState.settled);
      await tester.pumpAndSettle();
      expect(loader, findsNothing);
      expect(opacityOf(tester: tester, finder: start), 1);
    });

    testWidgets("switching back and forth faster than the fade settles on the last body alone", (tester) async {
      final starts = arrangeStartup(initial: LocalBridgeStartupState.settled);
      await pumpPane(tester: tester);
      final startRect = tester.getRect(start);

      await land(tester: tester, starts: starts, state: LocalBridgeStartupState.starting);
      await tester.pump(const Duration(milliseconds: 60));
      final leaving = opacityOf(tester: tester, finder: start);
      await land(tester: tester, starts: starts, state: LocalBridgeStartupState.settled);
      // The recovery coming back is a new one: the one leaving goes on fading
      // from where it was, under the leaving loader and the new recovery.
      expect(find.byType(DesktopBridgeRecoveryView), findsNWidgets(2));
      expect(opacityOf(tester: tester, finder: start.first), leaving);
      expect(opacityOf(tester: tester, finder: start.last), 0);
      expect(loader, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 60));
      await land(tester: tester, starts: starts, state: LocalBridgeStartupState.starting);
      await tester.pump(const Duration(milliseconds: 60));
      await land(tester: tester, starts: starts, state: LocalBridgeStartupState.settled);

      await tester.pump(const Duration(milliseconds: 230));
      expect(tester.takeException(), isNull);
      expect(find.byType(DesktopBridgeRecoveryView), findsOneWidget);
      expect(loader, findsNothing);
      expect(opacityOf(tester: tester, finder: start), 1);
      expect(tester.getRect(start), startRect);
    });
  });
}

const BridgeControlState _bridgeControlState = BridgeControlState(
  stoppingCommandCount: 0,
  trayAvailability: SystemTrayAvailability.available,
  activity: BridgeControlActivity.idle,
  statusLabel: "Bridge: Off",
  statusDetail: null,
  processState: BridgeProcessStopped(),
  desiredState: BridgeProcessDesiredState.off,
  toggleTarget: BridgeProcessDesiredState.on,
  launchAtLoginEnabled: false,
  controlStatus: BridgeControlStatus.offline,
  updateState: DesktopUpdateManagedBySystem(),
  otherBridgeSurvived: false,
);

BridgeControlState _bridgeControlStateWith({required BridgeProcessState processState}) => BridgeControlState(
  stoppingCommandCount: 0,
  trayAvailability: _bridgeControlState.trayAvailability,
  activity: _bridgeControlState.activity,
  statusLabel: _bridgeControlState.statusLabel,
  statusDetail: _bridgeControlState.statusDetail,
  processState: processState,
  desiredState: _bridgeControlState.desiredState,
  toggleTarget: _bridgeControlState.toggleTarget,
  launchAtLoginEnabled: _bridgeControlState.launchAtLoginEnabled,
  controlStatus: _bridgeControlState.controlStatus,
  updateState: _bridgeControlState.updateState,
  otherBridgeSurvived: false,
);

BridgeSummary _computer({
  required String id,
  required String name,
  required BridgeRegistrationStatus status,
  BridgeKind? kind = BridgeKind.cli,
}) => BridgeSummary(
  id: id,
  name: name,
  hostname: name,
  platform: BridgePlatform.macos,
  status: status,
  addedAt: DateTime.utc(2026, 1, 1),
  lastSeenAt: null,
  kind: kind,
  identityKey: null,
);

class _MockBridgeControlCubit() extends MockCubit<BridgeControlState> implements BridgeControlCubit;

class _MockLocalBridgeStartupCubit() extends MockCubit<LocalBridgeStartupState> implements LocalBridgeStartupCubit;

class _MockConnectionOverlayCubit() extends MockCubit<ConnectionOverlayState> implements ConnectionOverlayCubit;

/// Names the live connection's target, as the real service does.
class _ConnectionTargetSelection({required final BehaviorSubject<ConnectionStatus> _statuses})
    extends FakeSelectedComputerService {
  @override
  Future<String?> targetBridgeId() async => _statuses.value.targetBridgeId;
}

/// Reads no waiting counts, as if every other computer were unreachable.
class _NoCountsSesoriRepository() extends Fake implements SesoriRepository {
  @override
  Future<int?> waitingCountOn({required String bridgeId}) async => null;
}

class _MockComputerSwitchDispatcher() extends Mock implements ComputerSwitchDispatcher;

class _MockConnectionService() extends Mock implements ConnectionService;

class _Locality({required final BehaviorSubject<String?> _localIds}) implements ActiveBridgeLocality {
  @override
  String? get localBridgeId => _localIds.value;

  @override
  Stream<String?> get localBridgeIdStream => _localIds.stream;

  @override
  bool isLocalBridge({required String bridgeId}) => bridgeId == _localIds.value;
}
