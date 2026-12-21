import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:sesori_mobile/capabilities/voice/recorder_prewarm_client.dart";

const _channel = MethodChannel("com.sesori.app/recorder-prewarm");

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> calls;
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    calls = [];
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call.method);
      return null;
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(_channel, null);
  });

  test("a second save while one is held keeps the first original", () async {
    final client = RecorderPrewarmClient();

    await client.saveAudioSession();
    await client.saveAudioSession();
    await client.restoreAudioSession();
    await client.restoreAudioSession();
    await client.saveAudioSession();

    expect(calls, ["saveAudioSession", "restoreAudioSession", "saveAudioSession"]);
  });

  test("Android has no audio session to save", () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final client = RecorderPrewarmClient();

    await client.saveAudioSession();
    await client.restoreAudioSession();

    expect(calls, isEmpty);
  });
}
