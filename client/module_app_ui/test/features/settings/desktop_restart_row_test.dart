import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/settings/widgets/desktop_restart_row.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

class _MockDesktopRestartOfferCubit() extends MockCubit<DesktopRestartOfferState> implements DesktopRestartOfferCubit;

const _update = DesktopUpdateVersion(version: "1.11.0", internalBuildNumber: 42);

DesktopRestartOfferState _ready({required int running, required bool busy}) =>
    DesktopRestartOfferState.ready(update: _update, runningSessionCount: running, busy: busy);

DesktopRestartOfferState _scheduled({required bool busy}) =>
    DesktopRestartOfferState.scheduled(update: _update, runningSessionCount: 0, busy: busy);

void main() {
  late _MockDesktopRestartOfferCubit cubit;
  late StreamController<DesktopRestartOfferState> states;

  setUp(() {
    cubit = _MockDesktopRestartOfferCubit();
    states = StreamController<DesktopRestartOfferState>.broadcast();
    addTearDown(states.close);
  });

  void stubState(DesktopRestartOfferState state) => whenListen(cubit, states.stream, initialState: state);

  Future<void> emit(WidgetTester tester, DesktopRestartOfferState state) async {
    when(() => cubit.state).thenReturn(state);
    states.add(state);
    await tester.pumpAndSettle();
  }

  Future<void> pumpRow(WidgetTester tester, {required bool offline}) => tester.pumpWidget(
    BlocProvider<DesktopRestartOfferCubit>.value(
      value: cubit,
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

  PregoGroupedRow row(WidgetTester tester) =>
      tester.widget<PregoGroupedRow>(find.byKey(const Key("desktop_restart_setting")));

  PregoButtonsSolid button(WidgetTester tester, String key) => tester.widget<PregoButtonsSolid>(find.byKey(Key(key)));

  double dotScale(WidgetTester tester) =>
      tester.widget<AnimatedScale>(find.byKey(const Key("settings-update-dot"))).scale;

  testWidgets("a ready update names its build and opens the confirm sheet", (tester) async {
    stubState(_ready(running: 2, busy: false));
    when(() => cubit.restart(timing: DesktopRestartTiming.whenIdle)).thenAnswer(
      (_) async => DesktopRestartRequestOutcome.accepted,
    );
    await pumpRow(tester, offline: false);

    expect(find.text("Restart to update"), findsOneWidget);
    expect(find.text("Sesori Desktop 1.11.0 (build 42) is ready"), findsOneWidget);

    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();
    expect(find.text("Restarting now interrupts 2 running sessions."), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_now")), findsOneWidget);
    expect(find.byKey(const Key("desktop_restart_dismiss")), findsOneWidget);

    // The count follows the computer while the sheet is open.
    await emit(tester, _ready(running: 1, busy: false));
    expect(find.text("Restarting now interrupts 1 running session."), findsOneWidget);

    await tester.tap(find.byKey(const Key("desktop_restart_when_idle")));
    await tester.pumpAndSettle();
    verify(() => cubit.restart(timing: DesktopRestartTiming.whenIdle)).called(1);
    expect(find.byKey(const Key("desktop_restart_now")), findsNothing);
  });

  testWidgets("a failed restart answers with an error toast", (tester) async {
    stubState(_ready(running: 2, busy: false));
    when(() => cubit.restart(timing: DesktopRestartTiming.now)).thenAnswer(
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

  testWidgets("restarting while the sheet animates out leaves Settings open", (tester) async {
    stubState(_ready(running: 0, busy: false));
    when(() => cubit.restart(timing: DesktopRestartTiming.now)).thenAnswer((_) async {
      when(() => cubit.state).thenReturn(const DesktopRestartOfferState.restarting(update: _update));
      states.add(const DesktopRestartOfferState.restarting(update: _update));
      return DesktopRestartRequestOutcome.accepted;
    });
    await pumpRow(tester, offline: false);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: BlocBuilder<DesktopRestartOfferCubit, DesktopRestartOfferState>(
              bloc: cubit,
              builder: (_, state) => DesktopRestartRow(offer: state, offline: false),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("desktop_restart_setting")).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("desktop_restart_now")));
    await tester.pumpAndSettle();

    verify(() => cubit.restart(timing: DesktopRestartTiming.now)).called(1);
    expect(navigator.canPop(), isTrue);
  });

  testWidgets("a scheduled restart cancels from the row or the sheet", (tester) async {
    stubState(_scheduled(busy: false));
    when(cubit.cancelScheduled).thenAnswer((_) async => DesktopRestartRequestOutcome.accepted);
    await pumpRow(tester, offline: false);

    expect(find.text("Restarts after 15 quiet minutes"), findsOneWidget);
    await tester.tap(find.byKey(const Key("desktop_restart_cancel")));
    await tester.pumpAndSettle();
    verify(cubit.cancelScheduled).called(1);

    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("desktop_restart_when_idle")), findsNothing);
    expect(find.text("Close"), findsOneWidget);
    await tester.tap(find.byKey(const Key("desktop_restart_cancel_scheduled")));
    await tester.pumpAndSettle();
    verify(cubit.cancelScheduled).called(1);
  });

  testWidgets("busy disables the actions until the request answers", (tester) async {
    stubState(_scheduled(busy: true));
    await pumpRow(tester, offline: false);

    expect(button(tester, "desktop_restart_cancel").onPressed, isNull);
    expect(row(tester).busy, isTrue);

    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();
    expect(button(tester, "desktop_restart_now").onPressed, isNull);
    expect(button(tester, "desktop_restart_cancel_scheduled").onPressed, isNull);
    expect(button(tester, "desktop_restart_dismiss").onPressed, isNotNull);
  });

  testWidgets("the sheet closes when the update goes", (tester) async {
    stubState(_ready(running: 2, busy: false));
    await pumpRow(tester, offline: false);
    await tester.tap(find.byKey(const Key("desktop_restart_setting")));
    await tester.pumpAndSettle();

    await emit(tester, const DesktopRestartOfferState.restarting(update: _update));

    expect(find.byKey(const Key("desktop_restart_now")), findsNothing);
    expect(find.text("Restarting Sesori Desktop…"), findsOneWidget);
    expect(row(tester).busy, isTrue);
    expect(row(tester).onTap, isNull);
  });

  testWidgets("offline, the row waits like the rows beside it", (tester) async {
    stubState(_scheduled(busy: false));
    await pumpRow(tester, offline: true);

    expect(row(tester).onTap, isNull);
    expect(button(tester, "desktop_restart_cancel").onPressed, isNull);
  });

  testWidgets("the Settings gear carries a dot while an update waits", (tester) async {
    final semantics = tester.ensureSemantics();
    stubState(_ready(running: 2, busy: false));
    await pumpRow(tester, offline: false);
    expect(dotScale(tester), 1);
    expect(find.bySemanticsLabel("Settings, a Sesori Desktop update is ready"), findsOneWidget);

    await emit(tester, _scheduled(busy: false));
    expect(dotScale(tester), 1);

    await emit(tester, const DesktopRestartOfferState.hidden());
    expect(dotScale(tester), 0);
    expect(find.bySemanticsLabel("Settings"), findsOneWidget);
    semantics.dispose();
  });
}
