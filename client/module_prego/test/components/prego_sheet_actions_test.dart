import "package:flutter/rendering.dart" show RenderParagraph;
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

/// Android 14's own curve at a font size of 200%, which spares large text.
class const _AndroidTextScaler() extends TextScaler {
  static const _sizes = [
    (0, 0),
    (8, 16),
    (10, 20),
    (12, 24),
    (14, 26),
    (18, 30),
    (20, 34),
    (24, 36),
    (30, 38),
    (100, 100),
  ];

  @override
  double scale(double fontSize) {
    for (var i = 1; i < _sizes.length; i++) {
      final ((from, drawnFrom), (to, drawnTo)) = (_sizes[i - 1], _sizes[i]);
      if (fontSize <= to) return drawnFrom + (drawnTo - drawnFrom) * (fontSize - from) / (to - from);
    }
    return fontSize;
  }

  @override
  double get textScaleFactor => 2;
}

void main() {
  setUpAll(() async {
    final font = FontLoader(PregoTextTheme.fontFamily);
    for (final weight in ["Regular", "Medium", "Bold"]) {
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await font.load();
  });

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

  testWidgets("at Android's 200% the buttons of a 320 px phone are stacked and read in full", (tester) async {
    PregoButtonsSolid button({required String label}) => PregoButtonsSolid(
      label: label,
      hierarchy: PregoButtonsSolidHierarchy.primary,
      size: PregoButtonsSolidSize.lg,
      fullWidth: true,
      onPressed: () {},
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: _AndroidTextScaler()),
          child: Scaffold(
            body: Align(
              child: SizedBox(
                width: 272,
                child: PregoSheetActions(
                  secondary: button(label: "Cancel"),
                  primary: button(label: "Remove"),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    for (final label in ["Cancel", "Remove"]) {
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text(label), matching: find.byType(RichText)),
      );
      expect(text.didExceedMaxLines, isFalse, reason: label);
      expect(text.size.width, greaterThanOrEqualTo(text.getMaxIntrinsicWidth(double.infinity)), reason: label);
    }
    expect(tester.getTopLeft(find.text("Remove")).dy, lessThan(tester.getTopLeft(find.text("Cancel")).dy));
  });

  testWidgets("longer labels stack sooner where the sheet says so", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        home: const Scaffold(
          body: Align(
            child: SizedBox(
              width: 288,
              child: PregoSheetActions(
                minWidthForRow: 313,
                secondary: SizedBox(key: Key("secondary"), height: 44),
                primary: SizedBox(key: Key("primary"), height: 44),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const Key("primary"))).width, 288);
  });
}
