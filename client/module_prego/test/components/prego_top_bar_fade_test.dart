import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  const surface = Color(0xFF123456);

  Widget harness({required VoidCallback onTap}) => MaterialApp(
    home: Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(key: const Key("content"), behavior: HitTestBehavior.opaque, onTap: onTap),
        ),
        const Positioned(top: 0, left: 0, right: 0, child: PregoTopBarFade(color: surface, height: 120)),
      ],
    ),
  );

  testWidgets("fades the bar's area from nearly opaque at the top to clear at its bottom", (tester) async {
    await tester.pumpWidget(harness(onTap: () {}));

    final fade = find.byType(PregoTopBarFade);
    final gradient = switch (tester.widget<Container>(find.descendant(of: fade, matching: find.byType(Container)))) {
      Container(decoration: BoxDecoration(:final LinearGradient gradient)) => gradient,
      final container => fail("expected a linear-gradient container, got $container"),
    };
    expect(gradient.colors, [
      surface.withValues(alpha: 0.98),
      surface.withValues(alpha: 0.88),
      surface.withValues(alpha: 0),
    ]);
    expect(gradient.stops, [0, 0.8, 1.0]);
    expect(gradient.begin, Alignment.topCenter);
    expect(gradient.end, Alignment.bottomCenter);
    expect(tester.getSize(fade).height, 120);
  });

  testWidgets("lets taps through to the content under it", (tester) async {
    var taps = 0;
    await tester.pumpWidget(harness(onTap: () => taps++));

    await tester.tapAt(tester.getCenter(find.byType(PregoTopBarFade)));

    expect(taps, 1);
  });
}
