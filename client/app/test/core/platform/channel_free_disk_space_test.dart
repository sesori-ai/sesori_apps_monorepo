import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:sesori_mobile/core/platform/channel_free_disk_space.dart";

void main() {
  const channel = MethodChannel("com.sesori.app/disk_space");
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test("asks the platform about the volume of the folder", () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect((call.method, call.arguments), ("freeBytes", "/tmp"));
      return 41000000;
    });

    expect(await const ChannelFreeDiskSpace().freeBytes(folder: "/tmp"), 41000000);
  });

  test("fails without an answer", () {
    messenger.setMockMethodCallHandler(channel, (_) async => null);

    expect(const ChannelFreeDiskSpace().freeBytes(folder: "/tmp"), throwsFormatException);
  });
}
