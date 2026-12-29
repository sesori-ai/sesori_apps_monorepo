import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

class _MockMcpSignInCubit() extends MockCubit<McpSignInState> implements McpSignInCubit;

void main() {
  late _MockMcpSignInCubit cubit;
  late List<String> helpNotes;

  setUp(() {
    cubit = _MockMcpSignInCubit();
    helpNotes = [];
    when(() => cubit.openBrowser()).thenAnswer((_) async {});
    when(() => cubit.retry()).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester tester, {required McpSignInState state}) async {
    when(() => cubit.state).thenReturn(state);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<McpSignInCubit>.value(
            value: cubit,
            child: McpSignInView(
              serverName: "acme-issues",
              pluginId: "claude",
              agentName: "Bug Triage",
              askForHelp: ({required note}) async => helpNotes.add(note),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("while approving, names the service, the agent and the harness, and an open page opens again on tap", (
    tester,
  ) async {
    await pump(tester, state: const McpSignInApproving(browser: McpSignInBrowser.open));

    expect(find.text("Bug Triage will use your acme-issues account."), findsOneWidget);
    expect(find.text("Approve access in your browser"), findsOneWidget);
    expect(find.textContaining("“Claude Code”"), findsOneWidget);

    // The app can't tell whether the user closed the page, so it always opens it again.
    await tester.tap(find.byKey(const Key("mcp-sign-in-open-again")));
    verify(() => cubit.openBrowser()).called(1);
  });

  testWidgets("Cancel on a sign-in the harness can't stop says why and stops nothing", (tester) async {
    when(() => cubit.canCancel).thenReturn(false);
    await pump(tester, state: const McpSignInApproving(browser: McpSignInBrowser.open));

    await tester.tap(find.byKey(const Key("mcp-sign-in-cancel")));
    await tester.pump();
    expect(find.text("Claude Code can't stop this sign-in from here"), findsOneWidget);
    verifyNever(() => cubit.cancel());
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("a page that didn't open opens again on tap", (tester) async {
    await pump(tester, state: const McpSignInApproving(browser: McpSignInBrowser.failed));

    expect(find.text("The sign-in page didn't open. Open it again."), findsOneWidget);
    await tester.tap(find.byKey(const Key("mcp-sign-in-open-again")));
    verify(() => cubit.openBrowser()).called(1);
  });

  testWidgets("a page that lost the app says to close it and opens again on tap", (tester) async {
    await pump(tester, state: const McpSignInApproving(browser: McpSignInBrowser.lost));

    expect(
      find.text("The sign-in page lost its connection to Sesori. Close it, then open it again below."),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key("mcp-sign-in-open-again")));
    verify(() => cubit.openBrowser()).called(1);
  });

  testWidgets("a computer that is away while finishing says so and can be cancelled", (tester) async {
    await pump(tester, state: const McpSignInFinishing(computerAway: true));

    expect(find.text("Your computer isn't connected. Check that it's on and Sesori is running."), findsOneWidget);
    expect(find.byKey(const Key("mcp-sign-in-cancel")), findsOneWidget);
  });

  testWidgets("connected says what changed and offers Done", (tester) async {
    await pump(tester, state: const McpSignInConnected());

    expect(find.text("acme-issues is connected"), findsOneWidget);
    expect(find.byKey(const Key("mcp-sign-in-done")), findsOneWidget);
    expect(find.byKey(const Key("mcp-sign-in-retry")), findsNothing);
  });

  testWidgets("a declined sign-in offers Try again and Not now, without details", (tester) async {
    await pump(tester, state: const McpSignInStopped(reason: McpSignInStopReason.declined));

    expect(find.text("You declined access on the acme-issues page. Nothing changed."), findsOneWidget);
    expect(find.byKey(const Key("mcp-sign-in-details")), findsNothing);
    expect(find.byKey(const Key("mcp-sign-in-ask-sesori")), findsNothing);
    await tester.tap(find.byKey(const Key("mcp-sign-in-retry")));
    verify(() => cubit.retry()).called(1);
  });

  testWidgets("a failure shows details for Sesori, and Ask Sesori for help sends them", (tester) async {
    await pump(tester, state: const McpSignInFailed(problem: McpSignInProblem.serverNotFound));

    expect(find.text("Couldn't connect acme-issues"), findsOneWidget);
    expect(find.text("Bug Triage's session has no server called acme-issues."), findsOneWidget);
    expect(find.text("Claude Code · acme-issues · serverNotFound"), findsOneWidget);

    await tester.tap(find.byKey(const Key("mcp-sign-in-ask-sesori")));
    await tester.pump();
    expect(helpNotes, [
      "Signing in to acme-issues failed: Claude Code · acme-issues · serverNotFound. Can you help?",
    ]);
  });
}
