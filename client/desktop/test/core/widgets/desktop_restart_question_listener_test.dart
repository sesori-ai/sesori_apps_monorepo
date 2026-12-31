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

  setUp(() {
    cubit = _MockBridgeControlCubit();
    questions = StreamController.broadcast();
    addTearDown(questions.close);
    final state = _MockBridgeControlState();
    when(() => state.updateState).thenReturn(const DesktopUpdateReady(version: "2.1.0", internalBuildNumber: null));
    when(() => cubit.state).thenReturn(state);
    when(() => cubit.restartQuestions).thenAnswer((_) => questions.stream);
    when(() => cubit.restartToUpdate()).thenAnswer((_) async {});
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

    await tester.tap(find.byKey(const Key("restart_question_cancel")));
    await tester.pumpAndSettle();
    verifyNever(() => cubit.restartToUpdate());
    expect(find.byKey(const Key("restart_question_now")), findsNothing);

    questions.add(null);
    await tester.pumpAndSettle();
    expect(find.text("Commands that are still running may stop."), findsOneWidget);
    await tester.tap(find.byKey(const Key("restart_question_now")));
    await tester.pumpAndSettle();
    verify(() => cubit.restartToUpdate()).called(1);
  });
}
