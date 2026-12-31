import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

Widget _harness(Widget child) {
  return MaterialApp(
    theme: ThemeData(extensions: [PregoDesignSystem.light]),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  testWidgets("PregoTag renders its label and optional icon", (tester) async {
    await tester.pumpWidget(
      _harness(const PregoTag(icon: TablerSolid.brand_github, label: "GitHub", accent: null)),
    );

    expect(find.text("GitHub"), findsOneWidget);
    expect(find.byIcon(TablerSolid.brand_github), findsOneWidget);
  });

  testWidgets("PregoTag renders label-only without an icon slot", (tester) async {
    await tester.pumpWidget(_harness(const PregoTag(label: "Email", accent: null)));

    expect(find.text("Email"), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets("an accent PregoTag colours its caption and glyph over a tint of the accent", (tester) async {
    const accent = Color(0xFF9530FF);
    await tester.pumpWidget(
      _harness(const PregoTag(icon: TablerRegular.shield_check, label: "Always allowed", accent: accent)),
    );

    expect(tester.widget<Text>(find.text("Always allowed")).style?.color, accent);
    expect(tester.widget<Icon>(find.byIcon(TablerRegular.shield_check)).color, accent);
    expect(
      tester.widget<DecoratedBox>(find.byType(DecoratedBox).first).decoration,
      isA<BoxDecoration>().having((box) => box.color, "color", accent.withValues(alpha: 0.12)),
    );
  });

  for (final (icon, end) in [(null, PregoSpacing.xs), (TablerRegular.lock, PregoSpacing.sm)]) {
    testWidgets("a label ${icon == null ? "alone" : "after a glyph"} has $end px at its end", (tester) async {
      await tester.pumpWidget(_harness(PregoTag(icon: icon, label: "Kept", accent: null)));
      final tag = tester.getRect(find.byType(PregoTag));
      expect(tag.right - tester.getRect(find.text("Kept")).right, end);
      final first = icon == null ? find.text("Kept") : find.byIcon(icon);
      expect(tester.getRect(first).left - tag.left, PregoSpacing.xs);
    });
  }

  for (final (scale, lines) in [(1.0, 1), (1.3, 1), (2.0, 2)]) {
    testWidgets("a label too wide for its space takes $lines line(s) at $scale times the text size", (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        _harness(const SizedBox(width: 60, child: PregoTag(label: "Asks each time", accent: null))),
      );
      expect(tester.widget<Text>(find.text("Asks each time")).maxLines, lines);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets("PregoAvatarUser sizes itself and shows the user glyph", (tester) async {
    await tester.pumpWidget(_harness(const PregoAvatarUser()));

    expect(tester.getSize(find.byType(PregoAvatarUser)), const Size(40, 40));
    expect(find.byIcon(TablerRegular.user), findsOneWidget);
  });
}
