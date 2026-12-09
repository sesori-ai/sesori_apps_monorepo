import "package:firebase_remote_config/firebase_remote_config.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_mobile/core/platform/firebase_feedback_prompt_config_source.dart";
import "package:sesori_mobile/core/platform/firebase_remote_config_client.dart";
import "package:sesori_mobile/core/platform/remote_config_flags.dart";

class _MockFirebaseRemoteConfig() extends Mock implements FirebaseRemoteConfig;

void main() {
  late _MockFirebaseRemoteConfig remoteConfig;
  late FirebaseFeedbackPromptConfigSource source;

  setUpAll(() {
    registerFallbackValue(
      RemoteConfigSettings(
        fetchTimeout: const Duration(minutes: 1),
        minimumFetchInterval: const Duration(hours: 12),
      ),
    );
  });

  setUp(() {
    remoteConfig = _MockFirebaseRemoteConfig();
    source = FirebaseFeedbackPromptConfigSource(
      remoteConfigClient: FirebaseRemoteConfigClient(remoteConfig: remoteConfig),
    );
    when(() => remoteConfig.setDefaults(any())).thenAnswer((_) async {});
    when(() => remoteConfig.setConfigSettings(any())).thenAnswer((_) async {});
    when(() => remoteConfig.fetchAndActivate()).thenAnswer((_) async => true);
    when(
      () => remoteConfig.getValue(BoolRemoteConfig.feedbackPromptEnabled.key),
    ).thenReturn(RemoteConfigValue("false".codeUnits, ValueSource.valueRemote));
    when(() => remoteConfig.getInt(IntRemoteConfig.feedbackPromptInteractionThreshold.key)).thenReturn(2);
    when(() => remoteConfig.getInt(IntRemoteConfig.feedbackPromptCooldownDays.key)).thenReturn(1);
  });

  test("fetches with a short timeout, then reads the activated values", () async {
    expect(await source.fetchValues(), (enabled: false, interactionThreshold: 2, cooldownDays: 1));

    final settings = verify(() => remoteConfig.setConfigSettings(captureAny())).captured.single as RemoteConfigSettings;
    expect(settings.fetchTimeout, const Duration(seconds: 3));
    verifyInOrder([
      () => remoteConfig.fetchAndActivate(),
      () => remoteConfig.getValue(BoolRemoteConfig.feedbackPromptEnabled.key),
      () => remoteConfig.getInt(IntRemoteConfig.feedbackPromptInteractionThreshold.key),
      () => remoteConfig.getInt(IntRemoteConfig.feedbackPromptCooldownDays.key),
    ]);
  });

  test("reads the switch as on when the console leaves it blank", () async {
    when(
      () => remoteConfig.getValue(BoolRemoteConfig.feedbackPromptEnabled.key),
    ).thenReturn(RemoteConfigValue("".codeUnits, ValueSource.valueRemote));

    expect((await source.fetchValues()).enabled, isTrue);
  });

  test("reads the values activated on an earlier launch when the fetch fails", () async {
    when(() => remoteConfig.fetchAndActivate()).thenThrow(StateError("offline"));

    expect(await source.fetchValues(), (enabled: false, interactionThreshold: 2, cooldownDays: 1));
  });
}
