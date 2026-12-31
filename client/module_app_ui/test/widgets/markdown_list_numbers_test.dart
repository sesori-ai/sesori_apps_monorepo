import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  setUpAll(() async {
    final font = FontLoader(PregoTextTheme.fontFamily);
    for (final weight in ["Regular", "Medium", "Bold"]) {
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await font.load();
  });

  for (final (name, theme) in [
    ("phone", PregoDesignSystem.light),
    ("desktop", PregoDesignSystem.desktopLight),
  ]) {
    testWidgets("a list number keeps to one line beside its text on $name", (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [theme]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.symmetric(horizontal: PregoSpacing.xl),
              child: TextPartWidget(text: "99. Before\n100. Hundred\n\nBreak\n\n1000. Thousand"),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final lineHeight = tester.getSize(find.text("Before")).height;
      for (final (number, text) in [("99.", "Before"), ("100.", "Hundred"), ("1000.", "Thousand")]) {
        expect(tester.getSize(find.text(number)).height, lineHeight, reason: number);
        expect(tester.getRect(find.text(number)).right, lessThan(tester.getRect(find.text(text)).left), reason: number);
      }
    });
  }
}
