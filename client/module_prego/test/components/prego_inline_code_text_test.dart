import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  testWidgets("inline code shows in monospace without its backticks", (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PregoInlineCodeText(text: "Run `grok login` on this machine, then retry setup detection."),
      ),
    );

    final spans = <TextSpan>[];
    tester.widget<RichText>(find.byType(RichText)).text.visitChildren((span) {
      if (span is TextSpan && span.text != null) spans.add(span);
      return true;
    });
    expect(spans.map((span) => span.text).join(), "Run grok login on this machine, then retry setup detection.");
    final code = spans.singleWhere((span) => span.text == "grok login");
    expect(code.style?.fontFamily, PregoTextTheme.monoFontFamily);
    expect(spans.where((span) => span != code).map((span) => span.style?.fontFamily), everyElement(isNull));
  });
}
