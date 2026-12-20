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
        ),
        endReason: OmnioVoiceConnectFailed(),
      ),
    );
    await tester.pumpWidget(_sheet(cubit: cubit));

    expect(find.text("Couldn't connect to Omnio."), findsOneWidget);
    expect(find.text("120 ms"), findsOneWidget);
    expect(find.text("640 ms"), findsOneWidget);
    expect(find.text("Not reached"), findsOneWidget);
    await tester.tap(find.byKey(const Key("omnio-voice-again")));
    verify(() => cubit.retry()).called(1);
  });

  const noMetrics = OmnioVoiceMetrics(primerFetch: null, interactionCreated: null, ready: null);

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
