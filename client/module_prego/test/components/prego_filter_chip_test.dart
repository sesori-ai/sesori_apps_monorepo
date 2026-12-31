import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  testWidgets("a chip is fully round on one line, and a label that wraps keeps those corners", (tester) async {
    Future<({Size size, double radius})> chip({required String text, required double textScale}) async {
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: Center(
              child: SizedBox(
                width: 288,
                child: Wrap(
                  children: [
                    PregoFilterChip(
                      text: text,
                      count: null,
                      isSelected: false,
                      size: PregoFilterChipSize.regular,
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final radius = tester.widget<InkWell>(find.byType(InkWell)).borderRadius;
      return (size: tester.getSize(find.byType(AnimatedContainer)), radius: radius?.topLeft.x ?? 0);
    }

    for (final textScale in [1.0, 3.12]) {
      final short = await chip(text: "Sesori", textScale: textScale);
      expect(short.radius, greaterThanOrEqualTo(short.size.height / 2), reason: "$textScale");
      expect(short.radius, lessThan(short.size.height / 2 + 1), reason: "$textScale");
    }

    final short = await chip(text: "Sesori", textScale: 3.12);
    final wrapped = await chip(text: "Customer support", textScale: 3.12);
    expect(wrapped.size.height, greaterThan(short.size.height * 1.5));
    expect(wrapped.radius, short.radius);
    expect(wrapped.size.width, lessThan(288), reason: "as wide as its longest line");
  });
}
