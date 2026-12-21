import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

class _MockOmnioVoiceCubit() extends MockCubit<OmnioVoiceState> implements OmnioVoiceCubit;

Widget _sheet({required OmnioVoiceCubit cubit}) => MaterialApp(
  theme: ThemeData(extensions: [PregoDesignSystem.light]),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: BlocProvider<OmnioVoiceCubit>.value(value: cubit, child: const OmnioVoiceSheetBody()),
  ),
);

void main() {
  late _MockOmnioVoiceCubit cubit;

  setUp(() {
    cubit = _MockOmnioVoiceCubit();
    when(() => cubit.retry()).thenAnswer((_) async {});
  });

  testWidgets("connecting says so, with no button", (tester) async {
    when(() => cubit.state).thenReturn(const OmnioVoiceConnecting());
    await tester.pumpWidget(_sheet(cubit: cubit));

    expect(find.text("Connecting…"), findsOneWidget);
    expect(find.byKey(const Key("omnio-voice-stop")), findsNothing);
  });

  testWidgets("live shows what Omnio says, and Stop stops it", (tester) async {
    when(() => cubit.state).thenReturn(const OmnioVoiceLive(caption: "We ship today."));
    await tester.pumpWidget(_sheet(cubit: cubit));

    expect(find.text("We ship today."), findsOneWidget);
    await tester.tap(find.byKey(const Key("omnio-voice-stop")));
    verify(() => cubit.stop()).called(1);
  });

  testWidgets("live before Omnio speaks invites the user to talk", (tester) async {
    when(() => cubit.state).thenReturn(const OmnioVoiceLive(caption: null));
    await tester.pumpWidget(_sheet(cubit: cubit));

    expect(find.text("Listening. Go ahead and talk."), findsOneWidget);
  });

  testWidgets("ended shows why and the timings, and can talk again", (tester) async {
    when(() => cubit.state).thenReturn(
      const OmnioVoiceEnded(
        metrics: OmnioVoiceMetrics(
          primerFetch: Duration(milliseconds: 120),
          interactionCreated: Duration(milliseconds: 640),
          ready: null,
          firstAgentOutput: null,
          firstAudio: null,
          summaryGeneration: Duration(milliseconds: 1500),
          summaryInContext: null,
          summaryRejected: false,
          firstSentenceBeforeSummary: true,
          summaryToolCalls: 2,
          summaryToolTimeouts: 1,
          askOrchestratorCalls: 3,
          interruptions: 4,
        ),
        endReason: OmnioVoiceConnectFailed(
          failure: OmnioConnectFailure(
            fault: OmnioOfferRefused(statusCode: 415),
            iceGathering: OmnioIceGathering.complete,
            relayCandidates: 5,
          ),
        ),
      ),
    );
    await tester.pumpWidget(_sheet(cubit: cubit));

    expect(find.text("Couldn't connect to Omnio."), findsOneWidget);
    expect(find.text("Failed step"), findsOneWidget);
    expect(find.text("Offer refused (415)"), findsOneWidget);
    expect(find.text("Complete"), findsOneWidget);
    expect(find.text("Relay candidates"), findsOneWidget);
    expect(find.text("5"), findsOneWidget);
    expect(find.text("120 ms"), findsOneWidget);
    expect(find.text("640 ms"), findsOneWidget);
    expect(find.text("Not reached"), findsNWidgets(4));
    expect(find.text("1500 ms"), findsOneWidget);
    expect(find.text("Summary rejected"), findsOneWidget);
    expect(find.text("Spoke before summary"), findsOneWidget);
    expect(find.text("Yes"), findsOneWidget);
    expect(find.text("No"), findsOneWidget);
    expect(find.text("2 (1 timed out)"), findsOneWidget);
    expect(find.text("3"), findsOneWidget);
    expect(find.text("4"), findsOneWidget);
    await tester.tap(find.byKey(const Key("omnio-voice-again")));
    verify(() => cubit.retry()).called(1);
  });

  const noMetrics = OmnioVoiceMetrics(
    primerFetch: null,
    interactionCreated: null,
    ready: null,
    firstAgentOutput: null,
    firstAudio: null,
    summaryGeneration: null,
    summaryInContext: null,
    summaryRejected: false,
    firstSentenceBeforeSummary: null,
    summaryToolCalls: 0,
    summaryToolTimeouts: 0,
    askOrchestratorCalls: 0,
    interruptions: 0,
  );

  testWidgets("a connect that failed at ICE gathering names the step and the ICE state", (tester) async {
    when(() => cubit.state).thenReturn(
      const OmnioVoiceEnded(
        metrics: noMetrics,
        endReason: OmnioVoiceConnectFailed(
          failure: OmnioConnectFailure(
            fault: OmnioConnectStepFault(step: OmnioConnectStep.iceGathering),
            iceGathering: OmnioIceGathering.timedOut,
            relayCandidates: 0,
          ),
        ),
      ),
    );
    await tester.pumpWidget(_sheet(cubit: cubit));

    // The ICE gathering row's label, and the failed step's value.
    expect(find.text("ICE gathering"), findsNWidgets(2));
    expect(find.text("Timed out"), findsOneWidget);
    expect(find.text("0"), findsNWidgets(4));
  });

  testWidgets("other end reasons show no connect rows", (tester) async {
    when(() => cubit.state).thenReturn(const OmnioVoiceEnded(metrics: noMetrics, endReason: OmnioVoiceBackgrounded()));
    await tester.pumpWidget(_sheet(cubit: cubit));

    expect(find.text("Failed step"), findsNothing);
    expect(find.text("Relay candidates"), findsNothing);
  });

  testWidgets("ended in the background says so", (tester) async {
    when(() => cubit.state).thenReturn(const OmnioVoiceEnded(metrics: noMetrics, endReason: OmnioVoiceBackgrounded()));
    await tester.pumpWidget(_sheet(cubit: cubit));

    expect(find.text("The call ended when Sesori left the screen."), findsOneWidget);
  });

  testWidgets("ended without Omnio getting ready says so", (tester) async {
    when(() => cubit.state).thenReturn(const OmnioVoiceEnded(metrics: noMetrics, endReason: OmnioVoiceReadyTimeout()));
    await tester.pumpWidget(_sheet(cubit: cubit));

    expect(find.text("Omnio didn't get ready in time."), findsOneWidget);
  });
}
