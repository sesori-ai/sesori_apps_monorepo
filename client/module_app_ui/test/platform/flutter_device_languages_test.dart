import "dart:ui";

import "package:flutter_test/flutter_test.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";

void main() {
  testWidgets("gives the device's languages in order, without regions, and follows a change", (tester) async {
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final languages = FlutterDeviceLanguages();

    tester.platformDispatcher.localesTestValue = const [
      Locale("ro", "RO"),
      Locale.fromSubtags(languageCode: "zh", scriptCode: "Hant", countryCode: "TW"),
    ];
    expect(languages.languageCodes, ["ro", "zh"]);

    tester.platformDispatcher.localesTestValue = const [Locale("de")];
    expect(languages.languageCodes, ["de"]);
  });
}
