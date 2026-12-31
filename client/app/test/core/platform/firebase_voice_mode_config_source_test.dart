import "dart:async";

import "package:firebase_remote_config/firebase_remote_config.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/core/platform/firebase_remote_config_client.dart";
import "package:sesori_mobile/core/platform/firebase_voice_mode_config_source.dart";
import "package:sesori_mobile/core/platform/remote_config_flags.dart";

class _MockFirebaseRemoteConfig() extends Mock implements FirebaseRemoteConfig;

void main() {
  late _MockFirebaseRemoteConfig remoteConfig;
  late FirebaseVoiceModeConfigSource source;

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
    source = FirebaseVoiceModeConfigSource(
      remoteConfigClient: FirebaseRemoteConfigClient(remoteConfig: remoteConfig),
    );
    when(() => remoteConfig.setDefaults(any())).thenAnswer((_) async {});
    when(() => remoteConfig.setConfigSettings(any())).thenAnswer((_) async {});
    when(() => remoteConfig.fetchAndActivate()).thenAnswer((_) async => true);
    when(
      () => remoteConfig.getValue(BoolRemoteConfig.voiceLiveEnabled.key),
    ).thenReturn(RemoteConfigValue("true".codeUnits, ValueSource.valueRemote));
  });

  test("uses the agreed parameter key", () {
    expect(BoolRemoteConfig.voiceLiveEnabled.key, "voice_live_enabled");
  });

  test("registers every flag's default before fetching, leaving out text the app builds in", () async {
    await source.fetchLiveEnabled();

    final calls = verifyInOrder([() => remoteConfig.setDefaults(captureAny()), () => remoteConfig.fetchAndActivate()]);
    expect(calls.first.captured.single, {
      "voice_live_enabled": false,
      "voice_on_device_enabled": true,
      "founder_call_enabled": true,
      "founder_call_after_computer": true,
      "feedback_prompt_enabled": true,
      "feedback_prompt_interaction_threshold": 5,
      "feedback_prompt_cooldown_days": 14,
      "android_latest_production_submission_build": 0,
      "voice_advanced_model": "off",
      "founder_call_url": "https://cal.com/vespr/sesori-walkthrough",
    });
  });

  test("reads on-device as true while the key is unset or true, and false only when set to false", () async {
    void setValue(RemoteConfigValue value) {
      when(() => remoteConfig.getValue(BoolRemoteConfig.voiceOnDeviceEnabled.key)).thenReturn(value);
    }

    expect(BoolRemoteConfig.voiceOnDeviceEnabled.key, "voice_on_device_enabled");

    setValue(RemoteConfigValue(null, ValueSource.valueStatic));
    expect(await source.fetchOnDeviceEnabled(), isTrue);

    setValue(RemoteConfigValue("true".codeUnits, ValueSource.valueRemote));
    expect(await source.fetchOnDeviceEnabled(), isTrue);

    setValue(RemoteConfigValue("false".codeUnits, ValueSource.valueRemote));
    expect(await source.fetchOnDeviceEnabled(), isFalse);
  });

  test("passes the activated value through", () async {
    expect(await source.fetchLiveEnabled(), isTrue);

    verify(() => remoteConfig.fetchAndActivate()).called(1);
  });

  test("reads the value activated on an earlier launch when the fetch fails", () async {
    when(() => remoteConfig.fetchAndActivate()).thenThrow(StateError("offline"));

    expect(await source.fetchLiveEnabled(), isTrue);
  });

  group("the advanced speech model", () {
    late StreamController<RemoteConfigUpdate> updates;
    late DateTime fetchedAt;
    late String value;

    setUp(() {
      updates = StreamController<RemoteConfigUpdate>();
      fetchedAt = DateTime.now();
      value = "on";
      when(() => remoteConfig.onConfigUpdated).thenAnswer((_) => updates.stream);
      when(() => remoteConfig.lastFetchTime).thenAnswer((_) => fetchedAt);
      when(() => remoteConfig.getString(StringRemoteConfig.voiceAdvancedModel.key)).thenAnswer(
        (_) => value,
      );
    });

    // Closing waits for a listener, which a switch that is off never adds.
    tearDown(() => unawaited(updates.close()));

    test("is off at its default or blank, without listening or fetching again", () async {
      fetchedAt = DateTime(2020);

      for (final off in ["off", ""]) {
        value = off;
        expect(await source.fetchAdvancedModelSwitch(), AdvancedModelSwitch.off);
      }
      expect(updates.hasListener, isFalse);
      verify(() => remoteConfig.fetchAndActivate()).called(1);
    });

    test("knows its third value, and anything unknown is off", () async {
      value = "on_show_use";
      expect(await source.fetchAdvancedModelSwitch(), AdvancedModelSwitch.onShowingUse);

      for (final unknown in ["true", "ON", "show"]) {
        value = unknown;
        expect(await source.fetchAdvancedModelSwitch(), AdvancedModelSwitch.off);
      }
    });

    test("is on while freshly confirmed, and a live update turns it off in an open app", () async {
      expect(await source.fetchAdvancedModelSwitch(), AdvancedModelSwitch.on);

      when(() => remoteConfig.fetchAndActivate()).thenAnswer((_) async {
        value = "off";
        return true;
      });
      updates.add(RemoteConfigUpdate({"voice_advanced_model"}));
      await pumpEventQueue();

      expect(await source.fetchAdvancedModelSwitch(), AdvancedModelSwitch.off);
    });

    test("an hour after the last fetch it needs a new one, and a failed one leaves it off", () async {
      expect(await source.fetchAdvancedModelSwitch(), AdvancedModelSwitch.on);

      fetchedAt = DateTime.now().subtract(const Duration(minutes: 61));
      when(() => remoteConfig.fetchAndActivate()).thenThrow(StateError("offline"));
      expect(await source.fetchAdvancedModelSwitch(), AdvancedModelSwitch.off);

      when(() => remoteConfig.fetchAndActivate()).thenAnswer((_) async {
        fetchedAt = DateTime.now();
        return true;
      });
      expect(await source.fetchAdvancedModelSwitch(), AdvancedModelSwitch.on);
    });

    test("failing live updates don't break it", () async {
      expect(await source.fetchAdvancedModelSwitch(), AdvancedModelSwitch.on);
      updates.addError(StateError("stream"));
      await pumpEventQueue();

      expect(await source.fetchAdvancedModelSwitch(), AdvancedModelSwitch.on);
    });
  });
}
