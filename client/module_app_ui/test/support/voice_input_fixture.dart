import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";

/// Gives the fields in [child] a microphone whose recordings read [spoken], or
/// can't be written out when that is null. With a [transcript], the words come
/// once that does.
VoiceFieldsScope voiceFieldsFixture({required String? spoken, Future<String>? transcript, required Widget child}) =>
    VoiceFieldsScope(
      createCubit: () {
        final service = MockVoiceTranscriptionService();
        final session = stubVoiceTranscriptionService(service: service);
        when(() => service.stopAndTranscribe(session: session)).thenAnswer(
          (_) async => spoken == null
              ? throw VoiceTranscriptionError.networkError(innerError: null)
              : afterRecordingResult(transcript: await (transcript ?? Future.value(spoken))),
        );
        final connection = MockConnectionService();
        when(() => connection.currentStatus).thenReturn(const ConnectionStatus.disconnected());
        return VoiceFieldsCubit(
          service: service,
          connectionService: connection,
          authSession: FakeAuthSession(initialState: const AuthState.initial()),
        );
      },
      child: child,
    );

/// Holds the microphone in the field [field] long enough to record.
Future<TestGesture> holdMicrophone({required WidgetTester tester, required Finder field}) async {
  final gesture = await tester.startGesture(
    tester.getCenter(find.descendant(of: field, matching: find.byKey(const ValueKey("voice-field-microphone")))),
  );
  await tester.pump();
  // The waveform never settles.
  await tester.pump(const Duration(milliseconds: 300));
  return gesture;
}
