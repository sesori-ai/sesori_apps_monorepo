import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  Widget wrap({required double? fraction}) => MaterialApp(
    theme: ThemeData(extensions: [PregoDesignSystem.light]),
    home: Center(
      child: PregoProgressRing(fraction: fraction, semanticsLabel: "Downloading"),
    ),
  );

  testWidgets("fills over a pale circle once a fraction is known", (tester) async {
    await tester.pumpWidget(wrap(fraction: 0.25));

    final ring = tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator));
    expect(ring.value, 0.25);
    expect(ring.backgroundColor, PregoDesignSystem.light.colors.bgQuaternary);
    expect(find.byType(PregoActivityIndicator), findsNothing);
  });

  testWidgets("spins while no fraction is known", (tester) async {
    await tester.pumpWidget(wrap(fraction: null));

    expect(find.byType(PregoActivityIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
