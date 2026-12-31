import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

class _MockConnectionOverlayCubit() extends MockCubit<ConnectionOverlayState> implements ConnectionOverlayCubit {
  int reconnectCalls = 0;

  @override
  void reconnect() => reconnectCalls++;
}

void main() {
  Future<void> pumpBanner({required WidgetTester tester, required _MockConnectionOverlayCubit cubit}) async {
    await tester.pumpWidget(
      BlocProvider<ConnectionOverlayCubit>.value(
        value: cubit,
        child: MaterialApp(
          theme: buildPregoThemeData(brightness: Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ConnectionBanner.maybeFor(context) ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets("renders bridge-offline warning", (WidgetTester tester) async {
    final _MockConnectionOverlayCubit cubit = _MockConnectionOverlayCubit();
    addTearDown(cubit.close);
    whenListen(
      cubit,
      const Stream<ConnectionOverlayState>.empty(),
      initialState: const ConnectionOverlayState.bridgeOffline(),
    );

    await pumpBanner(tester: tester, cubit: cubit);

    expect(find.text("Bridge disconnected"), findsOneWidget);
    expect(find.byType(PregoInlineAlertsNotifications), findsOneWidget);
  });

  testWidgets("renders connection-lost retry and delegates to the cubit", (WidgetTester tester) async {
    final _MockConnectionOverlayCubit cubit = _MockConnectionOverlayCubit();
    addTearDown(cubit.close);
    whenListen(
      cubit,
      const Stream<ConnectionOverlayState>.empty(),
      initialState: const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.dropped),
    );

    await pumpBanner(tester: tester, cubit: cubit);

    expect(find.text("Connection lost"), findsOneWidget);
    expect(find.text("Reconnect"), findsOneWidget);
    await tester.tap(find.text("Reconnect"));
    expect(cubit.reconnectCalls, 1);
    expect(find.text("Sesori couldn't connect securely to your computer."), findsNothing);
  });

  for (final (reason, text) in [
    (ConnectionLostReason.secureConnectionRefused, "Sesori couldn't connect securely to your computer."),
    (ConnectionLostReason.computerNeedsUpdate, "Update Sesori on your computer, then reconnect."),
  ]) {
    testWidgets("renders the refusal line for ${reason.name} and a working Reconnect", (WidgetTester tester) async {
      final _MockConnectionOverlayCubit cubit = _MockConnectionOverlayCubit();
      addTearDown(cubit.close);
      whenListen(
        cubit,
        const Stream<ConnectionOverlayState>.empty(),
        initialState: ConnectionOverlayState.connectionLost(reason: reason),
      );

      await pumpBanner(tester: tester, cubit: cubit);

      expect(find.text("Connection lost"), findsOneWidget);
      expect(find.text(text), findsOneWidget);
      await tester.tap(find.text("Reconnect"));
      expect(cubit.reconnectCalls, 1);
    });
  }

  testWidgets("renders the reconnecting warning without an action", (WidgetTester tester) async {
    final _MockConnectionOverlayCubit cubit = _MockConnectionOverlayCubit();
    addTearDown(cubit.close);
    whenListen(
      cubit,
      const Stream<ConnectionOverlayState>.empty(),
      initialState: const ConnectionOverlayState.reconnecting(),
    );

    await pumpBanner(tester: tester, cubit: cubit);

    expect(find.text("Reconnecting…"), findsOneWidget);
    expect(find.text("Reconnect"), findsNothing);
  });

  Future<void> pumpState({required WidgetTester tester, required ConnectionOverlayState state}) async {
    final _MockConnectionOverlayCubit cubit = _MockConnectionOverlayCubit();
    addTearDown(cubit.close);
    whenListen(cubit, const Stream<ConnectionOverlayState>.empty(), initialState: state);
    await pumpBanner(tester: tester, cubit: cubit);
  }

  PregoInlineAlertsNotifications alert(WidgetTester tester) =>
      tester.widget<PregoInlineAlertsNotifications>(find.byType(PregoInlineAlertsNotifications));

  testWidgets("a restart from here reads as loading, not as a disconnect", (WidgetTester tester) async {
    await pumpState(
      tester: tester,
      state: const ConnectionOverlayState.bridgeRestarting(
        computerName: "Studio Mac",
        app: RestartingApp.sesoriDesktop,
        step: BridgeRestartStep.restarting,
      ),
    );

    expect(find.text("Studio Mac is restarting to update"), findsOneWidget);
    expect(find.text("Bridge disconnected"), findsNothing);
    expect(alert(tester).type, PregoInlineAlertsNotificationsType.loading);
  });

  testWidgets("a slow Desktop restart warns and says where to open it", (WidgetTester tester) async {
    await pumpState(
      tester: tester,
      state: const ConnectionOverlayState.bridgeRestarting(
        computerName: "Studio Mac",
        app: RestartingApp.sesoriDesktop,
        step: BridgeRestartStep.slow,
      ),
    );

    expect(find.text("This is taking longer than usual"), findsOneWidget);
    expect(find.text("If Sesori Desktop doesn't come back, open it on Studio Mac."), findsOneWidget);
    expect(alert(tester).type, PregoInlineAlertsNotificationsType.warning);
  });

  testWidgets("a slow bridge restart names the bridge", (WidgetTester tester) async {
    await pumpState(
      tester: tester,
      state: const ConnectionOverlayState.bridgeRestarting(
        computerName: "Studio Mac",
        app: RestartingApp.bridge,
        step: BridgeRestartStep.slow,
      ),
    );

    expect(find.text("This is taking longer than usual"), findsOneWidget);
    expect(find.text("If the bridge doesn't come back, check it on Studio Mac."), findsOneWidget);
  });

  for (final (app, advice) in [
    (RestartingApp.sesoriDesktop, "The app can't see why from here. Open Sesori Desktop on Studio Mac to check."),
    (RestartingApp.bridge, "The app can't see why from here. Check the bridge on Studio Mac."),
  ]) {
    testWidgets("a restart of ${app.name} that never came back says so and where to check", (tester) async {
      await pumpState(
        tester: tester,
        state: ConnectionOverlayState.bridgeRestarting(
          computerName: "Studio Mac",
          app: app,
          step: BridgeRestartStep.notBack,
        ),
      );

      expect(find.text("Studio Mac hasn't come back since the restart"), findsOneWidget);
      expect(find.text(advice), findsOneWidget);
      expect(alert(tester).type, PregoInlineAlertsNotificationsType.warning);
    });
  }

  testWidgets("does not render for hidden states", (WidgetTester tester) async {
    for (final ConnectionOverlayState state in <ConnectionOverlayState>[
      const ConnectionOverlayState.hidden(connected: true),
      const ConnectionOverlayState.hidden(connected: false),
    ]) {
      final _MockConnectionOverlayCubit cubit = _MockConnectionOverlayCubit();
      addTearDown(cubit.close);
      whenListen(cubit, const Stream<ConnectionOverlayState>.empty(), initialState: state);
      await pumpBanner(tester: tester, cubit: cubit);
      expect(find.byType(ConnectionBanner), findsNothing);
    }
  });
}
