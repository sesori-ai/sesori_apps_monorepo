import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  testWidgets("a status dot is a filled circle, or a ring in the same colour and size", (tester) async {
    const color = Color(0xFF123456);
    for (final filled in [true, false]) {
      await tester.pumpWidget(
        Center(
          child: PregoStatusDot(color: color, filled: filled),
        ),
      );

      expect(tester.getSize(find.byType(PregoStatusDot)), const Size.square(8));
      expect(
        tester.widget<DecoratedBox>(find.byType(DecoratedBox)).decoration,
        BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? color : null,
          border: filled ? null : Border.all(color: color, width: 1.5),
        ),
      );
    }
  });
}
