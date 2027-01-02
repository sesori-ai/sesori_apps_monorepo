import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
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

final _nothing = _impact.copyWith(commandCount: 0, commandNames: const []);

const _untilNothingIsLost = WhenIdleRestart.untilNothingIsLost(quietPluginIds: []);

void main() {
  late _MockBridgeControlCubit cubit;
  late StreamController<DesktopRestartQuestion> questions;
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
    when(() => cubit.restartToUpdate(stoppingCommandCount: any(named: "stoppingCommandCount")))
        .thenAnswer((_) async {});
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
    questions.add((impact: _impact, impactIncomplete: false, unsentFileCount: 0, whenIdle: _untilNothingIsLost));
    // The tray can ask again meanwhile.
    questions.add((impact: _impact, impactIncomplete: false, unsentFileCount: 0, whenIdle: _untilNothingIsLost));
    await tester.pumpAndSettle();
    expect(
      find.text("Restarting stops 1 command: npm run dev. It doesn't start again by itself."),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key("desktop_restart_dismiss")));
    await tester.pumpAndSettle();
    verifyNever(() => cubit.restartToUpdate());
    expect(find.byKey(const Key("desktop_restart_now")), findsNothing);

    questions.add((
      impact: null,
      impactIncomplete: false,
      unsentFileCount: 0,
      whenIdle: const WhenIdleRestart.notOffered(),
    ));
    await tester.pumpAndSettle();
    expect(find.text("Commands that are still running may stop."), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_when_idle")), findsNothing);
    await tester.tap(find.byKey(const Key("desktop_restart_now")));
    await tester.pumpAndSettle();
    verify(() => cubit.restartToUpdate()).called(1);
  });

  testWidgets("a harness that didn't say what it runs shows the careful line and can wait", (tester) async {
    await pump(tester);
    questions.add((impact: _nothing, impactIncomplete: true, unsentFileCount: 0, whenIdle: _untilNothingIsLost));
    await tester.pumpAndSettle();
    expect(find.text("Commands that are still running may stop."), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_when_idle")), findsOneWidget);
  });

  testWidgets("asks about the files of unsent messages alone", (tester) async {
    await pump(tester);
    const files = "2 files you attached but haven't sent are removed. The text stays.";

    questions.add((
      impact: _nothing,
      impactIncomplete: false,
      unsentFileCount: 2,
      whenIdle: const WhenIdleRestart.notOffered(),
    ));
    await tester.pumpAndSettle();
    expect(find.text(files), findsOneWidget);
    // It would restart at once.
    expect(find.byKey(const Key("desktop_restart_when_idle")), findsNothing);
    await tester.tap(find.byKey(const Key("desktop_restart_dismiss")));
    await tester.pumpAndSettle();
  });

  for (final (what, quietPluginIds, rule) in [
    ("a running session", const <String>[], "Restart when idle waits until nothing would be lost."),
    (
      "a tool that must be quiet first",
      const ["cursor"],
      "Restart when idle waits until nothing would be lost, and for 15 quiet minutes in Cursor.",
    ),
  ]) {
    testWidgets("offers to wait beside unsent files for $what", (tester) async {
      await pump(tester);
      questions.add((
        impact: _nothing,
        impactIncomplete: false,
        unsentFileCount: 2,
        whenIdle: WhenIdleRestart.untilNothingIsLost(quietPluginIds: quietPluginIds),
      ));
      await tester.pumpAndSettle();
      expect(find.text("$rule It doesn't wait for files you haven't sent."), findsOneWidget);
      await tester.tap(find.byKey(const Key("desktop_restart_when_idle")));
      await tester.pumpAndSettle();
      verify(() => cubit.restartWhenIdle()).called(1);
    });
  }

  for (final (what, secrets, files, rule) in [
    ("a secret", 1, 0, "It doesn't wait for secrets kept only until a restart."),
    ("files", 0, 2, "It doesn't wait for files you haven't sent."),
    ("a secret and files", 1, 2, "It doesn't wait for secrets kept only until a restart or files you haven't sent."),
  ]) {
    testWidgets("says in one sentence that no waiting restart waits for $what", (tester) async {
      await pump(tester);
      final question = (
        impact: _impact.copyWith(secretCount: secrets),
        impactIncomplete: false,
        unsentFileCount: files,
        whenIdle: _untilNothingIsLost,
      );
      questions.add(question);
      await tester.pumpAndSettle();
      expect(find.text("Restart when idle waits until nothing would be lost. $rule"), findsOneWidget);
      await tester.tap(find.byKey(const Key("desktop_restart_dismiss")));
      await tester.pumpAndSettle();

      updateOffer = const DesktopUpdateOffer.restartWhenIdle(
        update: DesktopUpdateVersion(version: "2.1.0", internalBuildNumber: null),
        waitingFor: null,
      );
      questions.add(question);
      await tester.pumpAndSettle();
      expect(find.text(rule), findsOneWidget);
      expect(find.text("Sesori Desktop restarts into 2.1.0 once nothing would be lost."), findsOneWidget);
    });
  }

  testWidgets("restarts when idle, and a waiting restart can be cancelled", (tester) async {
    await pump(tester);
    questions.add((
      impact: _impact.copyWith(secretCount: 1),
      impactIncomplete: false,
      unsentFileCount: 0,
      whenIdle: _untilNothingIsLost,
    ));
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
      waitingFor: RestartWait(impact: _impact, sessionCount: 0, quietPluginIds: [], activityUnavailable: false),
    );
    questions.add((
      impact: _impact.copyWith(secretCount: 1),
      impactIncomplete: false,
      unsentFileCount: 0,
      whenIdle: _untilNothingIsLost,
    ));
    await tester.pumpAndSettle();
    expect(find.text("Version 2.1.0 is waiting for npm run dev."), findsOneWidget);
    expect(find.text("It doesn't wait for secrets kept only until a restart."), findsOneWidget);
    await tester.tap(find.byKey(const Key("desktop_restart_cancel_scheduled")));
    await tester.pumpAndSettle();
    verify(() => cubit.cancelScheduledRestart()).called(1);
    verifyNever(() => cubit.restartToUpdate());
  });

  testWidgets("keeps Restart now live when the helper disconnects but the update is still verified", (tester) async {
    // markHelperDisconnected clears the offer to none, but the verified local
    // update (updateState, from setUp) remains, so a local restart still works.
    updateOffer = const DesktopUpdateOffer.none();
    await pump(tester);
    questions.add((impact: _impact, impactIncomplete: false, unsentFileCount: 0, whenIdle: _untilNothingIsLost));
    await tester.pumpAndSettle();

    expect(find.text("Sesori Desktop 2.1.0 is downloaded and ready to install."), findsOneWidget);
    // A disconnected helper can't be asked to wait for idle.
    expect(find.byKey(const Key("desktop_restart_when_idle")), findsNothing);
    // Restart now drives the local install; the disconnected helper can't block it.
    await tester.tap(find.byKey(const Key("desktop_restart_now")));
    await tester.pumpAndSettle();
    verify(() => cubit.restartToUpdate(stoppingCommandCount: 1)).called(1);
  });

  testWidgets("drops the stale ask when the update genuinely withdrew", (tester) async {
    final ready = _MockBridgeControlState();
    when(() => ready.updateState).thenReturn(const DesktopUpdateReady(version: "2.1.0", internalBuildNumber: null));
    when(() => ready.controlStatus).thenReturn(
      BridgeControlStatus.offline.copyWith(
        updateOffer: const DesktopUpdateOffer.ready(
          update: DesktopUpdateVersion(version: "2.1.0", internalBuildNumber: null),
        ),
      ),
    );
    final withdrawn = _MockBridgeControlState();
    when(() => withdrawn.updateState).thenReturn(const DesktopUpdateIdle());
    when(() => withdrawn.controlStatus).thenReturn(BridgeControlStatus.offline);
    final controller = StreamController<BridgeControlState>.broadcast();
    addTearDown(controller.close);
    whenListen(cubit, controller.stream, initialState: ready);

    await pump(tester);
    questions.add((impact: _impact, impactIncomplete: false, unsentFileCount: 0, whenIdle: _untilNothingIsLost));
    await tester.pumpAndSettle();
    expect(find.text("Sesori Desktop 2.1.0 is downloaded and ready to install."), findsOneWidget);

    controller.add(withdrawn);
    await tester.pumpAndSettle();
    // No verified update remains: drop the stale ask, keep only Cancel live.
    expect(find.textContaining("ready to install"), findsNothing);
    expect(find.byKey(const Key("desktop_restart_when_idle")), findsNothing);
    await tester.tap(find.byKey(const Key("desktop_restart_now")));
    await tester.pumpAndSettle();
    verifyNever(() => cubit.restartToUpdate());
    expect(find.byKey(const Key("desktop_restart_dismiss")), findsOneWidget);
  });

  testWidgets("says so when the bridge went before the click", (tester) async {
    when(() => cubit.restartWhenIdle()).thenReturn(false);
    when(() => cubit.cancelScheduledRestart()).thenReturn(false);
    await pump(tester);

    questions.add((impact: _impact, impactIncomplete: false, unsentFileCount: 0, whenIdle: _untilNothingIsLost));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("desktop_restart_when_idle")));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text("Bridge disconnected"), findsOneWidget);
    await tester.pump(PregoPopupAlertPresenter.defaultDuration);
    await tester.pumpAndSettle();

    updateOffer = const DesktopUpdateOffer.restartWhenIdle(
      update: DesktopUpdateVersion(version: "2.1.0", internalBuildNumber: null),
      waitingFor: RestartWait(impact: _impact, sessionCount: 0, quietPluginIds: [], activityUnavailable: false),
    );
    questions.add((impact: _impact, impactIncomplete: false, unsentFileCount: 0, whenIdle: _untilNothingIsLost));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("desktop_restart_cancel_scheduled")));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text("Couldn't cancel the scheduled restart. Try again."), findsOneWidget);
    await tester.pump(PregoPopupAlertPresenter.defaultDuration);
    await tester.pumpAndSettle();
  });
}
