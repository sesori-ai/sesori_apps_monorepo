import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/widgets/harness_blocked_notice.dart";
import "package:sesori_app_ui/src/widgets/inline_code_text.dart";
import "package:theme_prego/module_prego.dart";

const _hint = "Run `grok login` on this machine, then retry setup detection.";

Widget _app({required Widget child}) => MaterialApp(
  theme: ThemeData(extensions: [PregoDesignSystem.light]),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

/// The text spans [finder]'s rich text paints, flattened.
List<TextSpan> _spans({required WidgetTester tester, required Finder finder}) {
  final spans = <TextSpan>[];
  tester.widget<RichText>(find.descendant(of: finder, matching: find.byType(RichText))).text.visitChildren((span) {
    if (span is TextSpan && span.text != null) spans.add(span);
    return true;
  });
  return spans;
}

void main() {
  testWidgets("inline code shows in monospace without its backticks", (tester) async {
    await tester.pumpWidget(_app(child: const InlineCodeText(text: _hint)));

    final spans = _spans(tester: tester, finder: find.byType(InlineCodeText));
    expect(spans.map((span) => span.text).join(), "Run grok login on this machine, then retry setup detection.");
    final code = spans.singleWhere((span) => span.text == "grok login");
    expect(code.style?.fontFamily, PregoTextTheme.monoFontFamily);
    expect(spans.where((span) => span != code).map((span) => span.style?.fontFamily), everyElement(isNull));
  });

  testWidgets("a blocked harness notice shows its hint's command as code", (tester) async {
    await tester.pumpWidget(
      _app(
        child: const HarnessBlockedNotice(
          title: "Grok needs sign-in",
          details: _hint,
          onOpenHarnessSettings: null,
          onShowBridgeUpdate: null,
          recheck: null,
        ),
      ),
    );

    expect(find.textContaining("`"), findsNothing);
    final code = _spans(
      tester: tester,
      finder: find.byType(InlineCodeText),
    ).singleWhere((span) => span.text == "grok login");
    expect(code.style?.fontFamily, PregoTextTheme.monoFontFamily);
  });
}
