import "dart:async";

import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/core/platform/flutter_url_launcher.dart";

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test("a launch the platform throws on is a failed launch, logged without the address", () async {
    final originalLevel = logLevel;
    setLogLevel(LogLevel.warning);
    addTearDown(() => setLogLevel(originalLevel));
    final url = Uri.parse("https://login.example.com/private-path?state=private-state");
    const channel = MethodChannel("plugins.flutter.io/url_launcher");
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: "ACTIVITY_NOT_FOUND", message: "No Activity found to handle intent { $url }");
    });
    addTearDown(() => binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

    final logs = <String>[];
    final opened = await runZoned(
      () => FlutterUrlLauncher().launch(url),
      zoneSpecification: ZoneSpecification(print: (_, _, _, message) => logs.add(message)),
    );

    expect(opened, isFalse);
    expect(logs.join("\n"), contains("ACTIVITY_NOT_FOUND"));
    expect(logs.join("\n"), isNot(contains("private-")));
  });
}
