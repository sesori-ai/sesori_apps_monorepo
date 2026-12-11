import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  Widget harness({required double hostTop, required double barHeight}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(400, 800),
        padding: EdgeInsets.only(top: hostTop),
      ),
      child: PregoTopBarOverlay(
        backgroundColor: const Color(0xFF123456),
        bar: SizedBox(height: barHeight),
        child: Builder(
          builder: (context) => Text("${MediaQuery.paddingOf(context).top}", key: const Key("inset")),
        ),
      ),
    ),
  );

  double insetOf(WidgetTester tester) => double.parse(tester.widget<Text>(find.byKey(const Key("inset"))).data ?? "");

  testWidgets("hides the content until the bar is measured, then insets it by the bar over a solid backdrop", (
    tester,
  ) async {
    await tester.pumpWidget(harness(hostTop: 0, barHeight: 62));
    expect(find.byKey(const Key("inset")).hitTestable(), findsNothing);

    await tester.pump();
    expect(find.byKey(const Key("inset")).hitTestable(), findsOneWidget);
    expect(insetOf(tester), 62);
    final backdrop = find.byWidgetPredicate((w) => w is ColoredBox && w.color == const Color(0xFF123456));
    expect(
      tester.getRect(backdrop),
      Rect.fromLTWH(0, 0, tester.view.physicalSize.width / tester.view.devicePixelRatio, 62),
    );
  });

  testWidgets("keeps the host's inset under an empty bar", (tester) async {
    await tester.pumpWidget(harness(hostTop: 44, barHeight: 0));
    await tester.pump();
    expect(insetOf(tester), 44);
  });
}
