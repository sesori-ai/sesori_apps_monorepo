import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:sesori_mobile/core/platform/android_notification_group_client.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel("com.sesori.app/notification-group");
  const client = AndroidNotificationGroupClient();
  final calls = <MethodCall>[];
  Map<String, String?>? newest;

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == "newest" ? newest : null;
    });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
  );

  test("adds a notification with its computer and profile, and clears it by number", () async {
    await client.add(id: 7, bridgeId: "br_1", profileId: null);
    await client.clear(number: 7);

    expect(calls, [
      isMethodCall("add", arguments: {"id": 7, "bridgeId": "br_1", "profileId": null}),
      isMethodCall("clear", arguments: 7),
    ]);
  });

  test("reads the newest notification's computer and profile", () async {
    newest = {"bridgeId": "br_1", "profileId": "work"};
    expect(await client.newest(), (bridgeId: "br_1", profileId: "work"));

    newest = {"bridgeId": null, "profileId": null};
    expect(await client.newest(), (bridgeId: null, profileId: null));
  });
}
