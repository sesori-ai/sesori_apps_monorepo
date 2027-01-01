import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/session_abort_scope_dialog.dart";
import "package:sesori_app_ui/src/l10n/app_localizations.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockSessionDetailCubit() extends Mock implements SessionDetailCubit;

SessionAbortOutcome _refusal(SessionAbortRefusalReason reason) =>
    SessionAbortOutcome.notAccepted(refusal: SessionAbortNotPerformedRefusal(reason: reason));

Future<void> _pumpStopButton(WidgetTester tester, _MockSessionDetailCubit cubit) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: "/",
        builder: (context, state) => TextButton(
          onPressed: () => stopSessionWithScope(context: context, cubit: cubit),
          child: const Text("stop"),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
  await tester.tap(find.text("stop"));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("follow-up background refusal explains restart recovery", (tester) async {
    final cubit = _MockSessionDetailCubit();
    when(
      () => cubit.abort(subAgents: SessionAbortSubAgentPolicy.confirm),
    ).thenAnswer(
      (_) async => const SessionAbortOutcome.rejected(
        rejection: SessionAbortRejection(runningSubAgentCount: 1, mainAgentRunning: true),
      ),
    );
    when(
      () => cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop),
    ).thenAnswer((_) async => _refusal(SessionAbortRefusalReason.residentWorkCompletionUnknown));

    await _pumpStopButton(tester, cubit);
    await tester.tap(find.text("Stop main agent and 1 sub-agent"));
    await tester.pumpAndSettle();
    expect(find.text("Session not stopped"), findsOneWidget);
    expect(find.textContaining("Restart the harness, then try again."), findsOneWidget);

    await tester.tap(find.text("Cancel"));
    await tester.pumpAndSettle();
    reset(cubit);
    when(
      () => cubit.abort(subAgents: SessionAbortSubAgentPolicy.confirm),
    ).thenAnswer((_) async => _refusal(SessionAbortRefusalReason.unknownEnumValue));
    await tester.tap(find.text("stop"));
    await tester.pumpAndSettle();
    expect(find.text("Sesori couldn’t safely stop this session. Restart the harness, then try again."), findsOneWidget);
  });

  testWidgets("sub-agent refusal asks the user to stop the parent session", (tester) async {
    final cubit = _MockSessionDetailCubit();
    when(
      () => cubit.abort(subAgents: SessionAbortSubAgentPolicy.confirm),
    ).thenAnswer((_) async => _refusal(SessionAbortRefusalReason.subAgentStopUnsupported));

    await _pumpStopButton(tester, cubit);

    expect(find.text("Session not stopped"), findsOneWidget);
    expect(
      find.text("Stop the parent session; this harness cannot stop sub-agents individually."),
      findsOneWidget,
    );
  });

  testWidgets("an unconfirmed stop says the harness goes on", (tester) async {
    final cubit = _MockSessionDetailCubit();
    when(() => cubit.state).thenReturn(const SessionDetailState.loading(launchHandoff: null, seededComposer: null));
    when(
      () => cubit.abort(subAgents: SessionAbortSubAgentPolicy.confirm),
    ).thenAnswer((_) async => _refusal(SessionAbortRefusalReason.turnStopUnconfirmed));

    await _pumpStopButton(tester, cubit);

    expect(find.text("Session not stopped"), findsOneWidget);
    expect(
      find.text(
        "This harness is still working on a turn from before Sesori restarted, and it didn’t confirm the stop. "
        "Try again, or wait for it to finish.",
      ),
      findsOneWidget,
    );
  });

  testWidgets("a stop that could not be sent says so", (tester) async {
    final cubit = _MockSessionDetailCubit();
    when(
      () => cubit.abort(subAgents: SessionAbortSubAgentPolicy.confirm),
    ).thenAnswer((_) async => const SessionAbortOutcome.failed());

    await _pumpStopButton(tester, cubit);

    expect(find.text("It may still be running. Reconnect and try again."), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });
}
