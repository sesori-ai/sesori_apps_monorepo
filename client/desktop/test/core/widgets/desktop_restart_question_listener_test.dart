import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop/core/widgets/desktop_restart_question_listener.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockBridgeControlCubit() extends MockCubit<BridgeControlState> implements BridgeControlCubit;

class _MockBridgeControlState() extends Mock implements BridgeControlState;

const _impact = RestartImpact(
  commandCount: 1,
  commandNames: ["npm run dev"],
  subAgentCount: 0,
  subAgentsResumable: true,
  requestCount: 0,
  secretCount: 0,
  scheduledJobCount: 0,
  scheduledJobNames: [],
  unseenPluginIds: [],
  agentTurnRunning: false,
);

void main() {
  late _MockBridgeControlCubit cubit;
  late StreamController<RestartImpact?> questions;
  late DesktopUpdateOffer updateOffer;

  setUp(() {
    cubit = _MockBridgeControlCubit();
    questions = StreamController.broadcast();
    addTearDown(questions.close);
    final state = _MockBridgeControlState();
    when(() => state.updateState).thenReturn(const DesktopUpdateReady(version: "2.1.0", internalBuildNumber: null));
    updateOffer = const DesktopUpdateOffer.ready(
      update: DesktopUpdateVersion(version: "2.1.0", internalBuildNumber: null),
    );
    when(
      () => state.controlStatus,
    ).thenAnswer((_) => BridgeControlStatus.offline.copyWith(updateOffer: updateOffer));
    when(() => cubit.state).thenReturn(state);
    when(() => cubit.restartQuestions).thenAnswer((_) => questions.stream);
    when(() => cubit.restartToUpdate()).thenAnswer((_) async {});
    when(() => cubit.restartWhenIdle()).thenReturn(true);
    when(() => cubit.cancelScheduledRestart()).thenReturn(true);
  });

  Future<void> pump(WidgetTester tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      BlocProvider<BridgeControlCubit>.value(
        value: cubit,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          theme: buildPregoDesktopThemeData(brightness: Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, child) => DesktopRestartQuestionListener(
            navigatorKey: navigatorKey,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const Scaffold(),
        ),
      ),
    );
  }

  testWidgets("names what stops and restarts only on Restart now", (tester) async {
    await pump(tester);
    questions.add(_impact);
    // The tray can ask again meanwhile.
    questions.add(_impact);
    await tester.pumpAndSettle();
    expect(
      find.text("Restarting stops 1 command: npm run dev. It doesn't start again by itself."),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key("desktop_restart_dismiss")));
    await tester.pumpAndSettle();
    verifyNever(() => cubit.restartToUpdate());
    expect(find.byKey(const Key("desktop_restart_now")), findsNothing);

    questions.add(null);
    await tester.pumpAndSettle();
    expect(find.text("Commands that are still running may stop."), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_when_idle")), findsNothing);
    await tester.tap(find.byKey(const Key("desktop_restart_now")));
    await tester.pumpAndSettle();
    verify(() => cubit.restartToUpdate()).called(1);
  });

  testWidgets("restarts when idle, and a waiting restart can be cancelled", (tester) async {
    await pump(tester);
    questions.add(_impact.copyWith(secretCount: 1));
    await tester.pumpAndSettle();
    expect(
      find.text(
        "Restart when idle waits until nothing would be lost. It doesn't wait for secrets kept only until a restart.",
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key("desktop_restart_when_idle")));
    await tester.pumpAndSettle();
    verify(() => cubit.restartWhenIdle()).called(1);

    updateOffer = const DesktopUpdateOffer.restartWhenIdle(
      update: DesktopUpdateVersion(version: "2.1.0", internalBuildNumber: null),
      waitingFor: RestartWait(impact: _impact, sessionCount: 0, quietPluginIds: []),
    );
    questions.add(_impact.copyWith(secretCount: 1));
    await tester.pumpAndSettle();
    expect(find.text("Version 2.1.0 is waiting for npm run dev."), findsOneWidget);
    expect(find.text("It doesn't wait for secrets kept only until a restart."), findsOneWidget);
    await tester.tap(find.byKey(const Key("desktop_restart_cancel_scheduled")));
    await tester.pumpAndSettle();
    verify(() => cubit.cancelScheduledRestart()).called(1);
    verifyNever(() => cubit.restartToUpdate());
  });

  testWidgets("drops the stale ask when the update withdrew while the sheet was open", (tester) async {
    updateOffer = const DesktopUpdateOffer.none();
    await pump(tester);
    questions.add(_impact);
    await tester.pumpAndSettle();

    // No stale "is ready" claim and no offer to wait.
    expect(find.textContaining("is ready"), findsNothing);
    expect(find.byKey(const Key("desktop_restart_when_idle")), findsNothing);
    // Restart now is inert until the user dismisses; only Cancel stays live.
    await tester.tap(find.byKey(const Key("desktop_restart_now")));
    await tester.pumpAndSettle();
    verifyNever(() => cubit.restartToUpdate());
    expect(find.byKey(const Key("desktop_restart_dismiss")), findsOneWidget);
  });

  testWidgets("says so when the bridge went before the click", (tester) async {
    when(() => cubit.restartWhenIdle()).thenReturn(false);
    when(() => cubit.cancelScheduledRestart()).thenReturn(false);
    await pump(tester);

    questions.add(_impact);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("desktop_restart_when_idle")));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text("Bridge disconnected"), findsOneWidget);
    await tester.pump(PregoPopupAlertPresenter.defaultDuration);
    await tester.pumpAndSettle();

    updateOffer = const DesktopUpdateOffer.restartWhenIdle(
      update: DesktopUpdateVersion(version: "2.1.0", internalBuildNumber: null),
      waitingFor: RestartWait(impact: _impact, sessionCount: 0, quietPluginIds: []),
    );
    questions.add(_impact);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("desktop_restart_cancel_scheduled")));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text("Couldn't cancel the scheduled restart. Try again."), findsOneWidget);
    await tester.pump(PregoPopupAlertPresenter.defaultDuration);
    await tester.pumpAndSettle();
  });
}
