import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  testWidgets("lays out two equal-width sheet actions", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        home: const Scaffold(
          body: PregoSheetActions(
            secondary: SizedBox(key: Key("secondary"), height: 44),
            primary: SizedBox(key: Key("primary"), height: 44),
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byKey(const Key("secondary"))).width,
      tester.getSize(find.byKey(const Key("primary"))).width,
    );
    expect(
      tester.getTopLeft(find.byKey(const Key("primary"))).dx -
          tester.getTopRight(find.byKey(const Key("secondary"))).dx,
      PregoSpacing.md,
    );
  });

  // A sheet's content on a 320 px and a 375 px wide phone.
  for (final (width, textScale, isStacked) in [(272.0, 1.0, false), (327.0, 1.3, false), (272.0, 2.0, true)]) {
    testWidgets("at $width px with ${textScale}x text the actions are ${isStacked ? "stacked" : "in a row"}", (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(
              body: Align(
                child: SizedBox(
                  width: width,
                  child: const PregoSheetActions(
                    secondary: SizedBox(key: Key("secondary"), height: 44),
                    primary: SizedBox(key: Key("primary"), height: 44),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final primary = tester.getRect(find.byKey(const Key("primary")));
      final secondary = tester.getRect(find.byKey(const Key("secondary")));
      if (isStacked) {
        expect((primary.width, secondary.width), (width, width));
        expect(secondary.top - primary.bottom, PregoSpacing.md);
      } else {
        expect(primary.top, secondary.top);
        expect(primary.left - secondary.right, PregoSpacing.md);
      }
    });
  }
}
