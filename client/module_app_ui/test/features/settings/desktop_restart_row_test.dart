import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/rendering.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/settings/widgets/desktop_restart_row.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/app_font.dart";

class _MockDesktopRestartOfferCubit() extends MockCubit<DesktopRestartOfferState> implements DesktopRestartOfferCubit {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

const _nothing = RestartImpact(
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

const _update = DesktopUpdateVersion(version: "1.11.0", internalBuildNumber: 42);

class _MockComputerSwitcherCubit() extends MockCubit<ComputerSwitcherState> implements ComputerSwitcherCubit;

DesktopRestartOfferState _ready({required int running, required bool busy}) => DesktopRestartOfferState.ready(
  update: _update,
  runningSessionCount: running,
  busy: busy,
  notRestarted: false,
);

DesktopRestartOfferState _restarting({required DesktopRestartStage stage}) =>
    DesktopRestartOfferState.restarting(slow: false, update: _update, stage: stage);

const _stopping = DesktopRestartStage.stopping(runningSessionCount: 0, commandCount: 0);

DesktopRestartOfferState _scheduled({required bool busy, required RestartWait? waitingFor, bool lossAware = true}) =>
    DesktopRestartOfferState.scheduled(
      update: _update,
      waitingFor: waitingFor,
      runningSessionCount: 0,
      busy: busy,
      lossAware: lossAware,
    );

final _waitsForCommand = RestartWait(
  impact: _nothing.copyWith(commandCount: 1, commandNames: ["npm run dev"]),
  sessionCount: 0,
  quietPluginIds: const [],
  activityUnavailable: false,
);

void main() {
  setUpAll(() {
    registerFallbackValue(const OnlyComputer(bridgeId: null));
    registerFallbackValue(DesktopRestartTiming.now);
  });

  late _MockDesktopRestartOfferCubit cubit;
  late _MockComputerSwitcherCubit computers;
  late StreamController<DesktopRestartOfferState> states;

  setUp(() {
    cubit = _MockDesktopRestartOfferCubit();
    computers = _MockComputerSwitcherCubit();
    when(() => computers.state).thenReturn(
      ComputerSwitcherState(
        computers: [testBridgeSummary(id: "bridge", name: "Studio Mac")],
        targetId: "bridge",
        localId: null,
        waitingCounts: const {},
      ),
    );
    states = StreamController<DesktopRestartOfferState>.broadcast();
    addTearDown(states.close);
    when(() => cubit.restartImpact(computer: any(named: "computer"))).thenAnswer((_) async => null);
    when(
      () => cubit.whenIdleFor(impact: any(named: "impact")),
    ).thenReturn(const WhenIdleRestart.untilNothingIsLost(quietPluginIds: []));
    when(() => cubit.whenIdleFor(impact: null)).thenReturn(const WhenIdleRestart.notOffered());
  });

  void stubState(DesktopRestartOfferState state) => whenListen(cubit, states.stream, initialState: state);

  Future<void> emit(WidgetTester tester, DesktopRestartOfferState state) async {
    when(() => cubit.state).thenReturn(state);
    states.add(state);
    await tester.pumpAndSettle();
  }

  Future<void> pumpRow(WidgetTester tester, {required bool offline}) => tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<DesktopRestartOfferCubit>.value(value: cubit),
        BlocProvider<ComputerSwitcherCubit>.value(value: computers),
      ],
      child: MaterialApp(
        theme: buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocBuilder<DesktopRestartOfferCubit, DesktopRestartOfferState>(
            builder: (_, state) => Column(
              children: [
                DesktopRestartRow(offer: state, offline: offline),
                SettingsGearButton(size: PregoButtonsIconGlassSize.lg, onPressed: () {}),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  // The visible subtitle; invisible copies of the other stages hold the row's
  // height while it restarts.
  Finder shown(String text) => find.byKey(ValueKey(text));

  PregoGroupedRow row(WidgetTester tester) =>
      tester.widget<PregoGroupedRow>(find.byKey(const Key("desktop_restart_setting")));

  PregoButtonsSolid button(WidgetTester tester, String key) => tester.widget<PregoButtonsSolid>(find.byKey(Key(key)));

  double dotScale(WidgetTester tester) =>
      tester.widget<AnimatedScale>(find.byKey(const Key("settings-update-dot"))).scale;

  testWidgets("a restart that never happened says so until the next try", (tester) async {
    stubState(
      const DesktopRestartOfferState.ready(
        update: _update,
        runningSessionCount: 0,
        busy: false,
        notRestarted: true,
      ),
    );
    await pumpRow(tester, offline: false);
    expect(shown("Sesori Desktop didn't restart. Try again, or restart it on Studio Mac."), findsOneWidget);
    expect(find.text("Sesori Desktop 1.11.0 (build 42) is ready"), findsNothing);
    // The offer itself stays, dot included.
    expect(dotScale(tester), 1);

    await emit(tester, _restarting(stage: _stopping));
    expect(find.textContaining("didn't restart"), findsNothing);
  });

  testWidgets("a ready update names its build and opens the confirm sheet", (tester) async {
    stubState(_ready(running: 2, busy: false));
    when(
      () => cubit.restartImpact(computer: any(named: "computer")),
    ).thenAnswer((_) async => _nothing.copyWith(commandCount: 1, commandNames: ["npm run dev"]));
    when(
      () => cubit.restart(
        timing: DesktopRestartTiming.whenIdle,
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => DesktopRestartRequestOutcome.accepted,
    );
    await pumpRow(tester, offline: false);

    expect(find.text("Restart to update"), findsOneWidget);
    expect(find.text("Sesori Desktop 1.11.0 (build 42) is ready"), findsOneWidget);

    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();
    expect(find.textContaining("Restarting stops 1 command: npm run dev."), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_now")), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_dismiss")), findsOneWidget);

    await tester.tap(find.byKey(const Key("desktop_restart_when_idle")));
    await tester.pumpAndSettle();
    verify(
      () => cubit.restart(
        timing: DesktopRestartTiming.whenIdle,
        computer: any(named: "computer"),
      ),
    ).called(1);
    expect(find.byKey(const Key("desktop_restart_now")), findsNothing);
  });

  testWidgets("a bridge that can't say what a restart stops does not offer Restart when idle", (tester) async {
    stubState(_ready(running: 2, busy: false));
    // restartImpact stays null (the setUp default): the bridge couldn't answer.
    await pumpRow(tester, offline: false);

    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();
    expect(find.text("Commands that are still running may stop."), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_now")), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_when_idle")), findsNothing);
    expect(find.byKey(const Key("desktop_restart_dismiss")), findsOneWidget);
  });

  testWidgets("the title follows the restart, stands alone once updated, and offers it again if it fails", (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    void expectTitle(String title, {required String not}) {
      expect(shown(title), findsOneWidget);
      expect(shown(not), findsNothing);
      expect(find.bySemanticsLabel(RegExp("^${RegExp.escape(title)}")), findsOneWidget);
    }

    double height() => tester.getSize(find.byKey(const Key("desktop_restart_setting"))).height;

    stubState(_ready(running: 0, busy: false));
    await pumpRow(tester, offline: false);
    expectTitle("Restart to update", not: "Restarting to update");
    final start = height();
    await emit(tester, _scheduled(busy: false, waitingFor: _waitsForCommand));
    expectTitle("Restart to update", not: "Restarting to update");

    for (final state in [
      _restarting(stage: _stopping),
      _restarting(stage: const DesktopRestartStage.installing()),
      _restarting(stage: const DesktopRestartStage.reconnecting()),
    ]) {
      await emit(tester, state);
      expectTitle("Restarting to update", not: "Restart to update");
      expect(height(), start, reason: "$state");
    }

    await emit(tester, const DesktopRestartOfferState.updated(update: _update));
    expectTitle("Updated to 1.11.0 (build 42)", not: "Restarting to update");
    expect(height(), start);
    // Alone and centred: no line below it.
    expect(shown("Reconnecting…"), findsNothing);
    expect(
      tester.getCenter(shown("Updated to 1.11.0 (build 42)")).dy,
      moreOrLessEquals(tester.getCenter(find.byIcon(TablerRegular.circle_check)).dy, epsilon: 0.5),
    );

    await emit(
      tester,
      const DesktopRestartOfferState.ready(
        update: _update,
        runningSessionCount: 0,
        busy: false,
        notRestarted: true,
      ),
    );
    expectTitle("Restart to update", not: "Restarting to update");
    semantics.dispose();
  });

  testWidgets("a failed restart answers with an error toast", (tester) async {
    stubState(_ready(running: 2, busy: false));
    when(
      () => cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => DesktopRestartRequestOutcome.failed,
    );
    await pumpRow(tester, offline: false);

    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("desktop_restart_now")));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text("Couldn't reach Sesori Desktop. Try again."), findsOneWidget);
    await tester.pump(PregoPopupAlertPresenter.defaultDuration);
    await tester.pumpAndSettle();
  });

  testWidgets("a restart that loses nothing asks nothing", (tester) async {
    stubState(_ready(running: 2, busy: false));
    when(() => cubit.restartImpact(computer: any(named: "computer"))).thenAnswer((_) async => _nothing);
    when(
      () => cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => DesktopRestartRequestOutcome.accepted);
    await pumpRow(tester, offline: false);

    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("desktop_restart_dismiss")), findsNothing);
    verify(
      () => cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("a scheduled restart opens its sheet even when nothing is lost", (tester) async {
    stubState(_scheduled(busy: false, waitingFor: _waitsForCommand));
    when(() => cubit.restartImpact(computer: any(named: "computer"))).thenAnswer((_) async => _nothing);
    await pumpRow(tester, offline: false);

    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("desktop_restart_cancel_scheduled")), findsOneWidget);
    verifyNever(
      () => cubit.restart(
        timing: any(named: "timing"),
        computer: any(named: "computer"),
      ),
    );
  });

  testWidgets("an answer that arrives after the app moved to another computer does nothing", (tester) async {
    final answer = Completer<RestartImpact?>();
    stubState(_ready(running: 0, busy: false));
    when(() => cubit.restartImpact(computer: any(named: "computer"))).thenAnswer((_) => answer.future);
    await pumpRow(tester, offline: false);
    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pump();

    when(() => cubit.computer).thenReturn(const OnlyComputer(bridgeId: "other"));
    answer.complete(_nothing);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("desktop_restart_now")), findsNothing);
    verifyNever(
      () => cubit.restart(
        timing: any(named: "timing"),
        computer: any(named: "computer"),
      ),
    );
  });

  testWidgets("restarting while the sheet animates out leaves Settings open", (tester) async {
    stubState(_ready(running: 0, busy: false));
    when(
      () => cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async {
      when(() => cubit.state).thenReturn(_restarting(stage: _stopping));
      states.add(_restarting(stage: _stopping));
      return DesktopRestartRequestOutcome.accepted;
    });
    await pumpRow(tester, offline: false);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: BlocBuilder<DesktopRestartOfferCubit, DesktopRestartOfferState>(
            bloc: cubit,
            builder: (_, state) => DesktopRestartRow(offer: state, offline: false),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("desktop_restart_setting")).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("desktop_restart_now")));
    await tester.pumpAndSettle();

    verify(
      () => cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: any(named: "computer"),
      ),
    ).called(1);
    expect(navigator.canPop(), isTrue);
  });

  testWidgets("a waiting restart names what it waits for", (tester) async {
    RestartWait wait({
      RestartImpact impact = _nothing,
      int sessionCount = 0,
      List<String> quietPluginIds = const ["cursor"],
      bool activityUnavailable = false,
    }) => RestartWait(
      impact: impact,
      sessionCount: sessionCount,
      quietPluginIds: quietPluginIds,
      activityUnavailable: activityUnavailable,
    );

    stubState(_scheduled(busy: false, waitingFor: null));
    await pumpRow(tester, offline: false);
    expect(find.text("Restarts when idle"), findsOneWidget);

    for (final (waitingFor, line) in [
      (_waitsForCommand, "Waiting for npm run dev"),
      (
        wait(impact: _nothing.copyWith(commandCount: 5, commandNames: ["flutter test", "npm run dev"])),
        "Waiting for flutter test, npm run dev and 3 more",
      ),
      (wait(impact: _nothing.copyWith(commandCount: 2, subAgentCount: 1)), "Waiting for 2 commands"),
      (wait(impact: _nothing.copyWith(subAgentCount: 1, requestCount: 1)), "Waiting for 1 sub-agent"),
      (wait(impact: _nothing.copyWith(requestCount: 2)), "Waiting for 2 answers from you"),
      (
        wait(impact: _nothing.copyWith(scheduledJobCount: 1, scheduledJobNames: ["Nightly backup"])),
        "Waiting for Nightly backup",
      ),
      (wait(sessionCount: 1), "Waiting for 1 session to finish"),
      (wait(), "Waiting for 15 quiet minutes in Cursor"),
      (wait(quietPluginIds: ["cursor", "grok"]), "Waiting for 15 quiet minutes in Cursor and Grok Build"),
      // An activity read that couldn't be established has no harness to name:
      // it reports the real blocker instead of an empty quiet-window wait.
      (wait(quietPluginIds: [], activityUnavailable: true), "Waiting for a clear read of what's running"),
      // A named quiet harness still wins over the unavailable-activity fallback.
      (wait(activityUnavailable: true), "Waiting for 15 quiet minutes in Cursor"),
    ]) {
      await emit(tester, _scheduled(busy: false, waitingFor: waitingFor));
      expect(find.text(line), findsOneWidget);
    }
  });

  testWidgets("a loss-aware bridge shows the new Restart now control", (tester) async {
    stubState(_scheduled(busy: false, waitingFor: null, lossAware: true));
    await pumpRow(tester, offline: false);

    expect(find.text("Restarts when idle"), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_waiting_now")), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_cancel")), findsNothing);
  });

  testWidgets("a legacy bridge keeps its fixed-wait wording and its Cancel control", (tester) async {
    stubState(_scheduled(busy: false, waitingFor: null, lossAware: false));
    when(cubit.cancelScheduled).thenAnswer((_) async => DesktopRestartRequestOutcome.accepted);
    await pumpRow(tester, offline: false);

    expect(find.text("Restarts after 15 quiet minutes"), findsOneWidget);
    expect(find.text("Restarts when idle"), findsNothing);
    expect(find.byKey(const Key("desktop_restart_cancel")), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_waiting_now")), findsNothing);

    await tester.tap(find.byKey(const Key("desktop_restart_cancel")));
    await tester.pumpAndSettle();
    verify(cubit.cancelScheduled).called(1);
  });

  for (final (lossAware, lead) in [
    (true, "Sesori Desktop restarts into 1.11.0 (build 42) once nothing would be lost."),
    (false, "Sesori Desktop restarts into 1.11.0 (build 42) once no session has run for 15 minutes."),
  ]) {
    testWidgets("the sheet says how a restart waits before the bridge has looked, loss-aware $lossAware", (
      tester,
    ) async {
      stubState(_scheduled(busy: false, waitingFor: null, lossAware: lossAware));
      when(() => cubit.restartImpact(computer: any(named: "computer"))).thenAnswer((_) async => _nothing);
      await pumpRow(tester, offline: false);
      await tester.tap(find.text(lossAware ? "Restarts when idle" : "Restarts after 15 quiet minutes"));
      await tester.pumpAndSettle();
      expect(find.text(lead), findsOneWidget);
    });
  }

  testWidgets("a chat that would be cut off is asked about first", (tester) async {
    stubState(_ready(running: 1, busy: false));
    when(
      () => cubit.restartImpact(computer: any(named: "computer")),
    ).thenAnswer((_) async => _nothing.copyWith(cutOffChatCount: 1));
    await pumpRow(tester, offline: false);
    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();
    expect(find.text("1 older chat stops before it has finished."), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_when_idle")), findsOneWidget);
    verifyNever(
      () => cubit.restart(
        computer: any(named: "computer"),
        timing: any(named: "timing"),
      ),
    );
  });

  testWidgets("a waiting restart shows what stops before it restarts now, and can be canceled", (tester) async {
    stubState(_scheduled(busy: false, waitingFor: _waitsForCommand));
    when(cubit.cancelScheduled).thenAnswer((_) async => DesktopRestartRequestOutcome.accepted);
    when(
      () => cubit.restartImpact(computer: any(named: "computer")),
    ).thenAnswer((_) async => _waitsForCommand.impact);
    await pumpRow(tester, offline: false);

    await tester.tap(find.byKey(const Key("desktop_restart_waiting_now")));
    await tester.pumpAndSettle();
    expect(find.text("Version 1.11.0 (build 42) is waiting for npm run dev."), findsOneWidget);
    expect(find.textContaining("Restarting stops 1 command: npm run dev."), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_now")), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_when_idle")), findsNothing);
    expect(find.text("Keep waiting"), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key("desktop_restart_dismiss")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("desktop_restart_dismiss")));
    await tester.pumpAndSettle();
    verifyNever(cubit.cancelScheduled);

    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("desktop_restart_cancel_scheduled")));
    await tester.pumpAndSettle();
    verify(cubit.cancelScheduled).called(1);
  });

  testWidgets("the sheet says what Restart when idle waits for", (tester) async {
    stubState(_ready(running: 0, busy: false));
    await pumpRow(tester, offline: false);
    final command = _waitsForCommand.impact;
    const untilNothingIsLost = WhenIdleRestart.untilNothingIsLost(quietPluginIds: []);
    const noSecret = "It doesn't wait for secrets kept only until a restart.";
    for (final (impact, whenIdle, rule) in [
      (command, untilNothingIsLost, "Restart when idle waits until nothing would be lost."),
      (
        command,
        const WhenIdleRestart.untilNothingIsLost(quietPluginIds: ["cursor", "grok"]),
        "Restart when idle waits until nothing would be lost, and for 15 quiet minutes in Cursor and Grok Build.",
      ),
      (
        command.copyWith(secretCount: 1),
        untilNothingIsLost,
        "Restart when idle waits until nothing would be lost. $noSecret",
      ),
      // An older bridge waits a fixed time, whatever a restart stops.
      (
        command,
        const WhenIdleRestart.afterQuietWindow(),
        "Restart when idle waits until no session has run for 15 minutes.",
      ),
      (
        command.copyWith(secretCount: 1),
        const WhenIdleRestart.afterQuietWindow(),
        "Restart when idle waits until no session has run for 15 minutes. $noSecret",
      ),
    ]) {
      when(() => cubit.restartImpact(computer: any(named: "computer"))).thenAnswer((_) async => impact);
      when(() => cubit.whenIdleFor(impact: impact)).thenReturn(whenIdle);
      await tester.tap(find.byKey(const Key("desktop_restart_setting")));
      await tester.pumpAndSettle();
      expect(find.text(rule), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key("desktop_restart_dismiss")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("desktop_restart_dismiss")));
      await tester.pumpAndSettle();
    }
  });

  testWidgets("a waiting restart's sheet says it doesn't wait for secrets while there is one", (tester) async {
    stubState(_scheduled(busy: false, waitingFor: _waitsForCommand));
    await pumpRow(tester, offline: false);
    for (final (secretCount, shown) in [(0, findsNothing), (1, findsOneWidget)]) {
      when(
        () => cubit.restartImpact(computer: any(named: "computer")),
      ).thenAnswer((_) async => _waitsForCommand.impact.copyWith(secretCount: secretCount));
      await tester.tap(find.byKey(const Key("desktop_restart_setting")));
      await tester.pumpAndSettle();
      expect(find.text("It doesn't wait for secrets kept only until a restart."), shown);
      await tester.ensureVisible(find.byKey(const Key("desktop_restart_dismiss")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("desktop_restart_dismiss")));
      await tester.pumpAndSettle();
    }
  });

  testWidgets("at the largest text on a small phone a waiting row keeps its line whole", (tester) async {
    tester.view
      ..physicalSize = const Size(320, 1200)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 3.1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    stubState(_scheduled(busy: false, waitingFor: _waitsForCommand));
    await pumpRow(tester, offline: false);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key("desktop_restart_waiting_now")), findsNothing);
  });

  testWidgets("busy disables the actions until the request answers", (tester) async {
    stubState(_scheduled(busy: true, waitingFor: _waitsForCommand));
    await pumpRow(tester, offline: false);

    expect(button(tester, "desktop_restart_waiting_now").onPressed, isNull);
    expect(row(tester).busy, isTrue);
    expect(row(tester).onTap, isNull);

    // The sheet can be open when a request starts.
    await emit(tester, _scheduled(busy: false, waitingFor: _waitsForCommand));
    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();
    await emit(tester, _scheduled(busy: true, waitingFor: _waitsForCommand));
    expect(button(tester, "desktop_restart_now").onPressed, isNull);
    expect(button(tester, "desktop_restart_cancel_scheduled").onPressed, isNull);
    expect(button(tester, "desktop_restart_dismiss").onPressed, isNotNull);
  });

  testWidgets("the sheet closes when the update goes", (tester) async {
    stubState(_ready(running: 2, busy: false));
    await pumpRow(tester, offline: false);
    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();

    await emit(tester, _restarting(stage: _stopping));

    expect(find.byKey(const Key("desktop_restart_now")), findsNothing);
    expect(shown("Restarting Sesori Desktop…"), findsOneWidget);
    expect(row(tester).busy, isTrue);
    expect(row(tester).onTap, isNull);
  });

  testWidgets("offline, the row waits like the rows beside it", (tester) async {
    stubState(_scheduled(busy: false, waitingFor: _waitsForCommand));
    await pumpRow(tester, offline: true);

    expect(row(tester).onTap, isNull);
    expect(button(tester, "desktop_restart_waiting_now").onPressed, isNull);
  });

  testWidgets("the Settings gear carries a dot while an update waits", (tester) async {
    final semantics = tester.ensureSemantics();
    stubState(_ready(running: 2, busy: false));
    await pumpRow(tester, offline: false);
    expect(dotScale(tester), 1);
    expect(find.bySemanticsLabel("Settings, a Sesori Desktop update is ready"), findsOneWidget);

    await emit(tester, _scheduled(busy: false, waitingFor: _waitsForCommand));
    expect(dotScale(tester), 1);

    await emit(tester, const DesktopRestartOfferState.hidden());
    expect(dotScale(tester), 0);
    expect(find.bySemanticsLabel("Settings"), findsOneWidget);
    semantics.dispose();
  });

  group("a restart from here names each stage", () {
    const fixture = DesktopUpdateVersion(version: "2.0.1", internalBuildNumber: null);

    Future<void> pumpStage(
      WidgetTester tester,
      DesktopRestartOfferState state, {
      bool reduceMotion = false,
      ValueSetter<String?>? onSelected,
    }) async {
      stubState(state);
      await tester.pumpWidget(
        BlocProvider<DesktopRestartOfferCubit>.value(
          value: cubit,
          child: MaterialApp(
            theme: buildPregoThemeData(brightness: Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
              child: child ?? const SizedBox.shrink(),
            ),
            home: Scaffold(
              body: switch (onSelected) {
                final onSelected? => SelectionArea(
                  onSelectionChanged: (content) => onSelected(content?.plainText),
                  child: DesktopRestartRow(offer: state, offline: false),
                ),
                null => DesktopRestartRow(offer: state, offline: false),
              },
            ),
          ),
        ),
      );
      await tester.pump();
    }

    for (final (count, commands, label) in [
      (2, 0, "Stopping 2 agents…"),
      (1, 0, "Stopping 1 agent…"),
      (0, 0, "Restarting Sesori Desktop…"),
      (2, 2, "Stopping 2 agents and 2 commands…"),
      (1, 1, "Stopping 1 agent and 1 command…"),
      (0, 3, "Stopping 3 commands…"),
    ]) {
      testWidgets("stopping $count agents and $commands commands reads $label", (tester) async {
        await pumpStage(
          tester,
          DesktopRestartOfferState.restarting(
            slow: false,
            update: fixture,
            stage: DesktopRestartStage.stopping(runningSessionCount: count, commandCount: commands),
          ),
        );

        expect(shown(label), findsOneWidget);
        expect(row(tester).busy, isTrue);
      });
    }

    testWidgets("installing names the version", (tester) async {
      await pumpStage(
        tester,
        const DesktopRestartOfferState.restarting(
          slow: false,
          update: fixture,
          stage: DesktopRestartStage.installing(),
        ),
      );

      expect(shown("Installing 2.0.1 and restarting…"), findsOneWidget);
      expect(row(tester).busy, isTrue);
    });

    testWidgets("reconnecting says so", (tester) async {
      await pumpStage(
        tester,
        const DesktopRestartOfferState.restarting(
          slow: false,
          update: fixture,
          stage: DesktopRestartStage.reconnecting(),
        ),
      );

      expect(shown("Reconnecting…"), findsOneWidget);
      expect(row(tester).busy, isTrue);
    });

    testWidgets("selecting the row copies only the visible stage", (tester) async {
      String? selected;
      await pumpStage(
        tester,
        const DesktopRestartOfferState.restarting(
          slow: false,
          update: fixture,
          stage: DesktopRestartStage.reconnecting(),
        ),
        onSelected: (text) => selected = text,
      );

      tester.state<SelectableRegionState>(find.byType(SelectableRegion)).selectAll(SelectionChangedCause.keyboard);
      await tester.pump();

      expect(selected, contains("Reconnecting…"));
      for (final hidden in [
        "Stopping",
        "Restarting Sesori Desktop…",
        "Installing 2.0.1 and restarting…",
        "This is taking longer than usual",
        "Updated to 2.0.1",
      ]) {
        expect(selected, isNot(contains(hidden)), reason: hidden);
      }
    });

    testWidgets("screen readers hear only the visible stage", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpStage(
        tester,
        const DesktopRestartOfferState.restarting(
          slow: false,
          update: fixture,
          stage: DesktopRestartStage.reconnecting(),
        ),
      );

      expect(find.bySemanticsLabel(RegExp("Reconnecting…")), findsOneWidget);
      for (final hidden in [
        "Stopping",
        "Restarting Sesori Desktop…",
        "Installing 2.0.1 and restarting…",
        "This is taking longer than usual",
        "Updated to 2.0.1",
      ]) {
        expect(find.bySemanticsLabel(RegExp(RegExp.escape(hidden))), findsNothing, reason: hidden);
      }
      semantics.dispose();
    });

    testWidgets("a slow restart says it is taking longer, in any stage", (tester) async {
      await pumpStage(
        tester,
        const DesktopRestartOfferState.restarting(slow: true, update: fixture, stage: DesktopRestartStage.installing()),
      );

      expect(shown("This is taking longer than usual"), findsOneWidget);
      expect(shown("Installing 2.0.1 and restarting…"), findsNothing);
      expect(row(tester).busy, isTrue);
    });

    testWidgets("updated settles with a check mark", (tester) async {
      await pumpStage(tester, const DesktopRestartOfferState.updated(update: fixture));

      expect(shown("Updated to 2.0.1"), findsOneWidget);
      expect(row(tester).busy, isFalse);
      expect(row(tester).icon, TablerRegular.circle_check);
    });

    for (final (width, textScale, reduceMotion) in [(393.0, 1.8, false), (360.0, 1.6, true)]) {
      testWidgets("the rows below stay put through every stage ($width wide, ${textScale}x text)", (tester) async {
        stubState(
          const DesktopRestartOfferState.restarting(
            slow: false,
            update: fixture,
            stage: DesktopRestartStage.stopping(runningSessionCount: 2, commandCount: 2),
          ),
        );
        await tester.pumpWidget(
          BlocProvider<DesktopRestartOfferCubit>.value(
            value: cubit,
            child: MaterialApp(
              theme: buildPregoThemeData(brightness: Brightness.light),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: reduceMotion),
                child: child ?? const SizedBox.shrink(),
              ),
              home: Scaffold(
                body: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: SizedBox(
                    width: width,
                    child: BlocBuilder<DesktopRestartOfferCubit, DesktopRestartOfferState>(
                      builder: (_, state) => Column(
                        children: [
                          DesktopRestartRow(offer: state, offline: false),
                          const SizedBox(key: Key("below"), height: 1),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        double below() => tester.getTopLeft(find.byKey(const Key("below"))).dy;
        final start = below();

        for (final state in [
          const DesktopRestartOfferState.restarting(
            slow: true,
            update: fixture,
            stage: DesktopRestartStage.stopping(runningSessionCount: 2, commandCount: 2),
          ),
          const DesktopRestartOfferState.restarting(
            slow: false,
            update: fixture,
            stage: DesktopRestartStage.installing(),
          ),
          const DesktopRestartOfferState.restarting(
            slow: true,
            update: fixture,
            stage: DesktopRestartStage.installing(),
          ),
          const DesktopRestartOfferState.restarting(
            slow: false,
            update: fixture,
            stage: DesktopRestartStage.reconnecting(),
          ),
          const DesktopRestartOfferState.updated(update: fixture),
        ]) {
          await emit(tester, state);
          expect(below(), start, reason: "$state");
        }
      });
    }

    testWidgets("with reduced motion the busy row's spinner stands still", (tester) async {
      await pumpStage(
        tester,
        const DesktopRestartOfferState.restarting(
          slow: false,
          update: fixture,
          stage: DesktopRestartStage.installing(),
        ),
        reduceMotion: true,
      );

      final spinners = tester.widgetList<PregoSteppedActivityIndicator>(find.byType(PregoSteppedActivityIndicator));
      expect(spinners, isNotEmpty);
      expect(spinners.every((spinner) => !spinner.animating), isTrue);
    });
  });

  group("in the app's font", () {
    setUpAll(loadAppFont);

    testWidgets("at the largest text on a small phone the confirm sheet cuts no word", (tester) async {
      tester.view.physicalSize = const Size(320, 568) * tester.view.devicePixelRatio;
      tester.platformDispatcher.textScaleFactorTestValue = 3.1;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      stubState(_ready(running: 2, busy: false));
      when(
        () => cubit.restartImpact(computer: any(named: "computer")),
      ).thenAnswer((_) async => _nothing.copyWith(commandCount: 1, commandNames: ["npm run dev"]));
      await pumpRow(tester, offline: false);
      await tester.tap(find.byKey(const Key("desktop_restart_setting")));
      await tester.pumpAndSettle();
      for (final words in ["Restart to update?", "Restart now", "Restart when idle", "Cancel"]) {
        expect(tester.renderObject<RenderParagraph>(find.text(words)).didExceedMaxLines, isFalse, reason: words);
      }
    });
  });
}
