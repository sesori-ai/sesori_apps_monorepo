import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:sesori_desktop/core/platform/method_channel_sparkle_update_engine.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel("sesori/sparkle/test");

  test("drives the runner's Sparkle and relays downloads and restart requests", () async {
    final List<MethodCall> calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
    );
    final engine = MethodChannelSparkleUpdateEngine.forTesting(channel: channel);
    final List<SparkleDownloadedUpdate> downloads = <SparkleDownloadedUpdate>[];
    engine.downloadedUpdates.listen(downloads.add);
    int restartRequests = 0;
    engine.restartRequests.listen((_) => restartRequests++);

    await engine.start(
      feedUri: Uri.parse("https://updates.example/appcast.xml"),
      automaticChecks: false,
    );
    await engine.setAutomaticChecks(enabled: true);
    await engine.checkNow(userStarted: true);
    await engine.installAndRelaunch();
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(const MethodCall("updateDownloaded", {"version": "1.8.5", "build": "1066"})),
      (_) {},
    );
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(const MethodCall("restartRequested")),
      (_) {},
    );

    expect(calls.map((call) => call.method), <String>["start", "setAutomaticChecks", "checkNow", "installAndRelaunch"]);
    expect(calls.map((call) => call.arguments), <Object?>[
      <String, Object>{
        "feedUrl": "https://updates.example/appcast.xml",
        "automaticChecks": false,
      },
      <String, Object>{"enabled": true},
      <String, Object>{"userStarted": true},
      null,
    ]);
    expect(downloads.map((update) => (update.version, update.buildNumber)), [("1.8.5", 1066)]);
    expect(restartRequests, 1);
  });

  test("relays each stage of a found update and the menu's check requests", () async {
    final engine = MethodChannelSparkleUpdateEngine.forTesting(channel: channel);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == "checkNow" ? throw PlatformException(code: "cancelled") : null,
    );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
    );
    await engine.start(feedUri: Uri.parse("https://updates.example/appcast.xml"), automaticChecks: true);
    final List<String> seen = <String>[];
    engine.stages.listen(
      (stage) => seen.add(
        switch (stage) {
          SparkleUpdateDownloading(:final version, :final buildNumber, :final bytes) =>
            "$version $buildNumber ${bytes?.received}/${bytes?.total}",
          SparkleUpdatePreparing(:final version, :final buildNumber) => "$version $buildNumber preparing",
          null => "ended",
        },
      ),
    );
    engine.checkRequests.listen((_) => seen.add("check requested"));

    for (final call in const [
      MethodCall("updateProgress", {"stage": "downloading", "version": "1.8.5", "build": "1066"}),
      MethodCall("updateProgress", {
        "stage": "downloading",
        "version": "1.8.5",
        "build": "1066",
        "received": 12,
        "total": 47,
      }),
      MethodCall("updateProgress", {"stage": "preparing", "version": "1.8.5", "build": "1066"}),
      MethodCall("updateProgressEnded"),
      MethodCall("checkRequested"),
    ]) {
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(call),
        (_) {},
      );
    }

    expect(seen, ["1.8.5 1066 null/null", "1.8.5 1066 12/47", "1.8.5 1066 preparing", "ended", "check requested"]);
    await expectLater(engine.checkNow(userStarted: true), throwsA(isA<SparkleUpdateCancelledException>()));
  });

  test("tells a failed download from a failed check by the runner's answer", () async {
    final engine = MethodChannelSparkleUpdateEngine.forTesting(channel: channel);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    messenger.setMockMethodCallHandler(channel, (_) async => throw PlatformException(code: "download-failed"));
    await expectLater(engine.checkNow(userStarted: true), throwsA(isA<SparkleUpdateDownloadException>()));

    messenger.setMockMethodCallHandler(channel, (_) async => throw PlatformException(code: "check-failed"));
    await expectLater(engine.checkNow(userStarted: true), throwsA(isA<PlatformException>()));
  });
}
